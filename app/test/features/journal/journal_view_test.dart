import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely/features/journal/application/journal_view.dart';
import 'package:lumaely_core/lumaely_core.dart';

void main() {
  test('monthsBefore: over the years', () {
    final march = LocalDate(2026, 3, 1);

    expect(monthsBefore(march, 0), march);
    expect(monthsBefore(march, 2), LocalDate(2026, 1, 1));
    expect(monthsBefore(march, 3), LocalDate(2025, 12, 1));
    expect(monthsBefore(march, 27), LocalDate(2023, 12, 1));
  });

  test('monthsBetween: the same month is 0', () {
    expect(monthsBetween(LocalDate(2026, 10, 3), LocalDate(2026, 10, 29)), 0);
    expect(monthsBetween(LocalDate(2025, 11, 30), LocalDate(2026, 2, 1)), 3);
  });
}
