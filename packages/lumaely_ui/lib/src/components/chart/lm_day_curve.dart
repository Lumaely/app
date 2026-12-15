/// @docImport 'package:lumaely_ui/lumaely_ui.dart';
library;

import 'package:flutter/foundation.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/src/components/mood/lm_mood_labels.dart';
import 'package:lumaely_ui/src/theme/lm_theme.dart';
import 'package:lumaely_ui/src/tokens/lm_colors.dart';
import 'package:lumaely_ui/src/tokens/lm_layout.dart';
import 'package:lumaely_ui/src/tokens/lm_typography.dart';
import 'package:material_ui/material_ui.dart';

/// the moods of a written day, on a fixed 1 to 5 axis: only shows them, see
/// [LmMoodCurve] to change them
/// - [moments]: the columns, in the order of the day
/// - [scores]: filled moments only, the others have no dot
/// - the line only joins two filled moments next to each other
/// - a long name gets a bit smaller to stay on one line; for big text, show
///   the moments another way (see [maxTextScale])
class LmDayCurve extends StatelessWidget {
  const new({required this.moments, required this.scores, super.key});

  final List<Moment> moments;
  final Map<Moment, MoodScore> scores;

  /// height of the grid, from 5 to 1
  static const plotHeight = 118.0;

  /// text scale from which the names of 5 moments don't fit anymore
  static const maxTextScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = LmTypography.labelSmall.copyWith(color: colors.textSecondary);
    // half a line of label: 5 to 1 are centred on their grid line
    final pad =
        MediaQuery.textScalerOf(context).scale(style.fontSize!) *
        style.height! /
        2;

    final chart = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: LmSpace.s3,
      children: [
        SizedBox(
          height: plotHeight + 2 * pad,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final score in MoodScore.values.reversed)
                Text('${score.value}', style: style),
            ],
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: LmSpace.s3,
            children: [
              SizedBox(
                height: plotHeight + 2 * pad,
                child: CustomPaint(
                  painter: _DayCurvePainter(
                    [for (final moment in moments) scores[moment]],
                    pad: pad,
                    colors: colors,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final moment in moments)
                    Expanded(
                      // lil hack for long strings so that they dont overflow
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          momentLabel(moment),
                          maxLines: 1,
                          style: style,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return Semantics(
      label: [
        'Mood by moment',
        for (final moment in moments)
          if (scores[moment] case final score?)
            '${momentLabel(moment)}, ${moodLabel(score)}',
      ].join('. '),
      excludeSemantics: true,
      child: chart,
    );
  }
}

class _DayCurvePainter extends CustomPainter {
  new(this.scores, {required this.pad, required this.colors});

  final List<MoodScore?> scores;

  /// space above 5 and under 1 (half a label)
  final double pad;

  final LmColors colors;

  static const _dotSize = 18.0;
  static const _ringWidth = 1.0;
  static const _lineWidth = 2.0;

  @override
  void paint(Canvas canvas, Size size) {
    double y(MoodScore score) =>
        pad + (5 - score.value) / 4 * (size.height - 2 * pad);
    Offset dot(int i, MoodScore score) =>
        Offset((i + 0.5) / scores.length * size.width, y(score));

    final grid = Paint()
      ..color = colors.background
      ..strokeWidth = 1;
    for (final score in MoodScore.values) {
      canvas.drawLine(Offset(0, y(score)), Offset(size.width, y(score)), grid);
    }

    final line = Paint()
      ..color = colors.textPrimary
      ..strokeWidth = _lineWidth
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < scores.length - 1; i++) {
      if ((scores[i], scores[i + 1]) case (final from?, final to?)) {
        canvas.drawLine(dot(i, from), dot(i + 1, to), line);
      }
    }

    for (final (i, score) in scores.indexed) {
      if (score == null) continue;

      canvas.drawCircle(
        dot(i, score),
        _dotSize / 2,
        Paint()..color = colors.mood(score),
      );
      // only the moods too close to the tile (rough on firefly, great on dawn)
      if (colors.moodOutline(score) case final outline?) {
        canvas.drawCircle(
          dot(i, score),
          (_dotSize - _ringWidth) / 2,
          Paint()
            ..color = outline
            ..style = PaintingStyle.stroke
            ..strokeWidth = _ringWidth,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DayCurvePainter old) =>
      old.pad != pad || old.colors != colors || !listEquals(old.scores, scores);
}
