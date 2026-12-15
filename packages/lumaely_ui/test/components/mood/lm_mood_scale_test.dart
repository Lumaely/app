import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const colors = LmColors.dawn;

  Future<void> pump(WidgetTester tester, double average) => tester.pumpWidget(
    MaterialApp(
      theme: LmThemeData.dawn,
      home: Scaffold(
        body: Center(child: LmMoodScale(average: average)),
      ),
    ),
  );

  RenderObject bar(WidgetTester tester) => tester.renderObject(
    find
        .descendant(
          of: find.byType(LmMoodScale),
          matching: find.byType(CustomPaint),
        )
        .first,
  );

  // where the filled part ends: the right of the last clip before a fill
  double? filledTo(WidgetTester tester) {
    double? end;
    Rect? clip;
    expect(
      bar(tester),
      paints..everything((method, arguments) {
        if (method == #clipRect) clip = arguments[0] as Rect;
        if (method == #drawRRect &&
            (arguments[1] as Paint).color.toARGB32() ==
                colors.actionPrimary.toARGB32()) {
          end = clip!.right;
        }
        return true;
      }),
    );
    return end;
  }

  for (final average in [1.5, 2.8, 4.0, 5.0]) {
    testWidgets('filled up to $average', (tester) async {
      await pump(tester, average);

      expect(filledTo(tester), LmMoodScale.xOf(average));
    });
  }

  testWidgets('1: nothing filled yet', (tester) async {
    await pump(tester, 1);

    expect(filledTo(tester), isNull);
  });

  testWidgets('each number is on its place', (tester) async {
    await pump(tester, 3);

    final left = tester.getTopLeft(find.byType(LmMoodScale)).dx;
    for (var number = 1; number <= 5; number++) {
      expect(
        tester.getCenter(find.text('$number')).dx - left,
        moreOrLessEquals(LmMoodScale.xOf(number.toDouble()), epsilon: 0.5),
      );
    }
  });

  testWidgets('only the number passed is dark: 2.8 -> 2', (tester) async {
    await pump(tester, 2.8);

    for (var number = 1; number <= 5; number++) {
      expect(
        tester.widget<Text>(find.text('$number')).style!.color,
        number == 2 ? colors.textPrimary : colors.textSecondary,
        reason: '$number',
      );
    }
  });

  testWidgets('no knob: it doesn’t look like it can be moved', (tester) async {
    await pump(tester, 3.5);

    expect(bar(tester), isNot(paints..circle()));
  });

  testWidgets('screen readers skip it', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, 4);

    expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
    semantics.dispose();
  });
}
