import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely/app.dart';
import 'package:lumaely/core/router/app_router.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/data/vault/vault_state.dart';
import 'package:lumaely/features/entry/ui/edit_entry_page.dart';
import 'package:lumaely/features/entry/ui/entry_page.dart';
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

  final day = LocalDate(2021, 5, 2);
  const good = WholeDayMood(MoodScore.good);
  final moments = MomentMoods(const {
    Moment.morning: MoodScore.okay,
    Moment.noon: MoodScore.good,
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
    ProviderScope.containerOf(tester.element(find.byType(App)))
        .read(appRouterProvider)
        .go(path);
    await tester.pumpAndSettle();
  }

  Future<void> openDay(WidgetTester tester) =>
      open(tester, RouterPaths.dayOn(day));

  testWidgets('moment by moment: the average and the curve', (tester) async {
    await entries.save(day, moods: moments, journal: 'Long walk\nthen rain');
    await openDay(tester);

    expect(find.text('Sunday, May 2, 2021'), findsOneWidget);
    expect(find.text('4.0'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.text('Average mood'), findsOneWidget);
    final curve = tester.widget<LmDayCurve>(find.byType(LmDayCurve));
    expect(curve.scores, moments.scores);
    expect(find.text('Long walk\nthen rain'), findsOneWidget);
  });

  testWidgets('the tabs: journal first, the others to come', (tester) async {
    await entries.save(day, moods: good);
    await openDay(tester);
    expect(find.text('Nothing written this day.'), findsOneWidget);

    for (final tab in ['Activities', 'Patterns']) {
      await tester.tap(find.text(tab));
      await tester.pump();
      expect(find.text('wip lol'), findsOneWidget, reason: tab);
    }

    await tester.tap(find.text('Journal'));
    await tester.pump();
    expect(find.text('Nothing written this day.'), findsOneWidget);
  });

  testWidgets('the whole day: one score, no curve', (tester) async {
    await entries.save(day, moods: good);
    await openDay(tester);

    expect(find.text('Whole day'), findsOneWidget);
    expect(find.byType(LmDayCurve), findsNothing);
  });

  testWidgets('the score is said once, in words', (tester) async {
    final semantics = tester.ensureSemantics();
    await entries.save(day, moods: moments);
    await openDay(tester);

    expect(
      find.bySemanticsLabel('Good, 4 of 5. 3 moments. Average mood'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('4.0'), findsNothing);
    semantics.dispose();
  });

  group('the "More" menu', () {
    Future<void> openMenu(WidgetTester tester) async {
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
    }

    testWidgets('Edit opens its page, back shows what changed', (tester) async {
      await entries.save(day, moods: good);
      await openDay(tester);
      await openMenu(tester);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditEntryPage>(find.byType(EditEntryPage)).date,
        day,
      );

      await entries.save(day, moods: good, journal: 'Long walk');
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Long walk'), findsOneWidget);
    });

    testWidgets('no Edit button under the day, only the menu', (tester) async {
      await entries.save(day, moods: good);
      await openDay(tester);

      expect(find.text('Edit'), findsNothing);
    });

    testWidgets('Delete asks, removes the day, then shows the journal', (
      tester,
    ) async {
      await entries.save(day, moods: good);
      await openDay(tester);
      await openMenu(tester);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this entry?'), findsOneWidget);
      await tester.tap(find.text('Delete entry'));
      await tester.pumpAndSettle();

      expect(entries.days, isNot(contains(day)));
      expect(find.byType(DayPage), findsNothing);
      expect(find.byType(JournalPage), findsOneWidget);
    });

    testWidgets('Cancel keeps the day and its page', (tester) async {
      await entries.save(day, moods: good);
      await openDay(tester);
      await openMenu(tester);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(entries.days, contains(day));
      expect(find.byType(DayPage), findsOneWidget);
    });

    testWidgets('no entry: no menu', (tester) async {
      await openDay(tester);

      expect(find.byTooltip('More'), findsNothing);
    });
  });

  testWidgets('no entry: invites to write it', (tester) async {
    await openDay(tester);

    expect(find.text('No entry for this day yet.'), findsOneWidget);
    await tester.tap(find.text('Write this day’s entry'));
    await tester.pumpAndSettle();

    expect(tester.widget<EntryPage>(find.byType(EntryPage)).date, day);
  });

  testWidgets('opened by its path: back goes to the journal', (tester) async {
    await entries.save(day, moods: good);
    await openDay(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(DayPage), findsNothing);
    expect(find.byType(JournalPage), findsOneWidget);
  });

  testWidgets('no such day, or a day to come: the journal', (tester) async {
    for (final path in [
      RouterPaths.dayOn(LocalDate(2026, 10, 30)),
      '${RouterPaths.journal}/2026-02-30',
      '${RouterPaths.journal}/hello',
    ]) {
      await open(tester, path);

      expect(find.byType(DayPage), findsNothing, reason: path);
      expect(find.byType(JournalPage), findsOneWidget, reason: path);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a day that can’t be read can be tried again', (tester) async {
    await entries.save(day, moods: good);
    entries.readError = Exception('disk');
    await openDay(tester);
    expect(find.text('This day could not be read.'), findsOneWidget);

    entries.readError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Whole day'), findsOneWidget);
  });

  testWidgets('large text: a list instead of the curve, guidelines met', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    await entries.save(day, moods: moments, journal: 'Long walk. ' * 30);
    await openDay(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(LmDayCurve), findsNothing);
    expect(
      find.descendant(
        of: find.byType(DayPage),
        matching: find.byType(LmTileRow, skipOffstage: false),
      ),
      findsNWidgets(3),
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));

    await entries.delete(day);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('No entry for this day yet.'), findsOneWidget);
    semantics.dispose();
  });
}
