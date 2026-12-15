import 'package:lumaely_ui/src/theme/lm_theme.dart';
import 'package:lumaely_ui/src/tokens/lm_colors.dart';
import 'package:lumaely_ui/src/tokens/lm_typography.dart';
import 'package:material_ui/material_ui.dart';

/// where an average is, from 1 to 5: a bar filled up to it, 1 to 5 under
/// - only shows it: no knob, nothing looks like it can be moved
/// - the number it has passed is darker (2.8 -> 2)
/// - decorative for screen readers: the score is written next to it
class LmMoodScale extends StatelessWidget {
  const new({required this.average, super.key});

  /// from 1 to 5
  final double average;

  static const width = 300.0;
  static const barHeight = 8.0;
  static const gap = 8.0;

  /// 1 and 5 are centred on the ends of the bar, inside the width
  static const inset = 12.0;

  /// where [value] (1 to 5) is, from the left
  static double xOf(double value) =>
      inset + (value - 1) / 4 * (width - 2 * inset);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = LmTypography.labelSmall.copyWith(color: colors.textSecondary);
    final passed = average.floor();
    final numberHeight =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;

    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: barHeight + gap + numberHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: barHeight,
              child: CustomPaint(painter: _ScalePainter(average, colors)),
            ),
            for (var number = 1; number <= 5; number++)
              Positioned(
                // wide enough for big text, centred on its place
                left: xOf(number.toDouble()) - inset * 2,
                width: inset * 4,
                top: barHeight + gap,
                child: Text(
                  '$number',
                  textAlign: TextAlign.center,
                  style: number == passed
                      ? style.copyWith(color: colors.textPrimary)
                      : style,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ScalePainter extends CustomPainter {
  new(this.average, this.colors);

  final double average;
  final LmColors colors;

  static const _stepGap = 8.0;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final end = LmMoodScale.xOf(average);

    // one step from each number to the next, a small gap on each number
    for (var number = 1; number < 5; number++) {
      final left = LmMoodScale.xOf(number.toDouble()) + _stepGap / 2;
      final right = LmMoodScale.xOf(number + 1.0) - _stepGap / 2;
      final step = RRect.fromLTRBR(left, 0, right, size.height, radius);

      canvas.drawRRect(step, Paint()..color = colors.border);
      if (end > left) {
        canvas
          ..save()
          ..clipRect(Rect.fromLTRB(left, 0, end, size.height))
          ..drawRRect(step, Paint()..color = colors.actionPrimary)
          ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.average != average || old.colors != colors;
}
