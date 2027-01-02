import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/widgets/mascot_image.dart';
import '../../settings/presentation/language_dropdown.dart';

class WelcomeView extends StatelessWidget {
  const WelcomeView({
    required this.onCreateProfile,
    required this.onRestoreBackup,
    this.restoring = false,
    super.key,
  });

  /// Both are null while the other action or a restore is running.
  final VoidCallback? onCreateProfile;
  final VoidCallback? onRestoreBackup;
  final bool restoring;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        const MascotImage(size: 140),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.welcome,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.tagline,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _FeatureCard(
                  icon: Icons.donut_large_outlined,
                  title: context.l10n.featureClearTitle,
                  description: context.l10n.featureClearText,
                ),
                const SizedBox(height: 10),
                _FeatureCard(
                  icon: Icons.shield_outlined,
                  title: context.l10n.featureLocalTitle,
                  description: context.l10n.featureLocalText,
                ),
                const SizedBox(height: 10),
                _FeatureCard(
                  icon: Icons.folder_shared_outlined,
                  title: context.l10n.featureProfilesTitle,
                  description: context.l10n.featureProfilesText,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onCreateProfile,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      context.l10n.createFirstProfile,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: onRestoreBackup,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      restoring
                          ? context.l10n.restoring
                          : context.l10n.restoreBackup,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const LanguageDropdown(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: colors.primaryContainer,
              foregroundColor: colors.onPrimaryContainer,
              child: Icon(icon),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
