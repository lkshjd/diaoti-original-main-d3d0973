import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:suiyi_ui/suiyi_ui.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final bright = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (bright + .05) / (dark + .05);
}

void main() {
  test('ink theme uses the shared typography, controls and paper surfaces', () {
    for (final (t, expected) in [
      (SuiyiTheme.light, SuiyiPalette.light),
      (SuiyiTheme.night, SuiyiPalette.night),
    ]) {
      expect(t.textTheme.bodyMedium!.fontFamily, SuiyiTheme.fontFamily);
      expect(t.appBarTheme.shape, MountainEdge.fromPalette(expected));
      expect(t.dialogTheme.shape, FolioBorder.fromPalette(expected));
      expect(t.cardTheme.shape, FolioBorder.fromPalette(expected));
      expect(t.colorScheme.surface, expected.paper);
      expect(SuiyiPalette.from(t), expected);
      expect(t.navigationBarTheme.height, SuiyiMetrics.navigationHeight);
      expect(
        t.filledButtonTheme.style!.minimumSize!.resolve({}),
        SuiyiMetrics.tapTarget,
      );
      expect(
        t.iconButtonTheme.style!.minimumSize!.resolve({}),
        SuiyiMetrics.tapTarget,
      );
    }
    expect(SuiyiTheme.light.appBarTheme.shape, isNot(SuiyiTheme.night.appBarTheme.shape));
    expect(SuiyiTheme.light.cardTheme.shape, isNot(SuiyiTheme.night.cardTheme.shape));
  });

  test('chart semantics remain distinct and readable on day and night surfaces', () {
    for (final p in [SuiyiPalette.light, SuiyiPalette.night]) {
      final elements = {p.fire, p.earth, p.metal, p.water, p.wood};
      expect(elements, hasLength(5));
      for (final surface in [p.paper, p.panel]) {
        for (final color in [
          ...elements,
          p.favorable,
          p.adverse,
          p.neutral,
          p.yin,
          p.yang,
          p.ink,
          p.mutedInk,
          p.accent,
          p.secondary,
        ]) {
          expect(
            _contrast(surface, color),
            greaterThanOrEqualTo(4.5),
            reason: '$color on $surface should keep >= 4.5 contrast',
          );
        }
      }
      expect(_contrast(p.yinWash, p.yin), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.yangWash, p.yang), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.jadeWash, p.jade), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.cinnabarWash, p.accent), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.wash, p.ink), greaterThanOrEqualTo(7.0));
    }
  });

  test('palette extension supports copyWith, lerp, painter repaint and shape lerp', () {
    final tweaked = SuiyiPalette.light.copyWith(seal: const Color(0xFF123456));
    expect(tweaked.seal, const Color(0xFF123456));
    expect(tweaked.paper, SuiyiPalette.light.paper);

    final mid = SuiyiPalette.light.lerp(SuiyiPalette.night, .5);
    expect(mid.paper, Color.lerp(SuiyiPalette.light.paper, SuiyiPalette.night.paper, .5));
    expect(SuiyiPalette.light.lerp(null, .5), SuiyiPalette.light);

    final dayLandscape = InkLandscape.fromPalette(SuiyiPalette.light);
    final nightLandscape = InkLandscape.fromPalette(SuiyiPalette.night);
    expect(dayLandscape.shouldRepaint(nightLandscape), isTrue);
    expect(dayLandscape.shouldRepaint(InkLandscape.fromPalette(SuiyiPalette.light)), isFalse);

    const daySeal = SuiyiSeal(Icons.grid_on_rounded);
    final nightSeal = SuiyiSeal(Icons.grid_on_rounded, color: SuiyiPalette.night.seal);
    expect(daySeal.shouldRepaint(nightSeal), isTrue);
    expect(daySeal.shouldRepaint(const SuiyiSeal(Icons.grid_on_rounded)), isFalse);

    final edgeMid = ShapeBorder.lerp(
      MountainEdge.fromPalette(SuiyiPalette.light),
      MountainEdge.fromPalette(SuiyiPalette.night),
      .5,
    );
    expect(edgeMid, isA<MountainEdge>());

    final folioMid = ShapeBorder.lerp(
      FolioBorder.fromPalette(SuiyiPalette.light),
      FolioBorder.fromPalette(SuiyiPalette.night),
      .5,
    );
    expect(folioMid, isA<FolioBorder>());
  });

  testWidgets('picker and panel inherit caller theme overrides and update on switch', (
    tester,
  ) async {
    var active = SuiyiTheme.build(fontFamily: 'TestFont');
    late StateSetter setHostState;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          setHostState = setState;
          return MaterialApp(
            theme: active,
            home: Builder(
              builder: (context) => Scaffold(
                body: SuiyiPanel(
                  child: SuiyiWheel(
                    child: Text(
                      '年',
                      style: TextStyle(color: SuiyiPalette.of(context).fire),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    var context = tester.element(find.text('年'));
    expect(
      CupertinoTheme.of(context).textTheme.pickerTextStyle.fontFamily,
      'TestFont',
    );
    expect(CupertinoTheme.of(context).primaryColor, active.colorScheme.primary);
    expect(Theme.of(context).cardTheme.shape, FolioBorder.fromPalette(SuiyiPalette.light));

    setHostState(() {
      active = SuiyiTheme.build(
        brightness: Brightness.dark,
        fontFamily: 'TestFont',
      );
    });
    await tester.pumpAndSettle();

    context = tester.element(find.text('年'));
    expect(CupertinoTheme.of(context).brightness, Brightness.dark);
    expect(CupertinoTheme.of(context).primaryColor, SuiyiPalette.night.accent);
    expect(SuiyiPalette.of(context), SuiyiPalette.night);
    expect(Theme.of(context).cardTheme.shape, FolioBorder.fromPalette(SuiyiPalette.night));
  });
}
