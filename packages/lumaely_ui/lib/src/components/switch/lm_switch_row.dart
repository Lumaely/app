import 'package:lumaely_ui/src/theme/lm_theme.dart';
import 'package:lumaely_ui/src/tokens/lm_layout.dart';
import 'package:lumaely_ui/src/tokens/lm_typography.dart';
import 'package:material_ui/material_ui.dart';

/// a setting that is on or off: its name, then a switch
/// - the whole row toggles it, at least 48 high, the name wraps
/// - read as one switch with its name by screen readers
/// - the switch looks like the platform's one (ios, android)
/// - needs a Material above it for the ink: put it in an LmTile / LmTileGroup
class LmSwitchRow extends StatelessWidget {
  const new({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final bool value;

  /// null = disabled (e.g. while saving)
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onChanged = this.onChanged;

    return MergeSemantics(
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged(!value),
        // the switch takes the focus, not the row
        canRequestFocus: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: LmSpace.s4,
              vertical: LmSpace.s2,
            ),
            child: Row(
              spacing: LmSpace.s3,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: LmTypography.bodyLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                Switch.adaptive(
                  value: value,
                  onChanged: onChanged,
                  activeTrackColor: colors.actionPrimary,
                  inactiveTrackColor: colors.borderStrong,
                  thumbColor: WidgetStatePropertyAll(colors.staticWhite),
                  trackOutlineColor: const WidgetStatePropertyAll(
                    Colors.transparent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
