import 'package:lumaely/data/settings/device_settings.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'journal_view.g.dart';

/// how the journal shows the days
/// - the names are stored: never rename them
enum JournalView { month, scrollingCalendar, list }

/// the view chosen on this device, month until one is chosen
@Riverpod(keepAlive: true)
class JournalViewChoice extends _$JournalViewChoice {
  static const key = 'journal_view';

  @override
  JournalView build() {
    final name = ref.watch(deviceSettingsProvider).read(key);

    return JournalView.values.asNameMap()[name] ?? JournalView.month;
  }

  Future<void> choose(JournalView view) async {
    state = view;
    await ref.read(deviceSettingsProvider).write(key, view.name);
  }
}

/// the first day of the month [count] months before [month]
/// (DateTime counts the months over the years: 2026-1 - 2 = 2025-11)
LocalDate monthsBefore(LocalDate month, int count) =>
    LocalDate.fromDateTime(DateTime(month.year, month.month - count));

/// how many months from [from] to [to], 0 for the same month
int monthsBetween(LocalDate from, LocalDate to) =>
    (to.year - from.year) * 12 + to.month - from.month;
