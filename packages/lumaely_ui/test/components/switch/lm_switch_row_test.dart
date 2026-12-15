import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<List<bool>> pump(
    WidgetTester tester, {
    bool value = false,
    bool enabled = true,
    String title = 'One mood for the whole day',
    ThemeData? theme,
  }) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? LmThemeData.dawn,
        home: Scaffold(
          body: Center(
            child: LmTile(
              child: LmSwitchRow(
                title: title,
                value: value,
                onChanged: enabled ? changes.add : null,
              ),
            ),
          ),
        ),
      ),
    );
    return changes;
  }

  testWidgets('a tap on the row or the switch toggles it', (tester) async {
    final changes = await pump(tester);

    await tester.tap(find.text('One mood for the whole day'));
    await tester.tap(find.byType(Switch));

    expect(changes, [true, true]);
  });

  testWidgets('on: a tap turns it off', (tester) async {
    final changes = await pump(tester, value: true);

    await tester.tap(find.text('One mood for the whole day'));

    expect(changes, [false]);
  });

  testWidgets('disabled: nothing happens', (tester) async {
    final changes = await pump(tester, enabled: false);

    await tester.tap(find.text('One mood for the whole day'));
    await tester.tap(find.byType(Switch));

    expect(changes, isEmpty);
  });

  testWidgets('one switch with its name for screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, value: true);

    expect(
      tester.getSemantics(find.byType(LmSwitchRow)),
      isSemantics(
        label: 'One mood for the whole day',
        hasToggledState: true,
        isToggled: true,
        hasEnabledState: true,
        isEnabled: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('a long name wraps, the row grows', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, title: 'One mood for the whole day ' * 3);

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(LmSwitchRow)).height,
      greaterThan(kMinInteractiveDimension),
    );
  });

  for (final (name, theme) in [
    ('dawn', LmThemeData.dawn),
    ('firefly', LmThemeData.firefly),
  ]) {
    testWidgets('$name: guidelines met', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, theme: theme);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
