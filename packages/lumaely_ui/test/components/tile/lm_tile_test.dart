import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? LmThemeData.dawn,
    home: Scaffold(
      body: Center(
        child: Padding(padding: const EdgeInsets.all(20), child: child),
      ),
    ),
  );
}

LmTileGroup _group({
  int rows = 3,
  String? title = 'Settings',
  LmTileGroupTitleVariant titleVariant = LmTileGroupTitleVariant.label,
}) {
  return LmTileGroup(
    title: title,
    titleVariant: titleVariant,
    children: [
      for (var i = 0; i < rows; i++)
        LmTileRow(
          leading: const LmTileIcon(LmIcons.bell),
          title: 'Row $i',
          value: 'Value $i',
          onTap: () {},
        ),
    ],
  );
}

void main() {
  group('LmTileGroup', () {
    testWidgets('puts a divider between rows only', (tester) async {
      await tester.pumpWidget(_app(_group(rows: 4)));

      expect(find.byType(LmTileRow), findsNWidgets(4));
      expect(find.byType(Divider), findsNWidgets(3));
    });

    testWidgets('has no divider with one row', (tester) async {
      await tester.pumpWidget(_app(_group(rows: 1)));

      expect(find.byType(Divider), findsNothing);
    });

    testWidgets('reads its title as a heading', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(_group()));

      expect(
        tester.getSemantics(find.text('Settings')),
        isSemantics(label: 'Settings', isHeader: true),
      );
      semantics.dispose();
    });

    testWidgets('styles the title by variant', (tester) async {
      final colors = LmThemeData.dawn.extension<LmTheme>()!.colors;
      final expected = {
        LmTileGroupTitleVariant.label: (
          LmTypography.labelMedium,
          colors.textSecondary,
        ),
        LmTileGroupTitleVariant.heading: (
          LmTypography.titleMedium,
          colors.textPrimary,
        ),
      };

      for (final MapEntry(key: variant, value: (style, color))
          in expected.entries) {
        await tester.pumpWidget(_app(_group(titleVariant: variant)));

        final text = tester.widget<Text>(find.text('Settings'));
        expect(text.style?.fontSize, style.fontSize, reason: variant.name);
        expect(text.style?.color, color, reason: variant.name);
      }
    });

    testWidgets('has no title when none is given', (tester) async {
      await tester.pumpWidget(_app(_group(title: null)));

      expect(find.text('Settings'), findsNothing);
    });
  });

  group('LmTileRow', () {
    testWidgets('calls onTap and shows a chevron when tappable', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(title: 'Appearance', onTap: () => taps++),
          ),
        ),
      );

      await tester.tap(find.byType(LmTileRow));

      expect(taps, 1);
      expect(find.byType(InkWell), findsOneWidget);
      expect(find.byType(LmIcon), findsOneWidget);
    });

    testWidgets('has no chevron and no ink when not tappable', (tester) async {
      await tester.pumpWidget(
        _app(const LmTile(child: LmTileRow(title: 'Version'))),
      );

      expect(find.byType(InkWell), findsNothing);
      expect(find.byType(LmIcon), findsNothing);
    });

    testWidgets('destructive: red title and icon, no chevron', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(
              leading: const LmIcon(LmIcons.trash, size: 20),
              title: 'Delete this entry',
              destructive: true,
              onTap: () => taps++,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(LmTileRow));

      final red = LmThemeData.dawn.extension<LmTheme>()!.colors.errorText;
      final title = tester.widget<Text>(find.text('Delete this entry'));
      final icon = tester.element(find.byType(LmIcon));

      expect(taps, 1);
      expect(title.style?.color, red);
      expect(IconTheme.of(icon).color, red);
      // the trash icon only
      expect(find.byType(LmIcon), findsOneWidget);
    });

    testWidgets('is one button for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(
              leading: const LmTileIcon(LmIcons.appearance),
              title: 'Appearance',
              subtitle: 'Dawn by day',
              value: 'Automatic',
              onTap: () {},
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(LmTileRow)),
        matchesSemantics(
          label: 'Appearance\nDawn by day\nAutomatic',
          isButton: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('reads its semantic label instead of the texts', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          const LmTile(
            child: LmTileRow(
              title: 'Oct 29',
              excerpt: 'Long walk',
              semanticLabel: 'October 29',
            ),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(LmTileRow)),
        matchesSemantics(label: 'October 29'),
      );
      semantics.dispose();
    });

    testWidgets('is at least ${LmTileRow.minHeight} high', (tester) async {
      await tester.pumpWidget(
        _app(const LmTile(child: LmTileRow(title: 'Version'))),
      );

      expect(
        tester.getSize(find.byType(LmTileRow)).height,
        greaterThanOrEqualTo(LmTileRow.minHeight),
      );
    });

    testWidgets('keeps the value on the title line', (tester) async {
      await tester.pumpWidget(
        _app(
          const LmTile(
            child: LmTileRow(title: 'Appearance', value: 'Automatic'),
          ),
        ),
      );

      final title = tester.getRect(find.text('Appearance'));
      final value = tester.getRect(find.text('Automatic'));
      expect(value.left, greaterThan(title.right));
    });

    testWidgets('a value longer than half the row fits next to a short title', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // with the test font: 14 px per letter, so 168 px
      const value = '123456789012';
      await tester.pumpWidget(
        _app(
          const LmTile(
            child: LmTileRow(title: 'Mood', value: value),
          ),
        ),
      );

      final row = tester.getRect(find.byType(LmTileRow));
      final text = tester.getRect(find.text(value));
      expect(text.width, greaterThan(row.width / 2));
      expect(text.height, lessThan(LmTypography.bodyMedium.fontSize! * 2));
      expect(
        text.left,
        greaterThanOrEqualTo(tester.getRect(find.text('Mood')).right),
      );
    });

    testWidgets('a value that does not fit goes under the title', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(title: 'Title ' * 20, value: 'Value ' * 20),
          ),
        ),
      );

      final title = tester.getRect(find.textContaining('Title'));
      final value = tester.getRect(find.textContaining('Value'));
      expect(value.top, greaterThan(title.bottom));
      expect(value.left, title.left);
    });

    testWidgets('wraps long texts at text scale 200 %', (tester) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(
              leading: const LmTileIcon(LmIcons.bell),
              title: 'Reminder for the evening moment',
              subtitle: 'Only on the days you did not write',
              value: 'Every day at 21:00',
              onTap: () {},
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      // value under the title, not squeezed next to it
      final title = tester.getRect(find.textContaining('Reminder'));
      final value = tester.getRect(find.text('Every day at 21:00'));
      expect(value.top, greaterThan(title.bottom));
    });

    testWidgets('shows a focus ring with the keyboard', (tester) async {
      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(title: 'Appearance', onTap: () {}),
          ),
        ),
      );
      final focus = LmThemeData.dawn.extension<LmTheme>()!.colors.focus;
      bool isRing(Widget widget) {
        return widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).border?.top.color == focus;
      }

      expect(find.byWidgetPredicate(isRing), findsNothing);

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();

      expect(find.byWidgetPredicate(isRing), findsOneWidget);
    });
  });

  // flutter's built in a11y checks, in both themes
  final themes = {'Dawn': LmThemeData.dawn, 'Firefly': LmThemeData.firefly};
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    for (final variant in LmTileGroupTitleVariant.values) {
      testWidgets(
        '$name tile group (${variant.name} title) meets the accessibility '
        'guidelines',
        (tester) async {
          final semantics = tester.ensureSemantics();
          await tester.pumpWidget(
            _app(_group(titleVariant: variant), theme: theme),
          );

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          semantics.dispose();
        },
      );
    }

    testWidgets('$name destructive row meets the accessibility guidelines', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          LmTile(
            child: LmTileRow(
              leading: const LmIcon(LmIcons.trash, size: 20),
              title: 'Delete this entry',
              destructive: true,
              onTap: () {},
            ),
          ),
          theme: theme,
        ),
      );

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
