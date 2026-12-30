import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/section_header.dart';

/// A titled card of settings rows with dividers between them.
class SettingsSection extends StatelessWidget {
  const SettingsSection({required this.title, required this.rows, super.key});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(title: title),
      Card(
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const Divider(height: 1),
              row,
            ],
          ],
        ),
      ),
    ],
  );
}
