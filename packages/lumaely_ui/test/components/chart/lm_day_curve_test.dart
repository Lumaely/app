import 'package:flutter_test/flutter_test.dart';
import 'package:lumaely_core/lumaely_core.dart';
import 'package:lumaely_ui/lumaely_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const colors = LmColors.dawn;

  Future<void> pump(WidgetTester tester, Map<Moment, MoodScore> scores) =>
      tester.pumpWidget(
        MaterialApp(
          theme: LmThemeData.dawn,
          home: Scaffold(
            body: Center(
              child: LmDayCurve(moments: Moment.values, scores: scores),
            ),
          ),
        ),
      );

  RenderObject curve(WidgetTester tester) => tester.renderObject(
    find.descendant(
      of: find.byType(LmDayCurve),
      matching: find.byType(CustomPaint),
    ),
  );

  int circles(WidgetTester tester) {
    var count = 0;
    expect(
      curve(tester),
      paints..everything((method, _) {
        if (method == #drawCircle) count++;
        return true;
      }),
    );
    return count;
  }

  int lines(WidgetTester tester) {
    var count = 0;
    expect(
      curve(tester),
      paints..everything((method, arguments) {
        if (method == #drawLine &&
            (arguments[2] as Paint).color.toARGB32() ==
                colors.textPrimary.toARGB32()) {
          count++;
        }
        return true;
      }),
    );
    return count;
  }

  testWidgets('a dot for each filled moment, a line between neighbours', (
    tester,
  ) async {
    await pump(tester, const {
      Moment.morning: MoodScore.okay,
      Moment.noon: MoodScore.good,
      Moment.night: MoodScore.low,
    });

    expect(circles(tester), 3);
    expect(lines(tester), 1);
  });

  testWidgets('every moment filled: one line all along', (tester) async {
    await pump(tester, {
      for (final moment in Moment.values) moment: MoodScore.good,
    });

    expect(circles(tester), 5);
    expect(lines(tester), 4);
  });

  testWidgets('a ring only for the moods too close to the tile', (
    tester,
  ) async {
    await pump(tester, const {
      Moment.morning: MoodScore.good,
      Moment.noon: MoodScore.great,
    });

    // good: a dot; great: a dot and its ring
    expect(circles(tester), 3);
  });

  testWidgets('a long name stays on one line, in its column', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, const {});

    final name = find.text('Afternoon');
    expect(tester.getRect(name).height, lessThan(20));
    expect(
      tester.getRect(name).width,
      lessThanOrEqualTo(
        tester
                .getSize(
                  find
                      .ancestor(of: name, matching: find.byType(Expanded))
                      .first,
                )
                .width +
            0.01,
      ),
    );
  });

  testWidgets('screen readers hear the filled moments', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, const {
      Moment.morning: MoodScore.okay,
      Moment.night: MoodScore.great,
    });

    expect(
      find.bySemanticsLabel('Mood by moment. Morning, Okay. Night, Great'),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
