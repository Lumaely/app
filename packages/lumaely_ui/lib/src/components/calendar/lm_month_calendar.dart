import 'package:intl/intl.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/src/components/calendar/lm_calendar_day.dart';
import 'package:lumaely_ui/src/components/calendar/lm_weekday_letters.dart';
import 'package:lumaely_ui/src/theme/lm_theme.dart';
import 'package:lumaely_ui/src/tokens/lm_layout.dart';
import 'package:lumaely_ui/src/tokens/lm_typography.dart';
import 'package:material_ui/material_ui.dart';

/// one month of the journal: title, then weeks from monday
/// - pure presentation: entries in, taps out (no database, no state)
/// - [onDayTap] gets past days and today, with or without entry; future
///   days can't be tapped
/// - changing month is the screen's job ([action] can hold its buttons)
/// - the legend button (LmCalendarLegendButton) goes in the screen's top
///   bar, once, not in every month of the scrolling calendar
class LmMonthCalendar extends StatelessWidget {
  const new({
    required this.year,
    required this.month,
    required this.entries,
    required this.today,
    this.onDayTap,
    this.action,
    super.key,
  });

  final int year;

  /// 1 to 12
  final int month;

  /// the entries of this month, by date (others are ignored)
  final Map<LocalDate, DayEntry> entries;

  /// decides the today ring and which days can be tapped
  final LocalDate today;

  final ValueChanged<LocalDate>? onDayTap;

  /// after the title, e.g. buttons to change month
  final Widget? action;

  static const double titleGap = LmSpace.s4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final first = DateTime(year, month);
    // day 0 of next month = last day of this one
    final daysInMonth = DateTime(year, month + 1, 0).day;
    // monday first; blank cells before the 1st
    final blanks = first.weekday - DateTime.monday;
    final weeks = ((blanks + daysInMonth) / 7).ceil();
    final onDayTap = this.onDayTap;

    Widget cell(int index) {
      final day = index - blanks + 1;
      if (day < 1 || day > daysInMonth) {
        return const SizedBox.shrink();
      }
      final date = LocalDate(year, month, day);
      final tappable = onDayTap != null && !date.isAfter(today);
      return LmCalendarDay(
        date: date,
        entry: entries[date],
        isToday: date == today,
        onTap: tappable ? () => onDayTap(date) : null,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: LmSpace.s2,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: titleGap - LmSpace.s2),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    // FIXME: english for now, locale comes with translations
                    DateFormat('MMMM y').format(first),
                    style: LmTypography.titleLarge.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ),
        const LmWeekdayLetters(),
        for (var week = 0; week < weeks; week++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var weekday = 0; weekday < 7; weekday++)
                Expanded(child: cell(week * 7 + weekday)),
            ],
          ),
      ],
    );
  }
}
