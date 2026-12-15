import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoMenuItem;
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely/app.dart';
import 'package:lumaely/core/router/app_router.dart';
import 'package:lumaely/core/router/router_paths.dart';
import 'package:lumaely/data/vault/vault_state.dart';
import 'package:lumaely/features/entry/ui/edit_entry_page.dart';
import 'package:lumaely/features/entry/ui/entry_page.dart';
import 'package:lumaely/features/journal/application/journal_view.dart';
import 'package:lumaely/features/journal/ui/day_page.dart';
import 'package:lumaely/features/journal/ui/journal_month_view.dart';
import 'package:lumaely/features/journal/ui/journal_page.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_data/lumaely_data.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/fake_entry_repository.dart';
import '../../helpers/fake_vault.dart';
import '../../helpers/memory_device_settings.dart';
import '../../helpers/test_diary.dart';

void main() {
  late LocalDiary diary;
  late FakeEntryRepository entries;

  final today = LocalDate(2026, 10, 29);
  const good = WholeDayMood(MoodScore.good);

  setUpAll(() async => diary = await createTestDiary());
  setUp(() => entries = FakeEntryRepository());

  late MemoryDeviceSettings settings;
  setUp(
    () =>
        settings = MemoryDeviceSettings()
          ..values[JournalViewChoice.key] = JournalView.list.name,
  );

  Future<void> launch(WidgetTester tester) async {
    await launchApp(
      tester,
      () async => VaultOpen(diary),
      entries: entries,
      clock: DateTime(2026, 10, 29, 12).toUtc,
      settings: settings,
    );
    await tester.pumpAndSettle();
    ProviderScope.containerOf(tester.element(find.byType(App)))
        .read(appRouterProvider)
        .go(RouterPaths.journal);
    await tester.pumpAndSettle();
  }

  Future<void> writeDays(Iterable<int> daysAgo) async {
    for (final days in daysAgo) {
      await entries.save(today.addDays(-days), moods: good);
    }
  }

  final list = find.byType(CustomScrollView);

  // the one above the list, not the titles of the list itself
  Finder stickyMonth(String text) => find.descendant(
    of: find.byWidgetPredicate(
      (widget) => widget is ValueListenableBuilder<double>,
    ),
    matching: find.text(text),
  );

  testWidgets('nothing written: invites to write today', (tester) async {
    await launch(tester);

    expect(find.text('Your journal starts today'), findsOneWidget);
    await tester.tap(find.text('Write today’s entry'));
    await tester.pumpAndSettle();

    expect(tester.widget<EntryPage>(find.byType(EntryPage)).date, today);
  });

  testWidgets('the days by month, newest first', (tester) async {
    await writeDays([0, 2, 29]);
    await launch(tester);

    final texts = [
      'October 2026',
      'Thursday, Oct 29',
      'Tuesday, Oct 27',
      'September 2026',
      'Wednesday, Sep 30',
    ];
    final tops = [
      for (final text in texts) tester.getTopLeft(find.text(text)).dy,
    ];
    expect(tops, [...tops]..sort());
  });

  testWidgets('a divider between the months only', (tester) async {
    await writeDays([0, 2, 29, 60]);
    await launch(tester);

    final dividers = find.byWidgetPredicate(
      (widget) => widget is Divider && widget.indent == null,
    );
    expect(dividers, findsNWidgets(2));
  });

  testWidgets('the month stays at the top, pushed by the next one', (
    tester,
  ) async {
    // all of october, then september
    await writeDays([for (var days = 0; days < 59; days++) days]);
    await launch(tester);
    expect(stickyMonth('October 2026'), findsNothing);

    await tester.drag(list, const Offset(0, -300));
    await tester.pump();
    final top = tester.getTopLeft(list).dy;
    expect(tester.getTopLeft(stickyMonth('October 2026')).dy, top);
    // hides the whole lines, not only what is behind the text
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: stickyMonth('October 2026'),
                  matching: find.byType(ColoredBox),
                )
                .first,
          )
          .width,
      tester.getSize(list).width,
    );

    // the title of september, just under the top
    final september = find.text('September 2026');
    await tester.scrollUntilVisible(
      september,
      200,
      scrollable: find.descendant(of: list, matching: find.byType(Scrollable)),
    );
    final scroll = Scrollable.of(tester.element(september.first)).position;
    scroll.jumpTo(scroll.pixels - 10);
    await tester.pump();
    final pushed = tester.getRect(stickyMonth('October 2026'));
    expect(pushed.top, lessThan(top));
    expect(
      pushed.bottom + LmTileGroupTitle.gap,
      tester.getTopLeft(september).dy,
    );

    scroll.jumpTo(scroll.pixels + 50);
    await tester.pump();
    expect(stickyMonth('October 2026'), findsNothing);
    expect(tester.getTopLeft(stickyMonth('September 2026')).dy, top);
  });

  testWidgets(
    'screen readers skip the month at the top, they heard its title',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await writeDays([for (var days = 0; days < 59; days++) days]);
      await launch(tester);

      await tester.drag(list, const Offset(0, -40));
      await tester.pump();

      expect(stickyMonth('October 2026'), findsOneWidget);
      expect(find.bySemanticsLabel('October 2026'), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets('a day opens, and back returns to the list', (tester) async {
    await writeDays([0, 2]);
    await launch(tester);

    await tester.tap(find.text('Tuesday, Oct 27'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<DayPage>(find.byType(DayPage)).date,
      today.addDays(-2),
    );
    expect(find.byType(LmTabBar), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(DayPage), findsNothing);
    expect(find.byType(JournalPage), findsOneWidget);
  });

  testWidgets('follows the diary', (tester) async {
    await writeDays([2]);
    await launch(tester);

    await entries.save(today, moods: good, journal: 'Long walk');
    await tester.pumpAndSettle();
    expect(find.text('Thursday, Oct 29'), findsOneWidget);
    expect(find.text('Long walk'), findsOneWidget);

    await entries.save(today, moods: good, journal: 'Rain');
    await tester.pumpAndSettle();
    expect(find.text('Rain'), findsOneWidget);

    await entries.delete(today);
    await tester.pumpAndSettle();
    expect(find.text('Thursday, Oct 29'), findsNothing);
  });

  testWidgets('many years: only what is on screen is built and read', (
    tester,
  ) async {
    await writeDays([for (var days = 0; days < 2500; days++) days]);
    await launch(tester);

    expect(
      find.byType(LmDayRow, skipOffstage: false).evaluate().length,
      lessThan(40),
    );
    // the week of Today, then the first months
    expect(entries.ranges.length, lessThan(4));

    await tester.fling(list, const Offset(0, -3000), 5000);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.byType(LmDayRow, skipOffstage: false).evaluate().length,
      lessThan(40),
    );
  });

  testWidgets('a diary that can’t be read can be tried again', (tester) async {
    entries.readError = Exception('disk');
    await launch(tester);
    expect(find.text('Your diary could not be read.'), findsOneWidget);

    entries.readError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text('Your journal starts today'), findsOneWidget);
  });

  testWidgets('large text fits, and the guidelines are met', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..physicalSize = const Size(375, 667)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final semantics = tester.ensureSemantics();
    await launch(tester);

    for (final written in [false, true]) {
      if (written) {
        await writeDays([0, 1, 40]);
        await tester.pumpAndSettle();
      }

      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    semantics.dispose();
  });

  group('views', () {
    Finder dayCell(LocalDate date) => find.byWidgetPredicate(
      (widget) => widget is LmCalendarDay && widget.date == date,
    );

    Future<void> launchOn(WidgetTester tester, JournalView? view) async {
      // a phone: the whole month on screen
      tester.view
        ..physicalSize = const Size(402, 874)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      settings.values.remove(JournalViewChoice.key);
      if (view != null) {
        settings.values[JournalViewChoice.key] = view.name;
      }
      await launch(tester);
    }

    Future<void> choose(WidgetTester tester, String view) async {
      await tester.tap(find.byTooltip('View'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(view));
      await tester.pumpAndSettle();
    }

    group('long press on a written day', () {
      Finder rowOf(LocalDate date) => find.byWidgetPredicate(
        (widget) => widget is LmDayRow && widget.entry.date == date,
      );

      Future<void> deleteIt(WidgetTester tester) async {
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Delete entry'));
        await tester.pumpAndSettle();
      }

      testWidgets('list: Delete asks, then the day is gone from the list', (
        tester,
      ) async {
        await writeDays([2, 5]);
        await launchOn(tester, JournalView.list);

        await tester.longPress(rowOf(today.addDays(-2)));
        await tester.pumpAndSettle();
        expect(find.text('Edit'), findsOneWidget);
        await deleteIt(tester);

        expect(entries.days.keys, [today.addDays(-5)]);
        expect(rowOf(today.addDays(-2)), findsNothing);
        expect(rowOf(today.addDays(-5)), findsOneWidget);
        expect(find.byType(JournalPage), findsOneWidget);
      });

      testWidgets('month: Edit opens the edit page', (tester) async {
        await writeDays([2]);
        await launchOn(tester, JournalView.month);

        await tester.longPress(dayCell(today.addDays(-2)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();

        expect(
          tester.widget<EditEntryPage>(find.byType(EditEntryPage)).date,
          today.addDays(-2),
        );
      });

      testWidgets('month: Delete, from the calendar', (tester) async {
        await writeDays([2]);
        await launchOn(tester, JournalView.month);

        await tester.longPress(dayCell(today.addDays(-2)));
        await tester.pumpAndSettle();
        await deleteIt(tester);

        expect(entries.days, isEmpty);
        final calendar = tester.widget<LmMonthCalendar>(
          find.byType(LmMonthCalendar),
        );
        expect(calendar.entries, isEmpty);
      });

      testWidgets('a day not written: no menu', (tester) async {
        await writeDays([2]);
        await launchOn(tester, JournalView.month);

        await tester.longPress(dayCell(today.addDays(-3)));
        await tester.pumpAndSettle();

        expect(find.text('Delete'), findsNothing);
      });

      testWidgets('scrolling calendar: the same menu', (tester) async {
        await writeDays([2]);
        await launchOn(tester, JournalView.scrollingCalendar);

        await tester.longPress(dayCell(today.addDays(-2)));
        await tester.pumpAndSettle();

        expect(find.text('Edit'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);
      });

      testWidgets('screen readers: Edit and Delete are actions of the day', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await writeDays([2]);
        await launchOn(tester, JournalView.list);

        final actions = tester
            .getSemantics(rowOf(today.addDays(-2)))
            .getSemanticsData()
            .customSemanticsActionIds!
            .map((id) => CustomSemanticsAction.getAction(id)!.label);
        expect(actions, ['Edit', 'Delete']);
        semantics.dispose();
      });
    });

    testWidgets('month by default, this month', (tester) async {
      await launchOn(tester, null);

      expect(find.byType(LmMonthCalendar), findsOneWidget);
      expect(find.text('October 2026'), findsOneWidget);
      expect(find.byTooltip('Calendar legend'), findsOneWidget);
    });

    testWidgets('the menu: a check on the view shown', (tester) async {
      await launchOn(tester, null);

      await tester.tap(find.byTooltip('View'));
      await tester.pumpAndSettle();

      expect(find.text('Month'), findsOneWidget);
      expect(find.text('Scrolling calendar'), findsOneWidget);
      expect(find.text('List'), findsOneWidget);
      final check = find.byWidgetPredicate(
        (widget) => widget is LmIcon && widget.icon == LmIcons.check,
      );
      expect(
        find.ancestor(
          of: check,
          matching: find.widgetWithText(CupertinoMenuItem, 'Month'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the menu: the view shown is selected for screen readers', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await launchOn(tester, null);
      await tester.tap(find.byTooltip('View'));
      await tester.pumpAndSettle();

      expect(
        find.semantics.byLabel('Month'),
        isSemantics(isSelected: true, hasTapAction: true),
      );
      expect(
        find.semantics.byLabel('List'),
        isSemantics(isSelected: false, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('a view chosen is kept on the device', (tester) async {
      await launchOn(tester, null);

      await choose(tester, 'List');

      expect(find.byType(LmMonthCalendar), findsNothing);
      expect(find.byTooltip('Calendar legend'), findsNothing);
      expect(settings.values[JournalViewChoice.key], JournalView.list.name);
    });

    testWidgets('month: the months before with the arrows, or a swipe', (
      tester,
    ) async {
      await launchOn(tester, JournalView.month);
      final next = find.byWidgetPredicate(
        (widget) => widget is LmIconButton && widget.label == 'Next month',
      );
      expect(tester.widget<LmIconButton>(next).onPressed, isNull);

      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOneWidget);

      await tester.fling(
        find.byType(LmMonthCalendar),
        const Offset(-300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);

      await tester.fling(
        find.byType(LmMonthCalendar),
        const Offset(300, 0),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.text('September 2026'), findsOneWidget);
    });

    testWidgets('month: the month before is ready on the first frame', (
      tester,
    ) async {
      await writeDays([40, 70]);
      await launchOn(tester, JournalView.month);

      for (final date in [today.addDays(-40), today.addDays(-70)]) {
        await tester.tap(find.byTooltip('Previous month'));
        // one frame, no time to read the diary
        await tester.pump();

        final calendar = tester.widget<LmMonthCalendar>(
          find.byType(LmMonthCalendar),
        );
        expect(calendar.month, date.month);
        expect(calendar.entries.keys, contains(date));
      }
    });

    testWidgets('month: the last days written under it', (tester) async {
      await writeDays([0, 2, 5, 40]);
      await launchOn(tester, JournalView.month);

      expect(find.text('Recent entries'), findsOneWidget);
      expect(
        find.byType(LmDayRow),
        findsNWidgets(JournalMonthView.recentCount),
      );
      expect(find.text('Thursday, Oct 29'), findsOneWidget);
      expect(find.text('Saturday, Sep 19'), findsNothing);
    });

    testWidgets('a written day opens its page, an empty one too', (
      tester,
    ) async {
      await writeDays([2]);
      await launchOn(tester, JournalView.month);

      for (final date in [today.addDays(-2), today.addDays(-3)]) {
        await tester.tap(dayCell(date));
        await tester.pumpAndSettle();
        expect(tester.widget<DayPage>(find.byType(DayPage)).date, date);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('a day to come can’t be opened', (tester) async {
      await launchOn(tester, JournalView.month);

      await tester.tap(dayCell(today.addDays(1)));
      await tester.pumpAndSettle();

      expect(find.byType(DayPage), findsNothing);
    });

    testWidgets('scrolling calendar: newest month first, back a year', (
      tester,
    ) async {
      await launchOn(tester, JournalView.scrollingCalendar);

      final months = tester.widgetList<LmMonthCalendar>(
        find.byType(LmMonthCalendar),
      );
      expect((months.first.year, months.first.month), (2026, 10));

      await tester.scrollUntilVisible(
        find.text('November 2025'),
        500,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('November 2025'), findsOneWidget);
      expect(find.text('October 2025'), findsNothing);
    });

    testWidgets('scrolling calendar: back to the first month written', (
      tester,
    ) async {
      await writeDays([800]);
      await launchOn(tester, JournalView.scrollingCalendar);

      await tester.scrollUntilVisible(
        find.text('August 2024'),
        500,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('August 2024'), findsOneWidget);
    });

    testWidgets('the menu open: guidelines met', (tester) async {
      final semantics = tester.ensureSemantics();
      await launchOn(tester, null);
      await tester.tap(find.byTooltip('View'));
      await tester.pumpAndSettle();

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });

    for (final view in [JournalView.month, JournalView.scrollingCalendar]) {
      testWidgets('${view.name}: guidelines met', (tester) async {
        final semantics = tester.ensureSemantics();
        await writeDays([0, 2]);
        await launchOn(tester, view);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        semantics.dispose();
      });
    }
  });
}
