import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/device_locale.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_palette.dart';
import '../../../core/errors/error_message.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_format.dart';
import '../../../core/widgets/adaptive_form.dart';
import '../domain/profile.dart';
import 'currency_picker_dialog.dart';
import 'currency_widgets.dart';
import 'profile_avatar.dart';

/// Creates a profile, or edits [existing]. Returns the saved profile's ID.
Future<String?> showProfileDialog(
  BuildContext context, {
  LocalProfile? existing,
}) => showAdaptiveForm<String>(
  context: context,
  builder: (_) => ProfileDialog(existing: existing),
);

class ProfileDialog extends ConsumerStatefulWidget {
  const ProfileDialog({this.existing, super.key});

  final LocalProfile? existing;

  @override
  ConsumerState<ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends ConsumerState<ProfileDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  final _formKey = GlobalKey<FormState>();
  final _nameFieldKey = GlobalKey();
  late ProfileAvatar _avatar = widget.existing?.avatar ?? ProfileAvatar.neko;
  String _currency = 'USD';
  String? _error;
  String? _nameError;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) {
      await Scrollable.ensureVisible(
        _nameFieldKey.currentContext!,
        alignment: 0.2,
        duration: const Duration(milliseconds: 200),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    List<LocalProfile> profiles;
    try {
      profiles =
          ref.read(profilesProvider).asData?.value ??
          await ref.read(profilesProvider.future);
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not verify profile name: ${errorMessage(error)}';
        });
      }
      return;
    }
    final nameError = _validateName(_name.text, profiles);
    if (nameError != null) {
      setState(() {
        _saving = false;
        _nameError = nameError;
      });
      await Scrollable.ensureVisible(
        _nameFieldKey.currentContext!,
        alignment: 0.2,
        duration: const Duration(milliseconds: 200),
      );
      return;
    }
    final existing = widget.existing;
    try {
      final repository = ref.read(profileRepositoryProvider);
      final String id;
      if (existing == null) {
        id = ref.read(idGeneratorProvider).generate();
        await repository.create(
          LocalProfile(
            id: id,
            name: _name.text.trim(),
            currencyCode: _currency,
            currencyScale: Currency.fromCode(_currency).scale,
            avatar: _avatar,
          ),
        );
      } else {
        id = existing.id;
        await repository.update(
          profileId: id,
          name: _name.text.trim(),
          avatar: _avatar,
        );
      }
      if (mounted) {
        setState(() => _saving = false);
        Navigator.pop(context, id);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          final action = existing == null ? 'create' : 'update';
          _error = 'Could not $action profile: ${errorMessage(error)}';
        });
      }
    }
  }

  String? _validateName(String? value, List<LocalProfile> profiles) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Enter a profile name.';
    if (profiles.any(
      (profile) =>
          profile.id != widget.existing?.id &&
          profile.name.trim().toLowerCase() == name.toLowerCase(),
    )) {
      return 'A profile with this name already exists.';
    }
    return null;
  }

  Future<void> _chooseCurrency() async {
    FocusScope.of(context).unfocus();
    final selected = await showDialog<String>(
      context: context,
      builder: (_) => CurrencyPickerDialog(selectedCode: _currency),
    );
    if (selected != null && mounted) {
      setState(() => _currency = selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = theme.extension<AppPalette>()!;
    final profilesState = ref.watch(profilesProvider);
    final profiles = profilesState.asData?.value ?? const <LocalProfile>[];
    final nameError = _validateName(_name.text, profiles);
    final nameIsValid = profilesState.asData != null && nameError == null;
    final currency = Currency.fromCode(_currency);
    final locale = deviceLocale(context);
    final content = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: 520,
        maxHeight: adaptiveFormMaxHeight(context),
      ),
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          editing ? 'Edit profile' : 'Create local profile',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Make it yours.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: editing
                        ? 'Close profile editing'
                        : 'Close profile creation',
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'CHOOSE AVATAR',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (
                    var index = 0;
                    index < ProfileAvatar.values.length;
                    index++
                  ) ...[
                    if (index > 0) const SizedBox(width: 12),
                    Expanded(
                      child: _buildAvatarButton(
                        ProfileAvatar.values[index],
                        theme,
                        colors,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'PROFILE NAME',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                key: _nameFieldKey,
                controller: _name,
                enabled: !_saving,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'e.g. Personal',
                  prefixIcon: const Icon(Icons.person_outline),
                  suffixIcon: nameIsValid
                      ? Icon(
                          Icons.check_circle,
                          color: theme.extension<AppSemanticColors>()!.income,
                          semanticLabel: 'Profile name is available',
                        )
                      : null,
                ),
                forceErrorText: _nameError,
                validator: (value) => profilesState.asData == null
                    ? (value == null || value.trim().isEmpty
                          ? 'Enter a profile name.'
                          : null)
                    : _validateName(value, profiles),
                onChanged: (_) => setState(() {
                  _error = null;
                  _nameError = null;
                }),
              ),
              if (!editing) ...[
                const SizedBox(height: 20),
                Text(
                  'PROFILE CURRENCY',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: colors.outline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    key: const Key('profile-currency'),
                    leading: CurrencyBadge(code: _currency),
                    title: Text('$_currency - ${currency.name}'),
                    subtitle: Text(
                      'Example: ${formatMoney(1250, _currency, currency.scale, locale: locale)}',
                    ),
                    trailing: const Icon(Icons.search),
                    onTap: _saving ? null : _chooseCurrency,
                  ),
                ),
                const SizedBox(height: 8),
                PopularCurrencyChips(
                  selectedCode: _currency,
                  onSelected: _saving
                      ? null
                      : (code) => setState(() => _currency = code),
                ),
                const SizedBox(height: 16),
                Container(
                  key: const Key('currency-notice'),
                  decoration: BoxDecoration(
                    color: theme.brightness == Brightness.dark
                        ? colors.surfaceContainerLow
                        : palette.primarySubtle.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: theme.brightness == Brightness.dark
                          ? colors.outlineVariant
                          : palette.noticeBorder.withValues(alpha: 0.7),
                    ),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 18,
                        color: palette.progress,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Currency cannot be changed later. Your data is saved on this device.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (profilesState.hasError) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    'Could not load profiles to verify the name.',
                    style: TextStyle(color: colors.error),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Semantics(
                  liveRegion: true,
                  child: Text(_error!, style: TextStyle(color: colors.error)),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  _saving
                      ? 'Saving...'
                      : editing
                      ? 'Save'
                      : 'Create',
                ),
              ),
              TextButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    return PopScope(
      canPop: !_saving,
      child: isInBottomSheet(context)
          ? SafeArea(
              top: false,
              child: SizedBox(width: double.infinity, child: content),
            )
          : Dialog(child: content),
    );
  }

  Widget _buildAvatarButton(
    ProfileAvatar avatar,
    ThemeData theme,
    ColorScheme colors,
  ) {
    final isSelected = avatar == _avatar;
    final palette = theme.extension<AppPalette>()!;
    final isDark = theme.brightness == Brightness.dark;
    return Semantics(
      selected: isSelected,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              key: ValueKey('avatar-${avatar.name}'),
              onPressed: _saving
                  ? null
                  : () => setState(() => _avatar = avatar),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 76),
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 10,
                ),
                backgroundColor: isSelected
                    ? (isDark
                          ? colors.surfaceContainerLow
                          : palette.primarySubtle)
                    : (isDark ? colors.surface : colors.surfaceContainerLow),
                foregroundColor: isSelected
                    ? (isDark ? AppColors.darkTextPrimary : palette.primaryDark)
                    : colors.onSurfaceVariant,
                side: BorderSide(
                  color: isSelected ? colors.primary : colors.outlineVariant,
                  width: isSelected ? 2 : 1,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ProfileAvatarIcon(avatar: avatar),
                  const SizedBox(height: 4),
                  Text(avatar.label, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          if (isSelected)
            Positioned(
              top: -5,
              right: -5,
              child: CircleAvatar(
                key: const ValueKey('avatar-selected-badge'),
                radius: 10,
                backgroundColor: colors.primary,
                child: Icon(Icons.check, size: 12, color: colors.onPrimary),
              ),
            ),
        ],
      ),
    );
  }
}
