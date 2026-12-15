import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

Widget _app({
  String selected = 'b',
  ValueChanged<String>? onChanged,
  ThemeData? theme,
}) {
  return MaterialApp(
    theme: theme ?? LmThemeData.dawn,
    home: Scaffold(
      body: Center(
        child: LmSegmentedTabs(
          tabs: const [
            ('a', 'Activities'),
            ('b', 'Patterns'),
            ('c', 'Journal'),
          ],
          selected: selected,
          onChanged: onChanged ?? (_) {},
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a tap gives the value of its tab', (tester) async {
    String? tapped;
    await tester.pumpWidget(_app(onChanged: (value) => tapped = value));

    await tester.tap(find.text('Journal'));

    expect(tapped, 'c');
  });

  testWidgets('the tabs share the width, and are 48 high each', (tester) async {
    await tester.pumpWidget(_app());

    final widths = {
      for (final label in ['Activities', 'Patterns', 'Journal'])
        tester
            .getSize(
              find.ancestor(
                of: find.text(label),
                matching: find.byType(InkWell),
              ),
            )
            .width,
    };
    expect(widths, hasLength(1));
    expect(
      tester.getSize(find.byType(LmSegmentedTabs<String>)).height,
      kMinInteractiveDimension + 2 * LmSegmentedTabs.padding,
    );
  });

  testWidgets('screen readers hear which one is shown', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app());

    expect(
      tester.getSemantics(find.text('Patterns')),
      isSemantics(
        label: 'Patterns',
        isSelected: true,
        isButton: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
        hasSelectedState: true,
      ),
    );
    semantics.dispose();
  });

  final themes = {'Dawn': LmThemeData.dawn, 'Firefly': LmThemeData.firefly};
  for (final MapEntry(key: name, value: theme) in themes.entries) {
    testWidgets('$name meets the accessibility guidelines', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(_app(theme: theme));

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      semantics.dispose();
    });
  }
}
