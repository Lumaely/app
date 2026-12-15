import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lumaely/core/time/today_provider.dart';
import 'package:lumaely/data/entries/entry_providers.dart';
import 'package:lumaely/features/journal/application/journal_view.dart';
import 'package:lumaely/features/journal/ui/day_menu.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

/// the months one under the other, newest first
/// - back to the first month written, a year at least
/// - built as they show: each month reads its own entries
class JournalCalendarList extends ConsumerWidget {
  const new({required this.onDayTap, super.key});

  final ValueChanged<LocalDate> onDayTap;

  /// months shown even without entries, this one included
  static const minMonths = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final thisMonth = today.firstOfMonth;
    final written = ref.watch(writtenDatesProvider).value ?? const {};
    final oldest = written.fold(today, (a, b) => b.isBefore(a) ? b : a);
    final count = monthsBetween(oldest, today) + 1;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        LmSpace.s5,
        LmSpace.s2,
        LmSpace.s5,
        LmSpace.s5,
      ),
      itemCount: count < minMonths ? minMonths : count,
      itemBuilder: (context, index) => _Month(
        month: monthsBefore(thisMonth, index),
        today: today,
        onDayTap: onDayTap,
      ),
      // same line between months as the list
      separatorBuilder: (context, _) => Divider(
        height: LmSpace.s8,
        thickness: 1,
        color: context.colors.border,
      ),
    );
  }
}

class _Month extends ConsumerWidget {
  const new({required this.month, required this.today, required this.onDayTap});

  final LocalDate month;
  final LocalDate today;
  final ValueChanged<LocalDate> onDayTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries =
        ref.watch(entriesBetweenProvider(month, month.lastOfMonth)).value ??
        const {};

    return LmMonthCalendar(
      year: month.year,
      month: month.month,
      entries: entries,
      today: today,
      onDayTap: onDayTap,
      wrapDay: (date, day) => entries.containsKey(date)
          ? DayLongPressMenu(date: date, child: day)
          : day,
    );
  }
}
