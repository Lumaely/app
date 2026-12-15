import 'package:lumaely_ui/src/theme/lm_theme.dart';
import 'package:lumaely_ui/src/tokens/lm_layout.dart';
import 'package:lumaely_ui/src/tokens/lm_typography.dart';
import 'package:material_ui/material_ui.dart';

/// a few views of the same thing, one shown at a time (Activities, Patterns,
/// Journal)
/// - [tabs]: the value of each tab and its label, in order
/// - screen readers: one button per tab, the shown one selected
class LmSegmentedTabs<T> extends StatelessWidget {
  const new({
    required this.tabs,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<(T, String)> tabs;
  final T selected;
  final ValueChanged<T> onChanged;

  // not tokens
  static const padding = 4.0;
  static const tabRadius = 18.0;

  /// under the shown tab
  static const _shadow = [
    BoxShadow(color: Color(0x1A000000), offset: Offset(0, 1), blurRadius: 3),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.border,
        borderRadius: const BorderRadius.all(
          Radius.circular(tabRadius + padding),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(padding),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: padding,
            children: [
              for (final (value, label) in tabs)
                Expanded(
                  child: _Tab(
                    label: label,
                    shown: value == selected,
                    onTap: () => onChanged(value),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const new({required this.label, required this.shown, required this.onTap});

  final String label;
  final bool shown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(LmSegmentedTabs.tabRadius),
      ),
    );

    return Semantics(
      button: true,
      selected: shown,
      inMutuallyExclusiveGroup: true,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: shown ? colors.surface : Colors.transparent,
          shape: shape,
          shadows: shown ? LmSegmentedTabs._shadow : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: shape,
            onTap: onTap,
            child: ConstrainedBox(
              // 48 high, like any target
              constraints: const BoxConstraints(
                minHeight: kMinInteractiveDimension,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LmSpace.s2,
                    vertical: LmSpace.s1,
                  ),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style:
                        (shown
                                ? LmTypography.labelLarge
                                : LmTypography.labelMedium)
                            .copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
