import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lunar/lunar.dart';
import 'package:suiyi_ui/suiyi_ui.dart';

import 'constants/diaoti_constants.dart';
import 'helpers/shensha_helper.dart';
import 'models/constants.dart';
import 'models/shen_json_model.dart';
import 'services/yongshen_service.dart';
import 'utils/diaoti_utils.dart';
import 'utils/xingshen_display_utils.dart';
import 'widgets/nine_grid.dart';
import 'widgets/shensha_dialog.dart';
import 'widgets/nianming_group_selector.dart';
import 'widgets/wheel_date_time_picker.dart';

class DiaotiByTimePage extends StatefulWidget {
  const DiaotiByTimePage({super.key});

  @override
  State<DiaotiByTimePage> createState() => _DiaotiByTimePageState();
}

class _DiaotiByTimePageState extends State<DiaotiByTimePage> {
  int _selectedYear = DateTime.now().year;
  int _selectedMonth = DateTime.now().month;
  int _selectedDay = DateTime.now().day;
  int _selectedHour = DateTime.now().hour;
  int _selectedHourZhiIndex = 0;

  String _yearGanzhi = '';
  String _monthGanzhi = '';
  String _dayGanzhi = '';
  String _hourGanzhi = '';
  // 当前节气名（用于阴阳遁判断）
  String _jieqi = '';
  // 节气信息显示：格式为 "x月x日（节气名）-y月y日（节气名）"
  String _jieqiDisplay = '';

  bool _isYearYangDun = true;
  bool _isMonthYangDun = true;
  bool _isDayYangDun = true;
  bool _isHourYangDun = true;

  List<Map<String, String>> _gridData = [];

  Map<String, List<Map<String, dynamic>>> _highlightedGanZhi = {};
  ShenJsonModel? _yongShenModel;
  List<Map<String, String>> _nianMingList = [];

  late ShenshaHelper _shenshaHelper;

  @override
  void initState() {
    super.initState();
    _shenshaHelper = ShenshaHelper(
      yearGanzhi: _yearGanzhi,
      monthGanzhi: _monthGanzhi,
      dayGanzhi: _dayGanzhi,
      selectedMonth: _selectedMonth,
      selectedLunarMonth: 1,
    );
    _updateHourZhiIndex();
    _loadYongShenData();
    _calculateGanzhi();
  }

  void _updateHourZhiIndex() {
    int hour = _selectedHour;
    int index;
    if (hour >= 23 || hour < 1) {
      index = 0;
    } else {
      index = (hour + 1) ~/ 2;
      if (index > 11) index = 11;
    }
    setState(() {
      _selectedHourZhiIndex = index;
    });
  }

  void _loadYongShenData() async {
    try {
      final loadedData = await YongShenService.loadYongShenData();
      setState(() {
        _yongShenModel = loadedData;
      });
    } catch (e) {
      // ignore
    }
  }

  void _calculateGanzhi() {
    try {
      final lunar = Lunar.fromDate(
        DateTime(_selectedYear, _selectedMonth, _selectedDay, _selectedHour),
      );

      setState(() {
        _yearGanzhi = lunar.getYearInGanZhi();
        _monthGanzhi = lunar.getMonthInGanZhi();
        _dayGanzhi = lunar.getDayInGanZhi();
        _hourGanzhi = lunar.getTimeInGanZhi();
        // 获取当前节气用于阴阳遁判断
        _jieqi = lunar.getJieQi();
        if (_jieqi.isEmpty) {
          final currentJieQi = lunar.getCurrentJieQi();
          if (currentJieQi != null) {
            _jieqi = currentJieQi.getName();
          }
        }
        // 格式化节气显示：x月x日（节气名）-y月y日（节气名）
        _jieqiDisplay = _formatJieqiDisplay(lunar);
      });

      final lunarMonth = lunar.getMonth();

      _shenshaHelper = ShenshaHelper(
        yearGanzhi: _yearGanzhi,
        monthGanzhi: _monthGanzhi,
        dayGanzhi: _dayGanzhi,
        selectedMonth: _selectedMonth,
        selectedLunarMonth: lunarMonth,
      );

      _calculateDun();
      _generateGrid();
      _updateHighlightedGanZhi();
    } catch (e) {
      debugPrint('计算干支错误: $e');
    }
  }

  void _calculateDun() {
    _isYearYangDun = true;
    _isMonthYangDun = true;

    final jieqiName = _jieqi;
    bool isYinDunPeriod = false;

    if (jieqiName == '夏至') {
      isYinDunPeriod = true;
    } else if (jieqiName == '冬至') {
      isYinDunPeriod = false;
    } else {
      final date = DateTime(_selectedYear, _selectedMonth, _selectedDay);
      final xiazhiDate = _getJieQiDate(_selectedYear, '夏至');
      final dongzhiDate = _getJieQiDate(_selectedYear, '冬至');

      if (xiazhiDate != null && dongzhiDate != null) {
        if (date.isAfter(xiazhiDate) && date.isBefore(dongzhiDate)) {
          isYinDunPeriod = true;
        }
      } else {
        if (_selectedMonth >= 6 && _selectedMonth <= 11) {
          isYinDunPeriod = true;
        }
      }
    }

    setState(() {
      _isDayYangDun = !isYinDunPeriod;
      _isHourYangDun = !isYinDunPeriod;
    });
  }

  /// 格式化节气显示：x月x日（节气名）-y月y日（节气名）
  String _formatJieqiDisplay(Lunar lunar) {
    final prevJieQi = lunar.getPrevJieQi(false);
    final nextJieQi = lunar.getNextJieQi(false);

    if (prevJieQi == null || nextJieQi == null) {
      return '';
    }

    final prevSolar = prevJieQi.getSolar();
    final nextSolar = nextJieQi.getSolar();

    return '${prevSolar.getMonth()}月${prevSolar.getDay()}日（${prevJieQi.getName()}）-${nextSolar.getMonth()}月${nextSolar.getDay()}日（${nextJieQi.getName()}）';
  }

  DateTime? _getJieQiDate(int year, String jieqi) {
    final Map<String, List<int>> jieqiDates = {
      '小寒': [1, 5],
      '大寒': [1, 20],
      '立春': [2, 4],
      '雨水': [2, 19],
      '惊蛰': [3, 6],
      '春分': [3, 21],
      '清明': [4, 5],
      '谷雨': [4, 20],
      '立夏': [5, 6],
      '小满': [5, 21],
      '芒种': [6, 6],
      '夏至': [6, 21],
      '小暑': [7, 7],
      '大暑': [7, 23],
      '立秋': [8, 8],
      '处暑': [8, 23],
      '白露': [9, 8],
      '秋分': [9, 23],
      '寒露': [10, 8],
      '霜降': [10, 23],
      '立冬': [11, 7],
      '小雪': [11, 22],
      '大雪': [12, 7],
      '冬至': [12, 22],
    };

    final dates = jieqiDates[jieqi];
    if (dates != null) {
      return DateTime(year, dates[0], dates[1]);
    }
    return null;
  }

  void _generateGrid() {
    List<String> yearDiaoti = DiaotiUtils.diaoti(
      _yearGanzhi,
      _isYearYangDun,
      1,
    );
    List<int> yearOrder = DiaotiUtils.getOrderList(_isYearYangDun);

    List<String> monthDiaoti = DiaotiUtils.diaoti(
      _monthGanzhi,
      _isMonthYangDun,
      1,
    );
    List<int> monthOrder = DiaotiUtils.getOrderList(_isMonthYangDun);

    List<String> dayDiaoti = DiaotiUtils.diaoti(_dayGanzhi, _isDayYangDun, 1);
    List<int> dayOrder = DiaotiUtils.getOrderList(_isDayYangDun);

    List<Map<String, String>> grid = List.generate(
      9,
      (index) => {'yearGanzhi': '', 'monthGanzhi': '', 'dayGanzhi': ''},
    );

    if (yearDiaoti.isNotEmpty) {
      for (int i = 0; i < yearDiaoti.length && i < 9; i++) {
        int index = yearOrder[i] - 1;
        String pureGanzhi = yearDiaoti[i].split(' ').first;
        grid[index]['yearGanzhi'] = pureGanzhi;
      }
    }

    if (monthDiaoti.isNotEmpty) {
      for (int i = 0; i < monthDiaoti.length && i < 9; i++) {
        int index = monthOrder[i] - 1;
        String pureGanzhi = monthDiaoti[i].split(' ').first;
        grid[index]['monthGanzhi'] = pureGanzhi;
      }
    }

    if (dayDiaoti.isNotEmpty) {
      for (int i = 0; i < dayDiaoti.length && i < 9; i++) {
        int index = dayOrder[i] - 1;
        String pureGanzhi = dayDiaoti[i].split(' ').first;
        grid[index]['dayGanzhi'] = pureGanzhi;
      }
    }

    setState(() {
      _gridData = grid;
    });
  }

  void _updateHighlightedGanZhi() {
    if (_yongShenModel == null || _nianMingList.isEmpty) return;

    setState(() {
      _highlightedGanZhi.clear();
    });

    for (int i = 0; i < _nianMingList.length; i++) {
      final nianMing = _nianMingList[i];
      final nianMingGanzhi = '${nianMing['gan']}${nianMing['zhi']}';
      final yongShenKey = '$nianMingGanzhi用神';

      if (_yongShenModel?.yongShenMap.containsKey(yongShenKey) ?? false) {
        final yongShen = _yongShenModel!.yongShenMap[yongShenKey]!;
        yongShen.ganZhiCollections.forEach((ganzhi, collection) {
          if (!_highlightedGanZhi.containsKey(ganzhi)) {
            _highlightedGanZhi[ganzhi] = [];
          }
          for (final xingShen in collection.xingShen) {
            _highlightedGanZhi[ganzhi]!.add({
              'xingShen': xingShen,
              'nianMing': nianMingGanzhi,
            });
          }
        });
      }
    }
  }

  void _showShensha(String ganzhi, String type, String title) {
    List<String> shensha = [];

    if (type == '年') {
      String yearDiaoTi = '';
      for (final data in _gridData) {
        if (data['yearGanzhi'] == ganzhi) {
          yearDiaoTi = ganzhi;
          break;
        }
      }
      shensha = _shenshaHelper.getYearShensha(ganzhi, yearDiaoTi);
    } else if (type == '月') {
      String monthDiaoTi = '';
      for (final data in _gridData) {
        if (data['monthGanzhi'] == ganzhi) {
          monthDiaoTi = ganzhi;
          break;
        }
      }
      shensha = _shenshaHelper.getMonthShensha(ganzhi, monthDiaoTi);
    } else if (type == '日') {
      String dayDiaoTi = '';
      for (final data in _gridData) {
        if (data['dayGanzhi'] == ganzhi) {
          dayDiaoTi = ganzhi;
          break;
        }
      }
      shensha = _shenshaHelper.getDayShensha(ganzhi, dayDiaoTi);
    }

    // 查找星神匹配结果
    XingshenMatchResult? xingshenResult;
    if (_yongShenModel != null) {
      xingshenResult = XingshenDisplayUtils.matchXingshen(
        _nianMingList,
        _yongShenModel,
        ganzhi,
      );
    }

    ShenshaDialog.show(
      context,
      ganzhi: ganzhi,
      type: type,
      title: title,
      shensha: shensha,
      xingShenList: xingshenResult?.xingShenList,
      nianMingList: xingshenResult?.nianMingList,
    );
  }

  void _showSymbolShensha(
    String symbol,
    int gongIndex,
    String type,
    String title,
  ) {
    List<String> shensha = [];

    if (type == '年') {
      shensha = _shenshaHelper.getYearShenshaBySymbol(symbol, gongIndex);
    }

    ShenshaDialog.show(
      context,
      ganzhi: symbol,
      type: type,
      title: title,
      shensha: shensha,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('神煞')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 时间显示 + 点击弹出滚轮
                UnifiedDateTimeField(
                  compact: true,
                  text:
                      '$_selectedYear-${_selectedMonth.toString().padLeft(2, '0')}-${_selectedDay.toString().padLeft(2, '0')}  ${_selectedHour.toString().padLeft(2, '0')}:00',
                  onTap: () => WheelDateTimePicker.show(
                    context,
                    initialYear: _selectedYear,
                    initialMonth: _selectedMonth,
                    initialDay: _selectedDay,
                    initialHour: _selectedHour,
                    initialMinute: 0,
                    initialSecond: 0,
                    title: '选择时间',
                    onConfirm: (year, month, day, hour, minute, second) {
                      setState(() {
                        _selectedYear = year;
                        _selectedMonth = month;
                        _selectedDay = day;
                        _selectedHour = hour;
                        _updateHourZhiIndex();
                        _calculateGanzhi();
                      });
                    },
                  ),
                ),
                const SizedBox(height: 8),
                _buildGanzhiInfo(),
                const SizedBox(height: 8),
                _buildDunInfo(),
                const SizedBox(height: 8),
                _buildNianMingSection(),
                const SizedBox(height: 10),
                NineGrid(
                  gridData: _gridData,
                  highlightedGanZhi: _highlightedGanZhi,
                  onGanzhiTap: _showShensha,
                  onSymbolTap: _showSymbolShensha,
                  nianMingList: _nianMingList,
                  yongShenModel: _yongShenModel,
                ),
                const SizedBox(height: 12),
                _buildLegend(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGanzhiInfo() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  TooltipText.ganzhiInfo,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildGanzhiPillar(
                    TooltipText.nianGanzhi,
                    _yearGanzhi,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildGanzhiPillar(
                    TooltipText.yueGanzhi,
                    _monthGanzhi,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildGanzhiPillar(TooltipText.riGanzhi, _dayGanzhi),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildGanzhiPillar(TooltipText.shiGanzhi, _hourGanzhi),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TooltipText.jieqi,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _jieqiDisplay,
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGanzhiPillar(String label, String value) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 54),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildDunInfo() {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.sync_alt, size: 20, color: colorScheme.secondary),
                const SizedBox(width: 8),
                Text(
                  TooltipText.dunMethod,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildDunPillar(TooltipText.nianDun, _isYearYangDun),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildDunPillar(TooltipText.yueDun, _isMonthYangDun),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildDunPillar(TooltipText.riDun, _isDayYangDun),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildDunPillar(TooltipText.shiDun, _isHourYangDun),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDunPillar(String label, bool isYangDun) {
    final palette = SuiyiPalette.of(context);
    final accent = isYangDun
        ? DunColors.yangOf(palette)
        : DunColors.yinOf(palette);
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            DunMapping.fromBool(isYangDun),
            maxLines: 1,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(color: accent),
          ),
        ],
      ),
    );
  }

  Widget _buildNianMingSection() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 年命组选择器
            NianMingGroupSelector(
              showNianMingSelector: false,
              showManageButton: true,
              onGroupSelected: (group, nianMings) {
                final list = nianMings.map((n) {
                  return {'gan': n.substring(0, 1), 'zhi': n.substring(1)};
                }).toList();
                setState(() {
                  _nianMingList = list;
                });
                _updateHighlightedGanZhi();
              },
            ),
            SizedBox(height: 8.h),
            const Text(TooltipText.nianmingSelect),
            SizedBox(height: 6.h),
            Column(
              children: [
                for (int i = 0; i < _nianMingList.length; i++) ...[
                  _buildNianMingRow(i),
                  if (i < _nianMingList.length - 1) const Divider(height: 20),
                ],
                SizedBox(height: 6.h),
                Center(
                  child: SizedBox(
                    width: 200.w,
                    child: ElevatedButton(
                      onPressed: _addNianMing,
                      child: const Text(ButtonLabels.addNianming),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNianMingRow(int index) {
    final nianMing = _nianMingList[index];
    final filteredZhi = _getFilteredZhi(nianMing['gan'] ?? '甲');

    return Row(
      children: [
        Expanded(
          child: _buildDropdownSelector(
            labelText: '${InputLabels.nianmingGan}${index + 1}',
            items: gan,
            currentValue: nianMing['gan'] ?? '甲',
            onChanged: (value) {
              if (value != null) _updateNianMingGan(index, value);
            },
          ),
        ),
        SizedBox(width: Spacing.small.w),
        Expanded(
          child: _buildDropdownSelector(
            labelText: '${InputLabels.nianmingZhi}${index + 1}',
            items: filteredZhi,
            currentValue: filteredZhi.contains(nianMing['zhi'])
                ? nianMing['zhi']
                : filteredZhi.first,
            onChanged: (value) {
              if (value != null) _updateNianMingZhi(index, value);
            },
          ),
        ),
        if (_nianMingList.length > 1) ...[
          SizedBox(width: Spacing.small.w),
          Expanded(
            child: ElevatedButton(
              onPressed: () => _removeNianMing(index),
              child: const Text(ButtonLabels.removeNianming),
            ),
          ),
        ],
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
      decoration: InputDecoration(
        labelText: labelText,
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      ),
      items: items
          .map(
            (item) => DropdownMenuItem(
              value: item,
              child: Text(
                item.toString(),
                style: const TextStyle(fontSize: FontSizes.medium),
              ),
            ),
          )
          .toList(),
      onChanged: onChanged,
      isExpanded: true,
      initialValue: items.contains(currentValue) ? currentValue : items.first,
    );
  }

  List<String> _getFilteredZhi(String ganValue) {
    final ganParity = ganOddEven[ganValue];
    if (ganParity == null) return zhi;
    return zhi.where((z) => zhiOddEven[z] == ganParity).toList();
  }

  void _addNianMing() {
    final defaultGan = gan.first;
    final defaultZhi = _getFilteredZhi(defaultGan).first;
    setState(() {
      _nianMingList.add({'gan': defaultGan, 'zhi': defaultZhi});
      _updateHighlightedGanZhi();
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
    final filteredZhi = _getFilteredZhi(g);
    String newZhi = _nianMingList[index]['zhi'] ?? '子';
    if (!filteredZhi.contains(newZhi)) {
      newZhi = filteredZhi.first;
    }
    setState(() {
      _nianMingList[index]['gan'] = g;
      _nianMingList[index]['zhi'] = newZhi;
      _updateHighlightedGanZhi();
    });
  }

  void _updateNianMingZhi(int index, String z) {
    setState(() {
      _nianMingList[index]['zhi'] = z;
      _updateHighlightedGanZhi();
    });
  }

  Widget _buildLegend() {
    final palette = SuiyiPalette.of(context);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              TooltipText.legend,
              style: TextStyle(
                fontSize: FontSizes.large.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Wrap(
              spacing: 16.w,
              runSpacing: 8.h,
              children: [
                _buildLegendItem(
                  DunColors.yangOf(palette).withValues(alpha: 0.3),
                  TooltipText.nianGanzhiHighlight,
                ),
                _buildLegendItem(
                  DunColors.yangOf(palette).withValues(alpha: 0.2),
                  TooltipText.yueGanzhiHighlight,
                ),
                _buildLegendItem(
                  DunColors.yinOf(palette).withValues(alpha: 0.3),
                  TooltipText.riGanzhiHighlight,
                ),
                _buildLegendItem(
                  palette.cinnabarWash,
                  TooltipText.nianmingHighlight,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16.w,
          height: 16.h,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(Radii.small.r),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        SizedBox(width: 4.w),
        Text(text, style: TextStyle(fontSize: FontSizes.small.sp)),
      ],
    );
  }
}
