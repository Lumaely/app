import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lumaely/app.dart';
import 'package:lumaely/core/router/app_router.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/data/vault/vault_state.dart';
import 'package:lumaely/features/entry/ui/edit_entry_page.dart';
import 'package:lumaely/features/journal/ui/day_page.dart';
import 'package:lumaely/features/journal/ui/journal_page.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_data/lumaely_data.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_entry_repository.dart';
import '../../helpers/fake_vault.dart';
import '../../helpers/test_diary.dart';

void main() {
  late LocalDiary diary;
  late FakeEntryRepository entries;

  final day = LocalDate(2026, 10, 27);
  final moments = MomentMoods(const {
    Moment.morning: MoodScore.okay,
    Moment.evening: MoodScore.great,
  });

  setUpAll(() async => diary = await createTestDiary());
  setUp(() => entries = FakeEntryRepository());

  Future<void> open(WidgetTester tester, String path) async {
    await launchApp(
      tester,
      () async => VaultOpen(diary),
      entries: entries,
      clock: DateTime(2026, 10, 29, 12).toUtc,
    );
    await tester.pumpAndSettle();
    GoRouter router() =>
        ProviderScope.containerOf(tester.element(find.byType(App)))
            .read(appRouterProvider);

    // like a tap on Edit: the day page is shown first
    router().go(RouterPaths.dayOn(day));
    await tester.pumpAndSettle();
    // completes when the page is closed: not awaited
    router().push(path).ignore();
    await tester.pumpAndSettle();
  }

  Future<void> openEdit(WidgetTester tester) =>
      open(tester, RouterPaths.editOn(day));

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  LmButton save(WidgetTester tester) =>
      tester.widget<LmButton>(find.widgetWithText(LmButton, 'Save'));

  testWidgets('shows the day as it is, nothing to save yet', (tester) async {
    await entries.save(day, moods: moments, journal: 'Long walk');
    await openEdit(tester);

    expect(find.text('Tue, Oct 27, 2026'), findsOneWidget);
    expect(
      tester.widget<LmMoodCurve>(find.byType(LmMoodCurve)).scores,
      moments.scores,
    );
    expect(find.text('Long walk'), findsOneWidget);
    expect(tester.widget<LmSwitchRow>(find.byType(LmSwitchRow)).value, isFalse);
    expect(save(tester).onPressed, isNull);
  });

  testWidgets('Save saves the moods and the text, then goes back', (
    tester,
  ) async {
    await entries.save(day, moods: moments, journal: 'Long walk');
    await openEdit(tester);

    await tester.enterText(find.byType(TextField), 'Long walk, then rain ');
    await tester.pump();
    await tapText(tester, 'Save');

    expect(entries.days[day]!.moods, moments);
    expect(entries.days[day]!.journal, 'Long walk, then rain');
    expect(find.byType(EditEntryPage), findsNothing);
    expect(find.byType(DayPage), findsOneWidget);
    expect(find.text('Long walk, then rain'), findsOneWidget);
  });

  testWidgets('the whole day switch shows one mood for the day', (
    tester,
  ) async {
    await entries.save(day, moods: moments);
    await openEdit(tester);

    await tapText(tester, 'One mood for the whole day');

    expect(find.byType(LmMoodCurve), findsNothing);
    expect(find.byType(LmMoodSlider), findsOneWidget);
    expect(tester.widget<LmSwitchRow>(find.byType(LmSwitchRow)).value, isTrue);
  });

  testWidgets('no mood in the mode shown: says so, saves nothing', (
    tester,
  ) async {
    await entries.save(day, moods: moments, journal: 'Long walk');
    await openEdit(tester);
    final before = entries.saves;

    await tapText(tester, 'One mood for the whole day');
    await tester.enterText(find.byType(TextField), 'Rain');
    await tester.pump();
    await tapText(tester, 'Save');

    expect(find.text('Set at least one mood first.'), findsOneWidget);
    expect(entries.saves, before);
    expect(find.byType(EditEntryPage), findsOneWidget);
  });

  testWidgets('leaving with changes asks first', (tester) async {
    await entries.save(day, moods: moments, journal: 'Long walk');
    await openEdit(tester);
    await tester.enterText(find.byType(TextField), 'Rain');
    await tester.pump();

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    await tapText(tester, 'Cancel');
    expect(find.byType(EditEntryPage), findsOneWidget);
    expect(find.text('Rain'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Discard changes');

    expect(find.byType(EditEntryPage), findsNothing);
    expect(entries.days[day]!.journal, 'Long walk');
  });

  testWidgets('a failed save keeps the changes on screen', (tester) async {
    await entries.save(day, moods: moments, journal: 'Long walk');
    await openEdit(tester);
    entries.saveError = Exception('disk full');

    await tester.enterText(find.byType(TextField), 'Rain');
    await tester.pump();
    await tapText(tester, 'Save');

    expect(find.text('Your day could not be saved'), findsOneWidget);
    await tapText(tester, 'OK');
    expect(find.byType(EditEntryPage), findsOneWidget);
    expect(find.text('Rain'), findsOneWidget);
  });

  testWidgets('a day to come: the journal', (tester) async {
    await launchApp(
      tester,
      () async => VaultOpen(diary),
      entries: entries,
      clock: DateTime(2026, 10, 29, 12).toUtc,
    );
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(App)))
        .read(appRouterProvider)
        .go(RouterPaths.editOn(LocalDate(2026, 10, 30)));
    await tester.pumpAndSettle();

    expect(find.byType(EditEntryPage), findsNothing);
    expect(find.byType(JournalPage), findsOneWidget);
  });

  group('delete', () {
    const message =
        'Tuesday, October 27, 2026 will be removed from your diary. '
        'This can’t be undone.';

    Future<void> tapDelete(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Delete this entry'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Delete this entry');
    }

    testWidgets('a day not written yet: nothing to delete', (tester) async {
      await openEdit(tester);

      expect(find.byType(EditEntryPage), findsOneWidget);
      expect(find.text('Delete this entry'), findsNothing);
    });

    testWidgets('asks first, Cancel keeps the day', (tester) async {
      await entries.save(day, moods: moments, journal: 'Long walk');
      await openEdit(tester);

      await tapDelete(tester);
      expect(find.text('Delete this entry?'), findsOneWidget);
      expect(find.text(message), findsOneWidget);

      await tapText(tester, 'Cancel');
      expect(entries.days, contains(day));
      expect(find.byType(EditEntryPage), findsOneWidget);
    });

    testWidgets('Delete entry removes the day, then shows the journal', (
      tester,
    ) async {
      await entries.save(day, moods: moments, journal: 'Long walk');
      await openEdit(tester);

      await tapDelete(tester);
      await tapText(tester, 'Delete entry');

      expect(entries.days, isNot(contains(day)));
      expect(find.byType(EditEntryPage), findsNothing);
      expect(find.byType(DayPage), findsNothing);
      expect(find.byType(JournalPage), findsOneWidget);
      expect(
        tester.takeAnnouncements().map((it) => it.message),
        contains('Entry deleted'),
      );
    });

    testWidgets('changes not saved: no discard question', (tester) async {
      await entries.save(day, moods: moments, journal: 'Long walk');
      await openEdit(tester);
      await tester.enterText(find.byType(TextField), 'Rain');
      await tester.pump();

      await tapDelete(tester);
      await tapText(tester, 'Delete entry');

      expect(find.text('Discard changes?'), findsNothing);
      expect(entries.days, isNot(contains(day)));
      expect(find.byType(JournalPage), findsOneWidget);
    });

    testWidgets('a failed delete keeps the day and the page', (tester) async {
      await entries.save(day, moods: moments, journal: 'Long walk');
      await openEdit(tester);
      entries.deleteError = Exception('disk full');

      await tapDelete(tester);
      await tapText(tester, 'Delete entry');

      expect(find.text('Your entry could not be deleted'), findsOneWidget);
      await tapText(tester, 'OK');
      expect(entries.days, contains(day));
      expect(find.byType(EditEntryPage), findsOneWidget);
    });

    testWidgets('guidelines met, dialog open', (tester) async {
      final semantics = tester.ensureSemantics();
      await entries.save(day, moods: moments, journal: 'Long walk');
      await openEdit(tester);

      await tapDelete(tester);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  });

  testWidgets('guidelines met', (tester) async {
    final semantics = tester.ensureSemantics();
    await entries.save(day, moods: moments, journal: 'Long walk');
    await openEdit(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });
}
