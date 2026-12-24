import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:diaoti_flutter/models/constants.dart';
import 'package:diaoti_flutter/utils/diaoti_utils.dart';
import 'package:diaoti_flutter/utils/responsive_layout.dart';
import 'package:diaoti_flutter/models/shen_json_model.dart';
import 'package:diaoti_flutter/services/yongshen_service.dart';
import 'package:diaoti_flutter/models/nianming_group_model.dart';
import 'package:diaoti_flutter/jiazi_table_page.dart';
import 'package:diaoti_flutter/widgets/cell_dialog_widget.dart';
import 'package:diaoti_flutter/reverse_calculation_page.dart';
import 'package:diaoti_flutter/tianxing_page.dart';
import 'package:diaoti_flutter/pages/wuzhudu_page.dart';
import 'package:diaoti_flutter/sanqi_page.dart';
import 'package:diaoti_flutter/diaoti_by_time_page.dart';
import 'package:diaoti_flutter/moira_page.dart';
import 'package:diaoti_flutter/zibai_page.dart';
import 'package:diaoti_flutter/zeji_page.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:diaoti_flutter/services/nianming_group_manager.dart';
import 'package:diaoti_flutter/constants/diaoti_constants.dart';
import 'package:diaoti_flutter/pages/nianming_group_manager_page.dart';
import 'package:diaoti_flutter/theme/diaoti_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ScreenUtil.ensureScreenSize();
  runApp(const MyApp());
}

class MyCustomScrollBehavior extends ScrollBehavior {
  @override
  Widget buildScrollbar(context, child, details) => child;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();
}

class MyApp extends StatefulWidget {
  final VoidCallback? onExit;
  final ThemeData? theme;

  const MyApp({super.key, this.onExit, this.theme});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final hosted = Navigator.maybeOf(context) != null;
    final hostTheme = widget.theme ?? (hosted ? Theme.of(context) : null);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final navigator = _navigatorKey.currentState;
        if (navigator != null && navigator.canPop()) {
          navigator.pop();
          return;
        }
        if (widget.onExit != null) {
          widget.onExit!();
          return;
        }
        SystemNavigator.pop();
      },
      child: ScreenUtilInit(
        designSize: Size(DesignSize.width, DesignSize.height),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return MaterialApp(
            navigatorKey: _navigatorKey,
            // The launcher owns Android's system back callback while hosted.
            onNavigationNotification: widget.onExit == null
                ? null
                : (_) => true,
            title: PageTitles.diaoti,
            theme: hostTheme ?? DiaotiTheme.lightTheme,
            themeAnimationDuration: hostTheme != null
                ? Duration.zero
                : kThemeAnimationDuration,
            debugShowCheckedModeBanner: false,
            scrollBehavior: MyCustomScrollBehavior(),
            home: MyHomePage(title: PageTitles.diaoti, onExit: widget.onExit),
          );
        },
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title, this.onExit});

  final String title;
  final VoidCallback? onExit;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  static const int _moreTabIndex = 4;
  final NianMingGroupManager _manager = NianMingGroupManager();
  String _selectedDun = DunOptions.yangDun;
  String _selectedGan = gan.first;
  List<String> _filteredZhi = zhi.sublist(0, 6);
  String _selectedZhi = zhi.first;
  int _selectedZaNum = Defaults.zaNum;
  int _currentIndex = NianmingIndex.diaoti;
  int _bottomNavIndex = 0;
  final List<Map<String, String>> _nianMingList = [
    {'gan': gan.first, 'zhi': zhi.first},
  ];
  final Set<int> _loadedIndexes = {NianmingIndex.diaoti};
  final Map<String, List<Map<String, dynamic>>> _highlightedGanZhi = {};
  List<NianMingGroup> _nianMingGroups = [];
  final _chartAnchor = GlobalKey();
  String? _chartLabel;
  List<List<String>> _gridData = List.generate(9, (index) => []);
  ShenJsonModel? _yongShenModel;
  @override
  void initState() {
    super.initState();
    _updateZhiOptions(_selectedGan);
    _updateNianMingZhiOptions(0, _nianMingList[0]['gan']!);
    _loadYongShenData();
    _loadNianMingGroups();
    _manager.addListener(_onNianMingGroupsChanged);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (navigator.canPop()) {
          navigator.pop();
          return;
        }
        if (widget.onExit != null) {
          widget.onExit!();
          return;
        }
        SystemNavigator.pop();
      },
      child: Scaffold(
        body: Stack(
          children: [
            _buildIndexedPage(0, _buildMainPage()),
            _buildIndexedPage(1, const DiaotiByTimePage()),
            _buildIndexedPage(2, const ReverseCalculationPage()),
            _buildIndexedPage(3, const TianXingPage()),
            _buildIndexedPage(4, const WuZhuDuPage()),
            _buildIndexedPage(5, const SanQiPage()),
            _buildIndexedPage(6, const MoiraPage()),
            _buildIndexedPage(7, const ZiBaiPage()),
            _buildIndexedPage(8, const ZeJiPage()),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _bottomNavIndex,
          onDestinationSelected: _onBottomNavTap,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_outlined),
              selectedIcon: Icon(Icons.grid_view_rounded),
              label: NavLabels.diaoti,
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule),
              label: '神煞',
            ),
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore),
              label: '择吉',
            ),
            NavigationDestination(
              icon: Icon(Icons.analytics_outlined),
              selectedIcon: Icon(Icons.analytics),
              label: NavLabels.wuzhudu,
            ),
            NavigationDestination(icon: Icon(Icons.more_horiz), label: '更多'),
          ],
        ),
      ),
    );
  }

  void _onBottomNavTap(int index) {
    if (index == _moreTabIndex) {
      _showMoreMenu();
      return;
    }
    setState(() {
      _bottomNavIndex = index;
      _currentIndex = switch (index) {
        0 => 0,
        1 => 1,
        2 => 8,
        3 => 4,
        _ => _currentIndex,
      };
      _loadedIndexes.add(_currentIndex);
    });
  }

  void _openPageFromMore(int pageIndex) {
    Navigator.pop(context);
    setState(() {
      _currentIndex = pageIndex;
      _loadedIndexes.add(pageIndex);
      _bottomNavIndex = switch (pageIndex) {
        0 => 0,
        1 => 1,
        8 => 2,
        4 => 3,
        _ => _moreTabIndex,
      };
    });
  }

  void _showMoreMenu() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              leading: const Icon(Icons.manage_search_outlined),
              title: const Text('逆推'),
              onTap: () => _openPageFromMore(2),
            ),
            ListTile(
              leading: const Icon(Icons.star_outline_rounded),
              title: const Text('天星'),
              onTap: () => _openPageFromMore(3),
            ),
            ListTile(
              leading: const Icon(Icons.auto_awesome_outlined),
              title: const Text('三奇'),
              onTap: () => _openPageFromMore(5),
            ),
            ListTile(
              leading: const Icon(Icons.public_outlined),
              title: const Text('天星择日'),
              onTap: () => _openPageFromMore(6),
            ),
            ListTile(
              leading: const Icon(Icons.grid_view_outlined),
              title: const Text('紫白九星'),
              onTap: () => _openPageFromMore(7),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      if (!mounted) return;
      setState(() {
        _bottomNavIndex = switch (_currentIndex) {
          0 => 0,
          1 => 1,
          8 => 2,
          4 => 3,
          _ => _moreTabIndex,
        };
      });
    });
  }

  Widget _buildIndexedPage(int index, Widget child) {
    final loaded = _loadedIndexes.contains(index);
    return TickerMode(
      enabled: _currentIndex == index,
      child: Offstage(
        offstage: _currentIndex != index,
        child: loaded ? child : const SizedBox.shrink(),
      ),
    );
  }

  void _loadYongShenData() async {
    try {
      final loadedData = await YongShenService.loadYongShenData();
      setState(() => _yongShenModel = loadedData);
      _updateHighlightedGanZhi();
    } catch (e) {
      // ignore
    }
  }

  void _updateZhiOptions(String selectedGan) {
    int ganIndex = gan.indexOf(selectedGan);
    if (ganIndex != -1) {
      List<String> filteredZhi = DiaotiUtils.getFilteredZhi(selectedGan);
      setState(() {
        _filteredZhi = filteredZhi;
        _selectedZhi = _filteredZhi.first;
      });
    }
  }

  void _updateNianMingZhiOptions(int index, String selectedGan) {
    int ganIndex = gan.indexOf(selectedGan);
    if (ganIndex != -1) {
      List<String> filteredZhi = DiaotiUtils.getFilteredZhi(selectedGan);
      setState(() {
        if (index < _nianMingList.length) {
          _nianMingList[index]['filteredZhi'] = filteredZhi.join(',');
          _nianMingList[index]['zhi'] = filteredZhi.first;
        }
      });
    }
  }

  void _addNianMing() {
    setState(() {
      String defaultGan = gan.first;
      List<String> defaultFilteredZhi = DiaotiUtils.getFilteredZhi(defaultGan);
      _nianMingList.add({
        'gan': defaultGan,
        'zhi': defaultFilteredZhi.first,
        'filteredZhi': defaultFilteredZhi.join(','),
      });
    });
  }

  void _removeNianMing(int index) {
    if (_nianMingList.length > 1) {
      setState(() {
        _nianMingList.removeAt(index);
        _updateHighlightedGanZhi();
      });
    }
  }

  void _updateNianMingGan(int index, String g) {
    setState(() {
      _nianMingList[index]['gan'] = g;
      _updateNianMingZhiOptions(index, g);
      _updateHighlightedGanZhi();
    });
  }

  void _updateNianMingZhi(int index, String z) {
    setState(() {
      _nianMingList[index]['zhi'] = z;
      _updateHighlightedGanZhi();
    });
  }

  void _updateHighlightedGanZhi() {
    setState(() => _highlightedGanZhi.clear());
    if (_yongShenModel == null) return;

    for (int i = 0; i < _nianMingList.length; i++) {
      var nianMing = _nianMingList[i];
      String nianMingGanzhi = '${nianMing['gan']}${nianMing['zhi']}';
      String yongShenKey = '$nianMingGanzhi用神';

      if (_yongShenModel?.yongShenMap.containsKey(yongShenKey) ?? false) {
        final yongShen = _yongShenModel!.yongShenMap[yongShenKey]!;
        yongShen.ganZhiCollections.forEach((ganzhi, collection) {
          if (!_highlightedGanZhi.containsKey(ganzhi)) {
            _highlightedGanZhi[ganzhi] = [];
          }
          for (String xingShen in collection.xingShen) {
            _highlightedGanZhi[ganzhi]!.add({
              'xingShen': xingShen,
              'nianMing': nianMingGanzhi,
            });
          }
        });
      }
    }
  }

  void _generateGrid() {
    setState(() {
      _gridData = List.generate(9, (index) => []);
      _chartLabel = null;
    });

    String selectedGanzhi = _selectedGan + _selectedZhi;
    bool isYangDun = _selectedDun == DunOptions.yangDun;

    List<String> diaotiList = DiaotiUtils.diaoti(
      selectedGanzhi,
      isYangDun,
      _selectedZaNum,
    );
    List<String> nayinList = DiaotiUtils.addNayin(diaotiList);
    List<int> orderList = DiaotiUtils.getOrderList(isYangDun);

    if (nayinList.isNotEmpty) {
      List<List<String>> grid = List.generate(9, (_) => []);
      for (int i = 0; i < nayinList.length; i++) {
        int index = orderList[i % 9] - 1;
        grid[index].add(nayinList[i]);
      }
      setState(() {
        _gridData = grid;
        _chartLabel = '$selectedGanzhi · $_selectedDun · 杂数 $_selectedZaNum';
        _updateHighlightedGanZhi();
      });
      if (MediaQuery.sizeOf(context).width < 940) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _chartAnchor.currentContext;
          if (target != null) {
            Scrollable.ensureVisible(
              target,
              duration: const Duration(milliseconds: 220),
            );
          }
        });
      }
    }
  }

  Widget _buildMainPage() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWideScreen = ResponsiveLayout.isWideScreen(context);

        return Scaffold(
          appBar: AppBar(
            title: const Text(PageTitles.diaoti),
            leading: Builder(
              builder: (BuildContext btnContext) {
                return IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: '返回应用选择',
                  onPressed: () {
                    if (Navigator.of(btnContext).canPop()) {
                      Navigator.of(btnContext).pop();
                    } else {
                      Navigator.of(btnContext, rootNavigator: true).pop();
                    }
                  },
                );
              },
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.group_outlined),
                tooltip: '常用年命组',
                onPressed: _showNianMingGroupManager,
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(isWideScreen ? 20 : 12),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1160),
                  child: LayoutBuilder(
                    builder: (context, layout) {
                      final split = layout.maxWidth >= 900;
                      const gap = 16.0;
                      final settingsWidth = split ? 375.0 : layout.maxWidth;
                      return Flex(
                        direction: split ? Axis.horizontal : Axis.vertical,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: settingsWidth,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Card(
                                  key: const ValueKey('diaoti-parameters-card'),
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Text(
                                          '排盘参数',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: 12),
                                        _buildSelectors(isWideScreen && !split),
                                        const SizedBox(height: 12),
                                        const Divider(height: 1),
                                        const SizedBox(height: 12),
                                        _buildNianMingSection(
                                          isWideScreen && !split,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _buildCurrentSelection(),
                                const SizedBox(height: 12),
                                _buildGenerateButton(),
                              ],
                            ),
                          ),
                          SizedBox(
                            width: split ? gap : 0,
                            height: split ? 0 : gap,
                          ),
                          SizedBox(
                            width: split
                                ? layout.maxWidth - settingsWidth - gap
                                : layout.maxWidth,
                            child: _buildChartPanel(),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSelectors(bool isWideScreen) {
    if (isWideScreen) {
      return Row(
        children: [
          Expanded(
            child: _buildDropdownSelector(
              labelText: InputLabels.dun,
              items: DunOptions.all,
              currentValue: _selectedDun,
              onChanged: (value) =>
                  setState(() => _selectedDun = value ?? DunOptions.yangDun),
            ),
          ),
          SizedBox(width: Spacing.small.w),
          Expanded(
            child: _buildDropdownSelector(
              labelText: InputLabels.shiGan,
              items: gan,
              currentValue: _selectedGan,
              onChanged: (value) {
                setState(() {
                  _selectedGan = value ?? gan.first;
                  _updateZhiOptions(_selectedGan);
                });
              },
            ),
          ),
          SizedBox(width: Spacing.small.w),
          Expanded(
            child: _buildDropdownSelector(
              labelText: InputLabels.shiErZhi,
              items: _filteredZhi,
              currentValue: _selectedZhi,
              onChanged: (value) =>
                  setState(() => _selectedZhi = value ?? _filteredZhi.first),
            ),
          ),
          SizedBox(width: Spacing.small.w),
          Expanded(child: _buildNumberSelector()),
        ],
      );
    }
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildDropdownSelector(
                labelText: InputLabels.dun,
                items: DunOptions.all,
                currentValue: _selectedDun,
                onChanged: (value) =>
                    setState(() => _selectedDun = value ?? DunOptions.yangDun),
              ),
            ),
            SizedBox(width: Spacing.small.w),
            Expanded(
              child: _buildDropdownSelector(
                labelText: InputLabels.shiGan,
                items: gan,
                currentValue: _selectedGan,
                onChanged: (value) {
                  setState(() {
                    _selectedGan = value ?? gan.first;
                    _updateZhiOptions(_selectedGan);
                  });
                },
              ),
            ),
          ],
        ),
        SizedBox(height: Spacing.small.h),
        Row(
          children: [
            Expanded(
              child: _buildDropdownSelector(
                labelText: InputLabels.shiErZhi,
                items: _filteredZhi,
                currentValue: _selectedZhi,
                onChanged: (value) =>
                    setState(() => _selectedZhi = value ?? _filteredZhi.first),
              ),
            ),
            SizedBox(width: Spacing.small.w),
            Expanded(child: _buildNumberSelector()),
          ],
        ),
      ],
    );
  }

  Widget _buildDropdownSelector<T>({
    required String labelText,
    required List<T> items,
    required T currentValue,
    required ValueChanged<T?> onChanged,
  }) {
    return DropdownButtonFormField<T>(
      decoration: InputDecoration(labelText: labelText),
      items: items
          .map(
            (item) =>
                DropdownMenuItem(value: item, child: Text(item.toString())),
          )
          .toList(),
      onChanged: onChanged,
      isExpanded: true,
      initialValue: currentValue,
    );
  }

  Widget _buildNumberSelector() {
    return DropdownButtonFormField<int>(
      decoration: const InputDecoration(labelText: InputLabels.zaNum),
      items: [1, 2, 3]
          .map(
            (number) => DropdownMenuItem(value: number, child: Text('$number')),
          )
          .toList(),
      onChanged: (value) => setState(() => _selectedZaNum = value ?? 1),
      isExpanded: true,
      initialValue: _selectedZaNum,
    );
  }

  Widget _buildNianMingSection(bool isWideScreen) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.person_outline,
              size: 20,
              color: Theme.of(context).colorScheme.secondary,
            ),
            const SizedBox(width: 8),
            Text(
              TooltipText.nianmingSelect,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _addNianMing,
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
              label: const Text(ButtonLabels.addNianming),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Column(
          children: [
            for (int i = 0; i < _nianMingList.length; i++) ...[
              if (isWideScreen)
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdownSelector(
                        labelText: '${InputLabels.nianmingGan}${i + 1}',
                        items: gan,
                        currentValue: _nianMingList[i]['gan']!,
                        onChanged: (value) {
                          if (value != null) _updateNianMingGan(i, value);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdownSelector(
                        labelText: '${InputLabels.nianmingZhi}${i + 1}',
                        items:
                            _nianMingList[i]['filteredZhi']?.split(',') ??
                            zhi.sublist(0, 6),
                        currentValue: _nianMingList[i]['zhi']!,
                        onChanged: (value) {
                          if (value != null) _updateNianMingZhi(i, value);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showYongShenDialogForNianMing(i),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text(ButtonLabels.yongshen),
                    ),
                    if (_nianMingList.length > 1) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () => _removeNianMing(i),
                        tooltip: ButtonLabels.removeNianming,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ],
                )
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: _buildDropdownSelector(
                        labelText: '${InputLabels.nianmingGan}${i + 1}',
                        items: gan,
                        currentValue: _nianMingList[i]['gan']!,
                        onChanged: (value) {
                          if (value != null) _updateNianMingGan(i, value);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdownSelector(
                        labelText: '${InputLabels.nianmingZhi}${i + 1}',
                        items:
                            _nianMingList[i]['filteredZhi']?.split(',') ??
                            zhi.sublist(0, 6),
                        currentValue: _nianMingList[i]['zhi']!,
                        onChanged: (value) {
                          if (value != null) _updateNianMingZhi(i, value);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _showYongShenDialogForNianMing(i),
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text(ButtonLabels.yongshen),
                    ),
                    if (_nianMingList.length > 1) ...[
                      const SizedBox(width: 4),
                      IconButton(
                        onPressed: () => _removeNianMing(i),
                        tooltip: ButtonLabels.removeNianming,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
              ],
              if (i < _nianMingList.length - 1)
                const Divider(height: 24, thickness: 1),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildCurrentSelection() {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: SuiyiMetrics.controlRadius,
      ),
      child: Row(
        children: [
          Icon(
            Icons.my_location_outlined,
            color: Theme.of(context).colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 10),
          Text(
            TooltipText.currentSelection,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
          ),
          const Spacer(),
          Text(
            '$_selectedGan$_selectedZhi',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return FilledButton.icon(
      onPressed: _generateGrid,
      icon: const Icon(Icons.grid_view_rounded),
      label: const Text(ButtonLabels.generate),
    );
  }

  Widget _buildChartPanel() {
    final theme = Theme.of(context);
    return Card(
      key: _chartAnchor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('吊替九宫', style: theme.textTheme.titleMedium),
                ),
                _buildJiaziTableButton(),
              ],
            ),
            if (_chartLabel case final label?) ...[
              const SizedBox(height: 4),
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text('点选宫位查看明细', style: theme.textTheme.bodySmall),
              const SizedBox(height: 12),
              _buildNineGrid(),
            ] else
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 38,
                  horizontal: 12,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.grid_view_outlined,
                      size: 32,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '选好参数后生成排盘，即可查看九宫。',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNineGrid() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final maxEntries = _gridData.fold(
      0,
      (count, items) => count > items.length ? count : items.length,
    );
    final lineHeight = MediaQuery.textScalerOf(context).scale(14) * 1.4;
    final cellHeight = (maxEntries * (lineHeight + 4) + 22)
        .clamp(86.0, double.infinity)
        .toDouble();
    final outline = BorderSide(color: colors.outlineVariant);
    return ClipRRect(
      borderRadius: SuiyiMetrics.controlRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(border: Border.fromBorderSide(outline)),
        child: GridView.builder(
          shrinkWrap: true,
          primary: false,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisExtent: cellHeight,
          ),
          itemCount: _gridData.length,
          itemBuilder: (context, index) {
            final items = _gridData[index];
            return Material(
              color: index == 4
                  ? colors.surfaceContainerLow
                  : colors.surfaceContainerLowest,
              child: InkWell(
                onTap: items.isEmpty
                    ? null
                    : () => _showCellDialog(context, index),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.fromBorderSide(outline),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              item,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.4,
                                fontWeight:
                                    _highlightedGanZhi.containsKey(
                                      item.split(' ').first,
                                    )
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color:
                                    _highlightedGanZhi.containsKey(
                                      item.split(' ').first,
                                    )
                                    ? colors.primary
                                    : colors.onSurface,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildJiaziTableButton() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const JiaziTablePage()),
        ),
        icon: const Icon(Icons.table_chart_outlined),
        label: const Text(ButtonLabels.viewTable),
      ),
    );
  }

  void _showCellDialog(BuildContext context, int cellIndex) {
    List<String> ganzhiList = _gridData[cellIndex];
    List<Map<String, dynamic>> ganzhiWithXingShen = [];
    String? firstMatchedGanzhi;

    for (String ganzhiWithNayin in ganzhiList) {
      String pureGanzhi = ganzhiWithNayin.split(' ').first;
      List<Map<String, dynamic>>? xingShenInfo = _highlightedGanZhi[pureGanzhi];
      if (xingShenInfo != null) {
        firstMatchedGanzhi ??= pureGanzhi;
        ganzhiWithXingShen.add({
          'ganzhi': ganzhiWithNayin,
          'pureGanzhi': pureGanzhi,
          'xingShenInfo': xingShenInfo,
        });
      }
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return CellDialogWidget(
          cellIndex: cellIndex,
          ganzhiList: ganzhiList,
          ganzhiWithXingShen: ganzhiWithXingShen,
          firstMatchedGanzhi: firstMatchedGanzhi,
          rearrangeGrid: _rearrangeGrid,
        );
      },
    );
  }

  void _rearrangeGrid(
    int cellIndex,
    int ganzhiIndex,
    bool isYangDun,
    int zaNum,
  ) {
    if (_gridData[cellIndex].isEmpty ||
        ganzhiIndex >= _gridData[cellIndex].length) {
      return;
    }
    String selectedGanzhi = _gridData[cellIndex][ganzhiIndex];
    String pureGanzhi = selectedGanzhi.split(' ').first;
    List<String> diaotiList = DiaotiUtils.diaoti(pureGanzhi, isYangDun, zaNum);
    List<String> nayinList = DiaotiUtils.addNayin(diaotiList);
    List<int> orderList = DiaotiUtils.getOrderList(isYangDun);
    if (nayinList.isNotEmpty) {
      List<List<String>> grid = List.generate(9, (_) => []);
      for (int i = 0; i < nayinList.length; i++) {
        int index = orderList[i % 9] - 1;
        grid[index].add(nayinList[i]);
      }
      setState(() {
        _gridData = grid;
        _updateHighlightedGanZhi();
      });
    }
  }

  void _showYongShenDialogForNianMing(int nianMingIndex) {
    String yongShenKey =
        '${_nianMingList[nianMingIndex]['gan']}${_nianMingList[nianMingIndex]['zhi']}用神';
    Map<String, dynamic>? baseConfig;
    if (_yongShenModel != null &&
        _yongShenModel!.yongShenMap.containsKey(yongShenKey)) {
      baseConfig = _yongShenModel!.yongShenMap[yongShenKey]!.baseConfig;
    }
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(yongShenKey),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.8,
            height: MediaQuery.of(context).size.height * 0.6,
            child: baseConfig != null && baseConfig.isNotEmpty
                ? SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: baseConfig.entries
                          .map(
                            (entry) => Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 4.0,
                              ),
                              child: Text('${entry.key}: ${entry.value}'),
                            ),
                          )
                          .toList(),
                    ),
                  )
                : const Center(child: Text(PlaceholderText.noTianxingInfo)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(ButtonLabels.close),
            ),
          ],
        );
      },
    );
  }

  void _showNianMingGroupManager() {
    NianMingGroupManagerPage.showAsDialog(
      context,
      manager: _manager,
      onGroupSelected: (group) {
        _applyNianMingGroup(_nianMingGroups.indexOf(group));
      },
    );
  }

  void _applyNianMingGroup(int index) {
    if (index >= 0 && index < _nianMingGroups.length) {
      setState(() {
        final targetGroup = _nianMingGroups[index];
        _nianMingList.clear();
        for (var nianming in targetGroup.nianMings) {
          _nianMingList.add({
            'gan': nianming['gan']!,
            'zhi': nianming['zhi']!,
            'filteredZhi': DiaotiUtils.getFilteredZhi(
              nianming['gan']!,
            ).join(','),
          });
        }
        if (_nianMingList.isEmpty) {
          _nianMingList.add({
            'gan': gan.first,
            'zhi': zhi.first,
            'filteredZhi': zhi.sublist(0, 6).join(','),
          });
        }
        _updateHighlightedGanZhi();
      });
    }
  }

  void _loadNianMingGroups() async {
    await _manager.loadGroups();
    setState(() => _nianMingGroups = _manager.groups);
  }

  void _onNianMingGroupsChanged() {
    setState(() => _nianMingGroups = _manager.groups);
  }

  @override
  void dispose() {
    _manager.removeListener(_onNianMingGroupsChanged);
    super.dispose();
  }
}
