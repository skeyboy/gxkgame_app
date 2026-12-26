import 'package:flutter/material.dart';
import 'package:gxk_ui/gxk_ui.dart';

/// Card with a section header and body used across the system pages.
class SystemSectionCard extends StatelessWidget {
  const SystemSectionCard({
    super.key,
    required this.title,
    required this.icon,
    this.body,
    this.child,
  });

  final String title;
  final IconData icon;
  final String? body;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            GxkSectionHeader(title: title, icon: icon, padding: EdgeInsets.zero),
            if (body != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(body!, style: theme.textTheme.bodyMedium),
            ],
            if (child != null) child!,
          ],
        ),
      ),
    );
  }
}

/// Text-only placeholder for QR images not bundled in `gxk_ui`.
class SystemQrPlaceholder extends StatelessWidget {
  const SystemQrPlaceholder({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
        color: theme.colorScheme.surfaceContainerLow,
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.qr_code_outlined, size: 32, color: theme.colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ),
        ],
      ),
    );
  }
}
