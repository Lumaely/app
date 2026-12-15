import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lumaely/core/time/today_provider.dart';
import 'package:lumaely/data/entries/entry_providers.dart';
import 'package:lumaely/features/journal/application/journal_view.dart';
import 'package:lumaely/features/journal/ui/day_menu.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// one month at a time, then the last days written
/// - other months: swipe, or the arrows (a swipe alone can't be done by
///   everyone)
/// - no month after this one
class JournalMonthView extends ConsumerStatefulWidget {
  const new({required this.onDayTap, super.key});

  final ValueChanged<LocalDate> onDayTap;

  /// how many last days written are shown under the month
  static const recentCount = 3;

  @override
  ConsumerState<JournalMonthView> createState() => _JournalMonthViewState();
}

class _JournalMonthViewState extends ConsumerState<JournalMonthView> {
  /// how many months before this one
  var _back = 0;

  // a quick swipe, not a slow drag
  static const _swipeSpeed = 300.0;

  /// months read before the one shown
  static const _readAhead = 2;

  void _older() => setState(() => _back++);

  void _newer() => setState(() => _back--);

  @override
  Widget build(BuildContext context) {
    final today = ref.watch(todayProvider);
    EntriesBetweenProvider monthBack(int back) {
      final month = monthsBefore(today.firstOfMonth, back);
      return entriesBetweenProvider(month, month.lastOfMonth);
    }

    final month = monthsBefore(today.firstOfMonth, _back);
    final entries = ref.watch(monthBack(_back)).value ?? const {};

    // read ahead: the months around are ready before they show (no empty
    // month for a frame), kept as long as they are next to it
    for (var back = _back - 1; back <= _back + _readAhead; back++) {
      if (back >= 0 && back != _back) {
        ref.listen(monthBack(back), (_, _) {});
      }
    }
    final recent = (ref.watch(writtenDatesProvider).value?.toList() ?? [])
      ..sort((a, b) => b.compareTo(a));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        LmSpace.s5,
        LmSpace.s2,
        LmSpace.s5,
        LmSpace.s5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: LmSpace.s6,
        children: [
          GestureDetector(
            // the gaps between the days too
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (details) {
              final speed = details.primaryVelocity ?? 0;
              // to the right: the month before
              if (speed > _swipeSpeed) {
                _older();
              } else if (speed < -_swipeSpeed && _back > 0) {
                _newer();
              }
            },
            child: LmMonthCalendar(
              year: month.year,
              month: month.month,
              entries: entries,
              today: today,
              onDayTap: widget.onDayTap,
              wrapDay: (date, day) => entries.containsKey(date)
                  ? DayLongPressMenu(date: date, child: day)
                  : day,
              action: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: LmSpace.s2,
                children: [
                  LmIconButton(
                    icon: LmIcons.chevronLeft,
                    label: 'Previous month',
                    onPressed: _older,
                  ),
                  LmIconButton(
                    icon: LmIcons.chevronRight,
                    label: 'Next month',
                    onPressed: _back > 0 ? _newer : null,
                  ),
                ],
              ),
            ),
          ),
          if (recent.isNotEmpty)
            LmTileGroup(
              title: 'Recent entries',
              children: [
                for (final date in recent.take(JournalMonthView.recentCount))
                  _RecentDay(date: date, onTap: () => widget.onDayTap(date)),
              ],
            ),
        ],
      ),
    );
  }
}

class _RecentDay extends ConsumerWidget {
  const new({required this.date, required this.onTap});

  final LocalDate date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entry = ref.watch(dayEntryProvider(date)).value;

    // as high as a row while it loads: nothing jumps
    return entry == null
        ? const SizedBox(height: LmTileRow.minHeight)
        : DayLongPressMenu(
            date: date,
            child: LmDayRow(entry: entry, onTap: onTap),
          );
  }
}
