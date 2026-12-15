import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lumaely/data/moments/moments_provider.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// the moods of a day: the score, then one by one when there are several
class DayMoodsView extends StatelessWidget {
  const new({required this.moods, super.key});

  final DayMoods moods;

  @override
  Widget build(BuildContext context) {
    final moods = this.moods;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: LmSpace.s4,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: LmSpace.s2),
          child: _Score(moods),
        ),
        if (moods is MomentMoods) _Moments(moods.scores),
      ],
    );
  }
}

class _Score extends StatelessWidget {
  const new(this.moods);

  final DayMoods moods;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final average = shownAverage(moods.average);
    final (score, caption) = switch (moods) {
      WholeDayMood() => (averageText(average), 'Whole day'),
      MomentMoods() => (average.toStringAsFixed(1), 'Average mood'),
    };

    return Column(
      spacing: LmSpace.s5,
      children: [
        Semantics(
          label: '${moodSemantics(moods)}. $caption',
          excludeSemantics: true,
          child: Column(
            children: [
              // the digits have no part under the line: the space kept for
              // the letters that do (g, y) is cut, the top stays whole
              Align(
                alignment: Alignment.topCenter,
                heightFactor: 0.82,
                child: Text(
                  score,
                  style: LmTypography.displayHero.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Text(
                moodLabel(moodOfAverage(average)),
                style: LmTypography.titleLarge.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                style: LmTypography.labelMedium.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        LmMoodScale(average: average),
      ],
    );
  }
}

/// a curve, or a list when the text is too big for the names of the curve
class _Moments extends ConsumerWidget {
  const new(this.scores);

  final Map<Moment, MoodScore> scores;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(momentsProvider);
    // also the ones not used anymore, if the day has them
    final moments = [
      for (final moment in Moment.values)
        if (chosen.contains(moment) || scores.containsKey(moment)) moment,
    ];

    final fontSize = LmTypography.labelSmall.fontSize!;
    final textScale =
        MediaQuery.textScalerOf(context).scale(fontSize) / fontSize;

    if (textScale > LmDayCurve.maxTextScale) {
      return LmTileGroup(
        children: [
          for (final moment in moments)
            if (scores[moment] case final score?)
              LmTileRow(
                title: momentLabel(moment),
                value: '${score.value}/5 · ${moodLabel(score)}',
                semanticLabel: '${momentLabel(moment)}, ${moodLabel(score)}',
              ),
        ],
      );
    }

    return LmTile(
      child: Padding(
        padding: const EdgeInsets.all(LmSpace.s4),
        child: LmDayCurve(moments: moments, scores: scores),
      ),
    );
  }
}
