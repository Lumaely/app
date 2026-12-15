import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// instead of a page with nothing to show yet, and what to do about it
class EmptyState extends StatelessWidget {
  const new({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    super.key,
  });

  final LmIcons icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // centered, and scrolls when it doesn't fit (big text)
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(LmSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: LmIconBadge(icon)),
            const SizedBox(height: LmSpace.s4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: LmTypography.headlineSmall.copyWith(
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: LmSpace.s1),
            Text(
              message,
              textAlign: TextAlign.center,
              style: LmTypography.bodyMedium.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: LmSpace.s5),
            LmButton(label: actionLabel, onPressed: onAction),
          ],
        ),
      ),
    );
  }
}
