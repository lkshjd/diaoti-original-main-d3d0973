import 'package:suiyi_ui/suiyi_ui.dart';
import 'dart:async';

import 'package:diaoti_flutter/services/python_ephemeris.dart';
import 'package:diaoti_flutter/theme/diaoti_theme.dart';
import 'package:diaoti_flutter/moira/main.dart';
import 'package:diaoti_flutter/widgets/cell_dialog_widget.dart';
import 'package:diaoti_flutter/main.dart' as diaoti;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('embedded app pops inner detail before exiting to launcher', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var exitCount = 0;
    await tester.pumpWidget(
      MaterialApp(home: diaoti.MyApp(onExit: () => exitCount++)),
    );
    await tester.pump();

    final navigators = find.byType(Navigator);
    final innerNavigator = tester.state<NavigatorState>(navigators.last);
    innerNavigator.push(
      MaterialPageRoute<void>(builder: (_) => const Text('择吉条目详情')),
    );
    await tester.pumpAndSettle();
    expect(find.text('择吉条目详情'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('择吉条目详情'), findsNothing);
    expect(exitCount, 0);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(exitCount, 1);
  });

  test('Diaoti theme keeps the shared visual language', () {
    final theme = DiaotiTheme.lightTheme;

    expect(theme.colorScheme.primary, SuiyiTheme.accent);
    expect(theme.colorScheme.secondary, SuiyiTheme.secondary);
    expect(theme.textTheme.bodyMedium?.fontFamily, DiaotiTheme.fontFamily);
    expect(
      theme.textTheme.titleMedium?.fontWeight,
      SuiyiTheme.light.textTheme.titleMedium?.fontWeight,
    );
    expect(
      theme.textTheme.bodyMedium?.height,
      SuiyiTheme.light.textTheme.bodyMedium?.height,
    );
    expect(
      theme.appBarTheme.titleTextStyle?.fontFamily,
      DiaotiTheme.fontFamily,
    );
  });

  testWidgets('shared Diaoti navigation and controls keep stable sizes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: DiaotiTheme.lightTheme,
        home: Scaffold(
          body: const TextField(decoration: InputDecoration(labelText: '十干')),
          bottomNavigationBar: NavigationBar(
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                label: '吊替',
              ),
              NavigationDestination(
                icon: Icon(Icons.schedule_outlined),
                label: '神煞',
              ),
            ],
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(NavigationBar)).height,
      SuiyiMetrics.navigationHeight,
    );
    expect(
      tester.getSize(find.byType(TextField)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('Ganzhi operation dialog fits a wide desktop viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: DiaotiTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => FilledButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => CellDialogWidget(
                  cellIndex: 0,
                  ganzhiList: const ['庚午'],
                  ganzhiWithXingShen: const [
                    {
                      'pureGanzhi': '庚午',
                      'ganzhi': '庚午 路旁土',
                      'xingShenInfo': [
                        {'nianMing': '甲子', 'xingShen': '天德'},
                      ],
                    },
                  ],
                  firstMatchedGanzhi: '庚午',
                  rearrangeGrid: (_, _, _, _) {},
                ),
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('干支操作'), findsOneWidget);
    expect(find.text('干支: 庚午 路旁土'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(CellDialogWidget.contentKey)),
      const Size(720, 620),
    );
  });

  testWidgets('Moira controls remain orderly on a compact viewport', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: DiaotiTheme.lightTheme, home: const ChartPage()),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('天星择日'), findsOneWidget);
    expect(find.text('地区'), findsOneWidget);
    expect(find.text('城市'), findsOneWidget);
    expect(find.text('时区'), findsOneWidget);
    expect(find.text('山度'), findsOneWidget);
    expect(find.text('昼夜'), findsOneWidget);
    expect(find.text('磁偏'), findsOneWidget);
    expect(find.text('尚未排盘'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('moira-compute-button'))).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('Moira chart preview is square and fits its viewport', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(816, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: DiaotiTheme.lightTheme,
        home: const ChartPage(initialChartReady: true),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    final chartSize = tester.getSize(
      find.byKey(const Key('moira-chart-viewport')),
    );
    expect(chartSize.width, chartSize.height);
    expect(chartSize.width, lessThanOrEqualTo(760));
    expect(chartSize.width, lessThanOrEqualTo(816));
    final chartRect = tester.getRect(
      find.byKey(const Key('moira-chart-viewport')),
    );
    final infoRect = tester.getRect(find.byKey(const Key('moira-chart-info')));
    expect(
      chartRect.overlaps(infoRect),
      isFalse,
      reason: 'chart: $chartRect, info: $infoRect',
    );

    await tester.tap(find.byTooltip('星宿度数'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('黄道静盘'), findsOneWidget);
    expect(find.text('地平动盘'), findsOneWidget);
    expect(find.text('关闭'), findsOneWidget);
  });

  testWidgets('Moira chart expands beside controls on a wide viewport', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1154, 1024);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: DiaotiTheme.lightTheme,
        home: const ChartPage(initialChartReady: true),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('moira-wide-layout')), findsOneWidget);
    expect(find.byKey(const Key('moira-sidebar')), findsOneWidget);

    final chartFinder = find.byKey(const Key('moira-chart-viewport'));
    final chartSize = tester.getSize(chartFinder);
    expect(chartSize.width, chartSize.height);
    expect(chartSize.width, greaterThan(700));

    final chartRect = tester.getRect(chartFinder);
    final infoRect = tester.getRect(find.byKey(const Key('moira-chart-info')));
    expect(
      chartRect.overlaps(infoRect),
      isFalse,
      reason: 'chart: $chartRect, info: $infoRect',
    );
  });

  testWidgets('Moira shows progress and then displays computed chart', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final completer = Completer<List<MoiraPlanetResult>>();

    await tester.pumpWidget(
      MaterialApp(
        theme: DiaotiTheme.lightTheme,
        home: ChartPage(ephemerisComputer: (_) => completer.future),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('moira-compute-button')));
    await tester.pump();

    expect(find.text('正在计算星历'), findsOneWidget);
    expect(find.text('计算中'), findsOneWidget);

    completer.complete([
      const MoiraPlanetResult(
        longitudes: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
        latitudes: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        speeds: [1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
        azimuths: [11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21],
        ascendant: 22.5,
        mc: 33.5,
        houses: [1, 31, 61, 91, 121, 151, 181, 211, 241, 271, 301, 331],
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('moira-chart-viewport')), findsOneWidget);
    expect(find.text('排盘'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
