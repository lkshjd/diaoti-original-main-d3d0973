import 'package:suiyi_ui/suiyi_ui.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lunar/lunar.dart';
import 'package:diaoti_flutter/models/constants.dart';
import 'package:diaoti_flutter/utils/responsive_layout.dart';
import 'package:diaoti_flutter/constants/diaoti_constants.dart';
import 'package:diaoti_flutter/widgets/nianming_group_selector.dart';
import 'package:diaoti_flutter/widgets/wheel_date_time_picker.dart';

class SanQiPage extends StatefulWidget {
  const SanQiPage({super.key});

  @override
  State<SanQiPage> createState() => _SanQiPageState();
}

class _SanQiPageState extends State<SanQiPage> {
  static const Map<String, int> _baJieStartPalace = {
    '立春': 8, '春分': 3, '立夏': 4, '夏至': 9,
    '立秋': 2, '秋分': 7, '立冬': 6, '冬至': 1,
  };

  static const List<String> _baJieNames = [
    '立春', '春分', '立夏', '夏至', '立秋', '秋分', '立冬', '冬至',
  ];

  static const List<Map<String, dynamic>> _sanQiRanges = [
    {'name': '乙奇', 'gan': '乙', 'totalDays': 15, 'start': 1, 'end': 15},
    {'name': '丙奇', 'gan': '丙', 'totalDays': 30, 'start': 16, 'end': 45},
    {'name': '丁奇', 'gan': '丁', 'totalDays': 45, 'start': 46, 'end': 90},
  ];

  Map<String, dynamic> _yueSanQiData = {};

  int _year = DateTime.now().year;
  int _month = DateTime.now().month;
  int _day = DateTime.now().day;
  int _hour = DateTime.now().hour;
  int _minute = DateTime.now().minute;

  String _resultText = '';
  Map<String, dynamic> _resultData = {};
  bool _isCalculating = false;

  @override
  void initState() {
    super.initState();
    _loadYueSanQiData();
  }

  Future<void> _loadYueSanQiData() async {
    try {
      final jsonStr = await rootBundle.loadString(AssetPaths.yueSanqi);
      _yueSanQiData = json.decode(jsonStr) as Map<String, dynamic>;
      WidgetsBinding.instance.addPostFrameCallback((_) => _calculate());
    } catch (e) {
      debugPrint('加载月三奇数据失败: $e');
      WidgetsBinding.instance.addPostFrameCallback((_) => _calculate());
    }
  }

  void _calculate() {
    setState(() => _isCalculating = true);
    Future.microtask(() {
      try {
        final dt = DateTime(_year, _month, _day, _hour, _minute);
        final result = _sanQiCalculate(dt);
        setState(() {
          _resultData = result;
          _resultText = _formatResult(result);
          _isCalculating = false;
        });
      } catch (e, st) {
        setState(() {
          _resultText = '计算错误: $e\n$st';
          _resultData = {};
          _isCalculating = false;
        });
      }
    });
  }

  Map<String, dynamic> _sanQiCalculate(DateTime dt) {
    final solar = Solar.fromYmdHms(dt.year, dt.month, dt.day, dt.hour, dt.minute, 0);
    final lunarObj = solar.getLunar();
    final eightChar = lunarObj.getEightChar();
    final yearGan = eightChar.getYearGan();
    final yearZhi = eightChar.getYearZhi();
    final yearGanZhi = '$yearGan$yearZhi';

    final baJieResult = _findNearestBaJie(dt);
    final String baJieName = baJieResult['name'];
    final DateTime baJieDate = baJieResult['date'];
    final int dayN = baJieResult['dayN'];

    final int jiaZiStartPalace = _baJieStartPalace[baJieName]!;
    final int yearGzIndex = sixtyJia.indexOf(yearGanZhi);
    if (yearGzIndex == -1) throw Exception('未找到年干支 $yearGanZhi');
    final int yearGzPalace = _getPalace(jiaZiStartPalace, yearGzIndex);

    int searchIdx = (yearGzIndex + 1) % 60;
    while (sixtyJia[searchIdx][0] != '乙') searchIdx = (searchIdx + 1) % 60;
    final int yiPalace = _getPalace(jiaZiStartPalace, searchIdx);
    final String yiGanZhi = sixtyJia[searchIdx];

    searchIdx = (searchIdx + 1) % 60;
    while (sixtyJia[searchIdx][0] != '丙') searchIdx = (searchIdx + 1) % 60;
    final int bingPalace = _getPalace(jiaZiStartPalace, searchIdx);
    final String bingGanZhi = sixtyJia[searchIdx];

    searchIdx = (searchIdx + 1) % 60;
    while (sixtyJia[searchIdx][0] != '丁') searchIdx = (searchIdx + 1) % 60;
    final int dingPalace = _getPalace(jiaZiStartPalace, searchIdx);
    final String dingGanZhi = sixtyJia[searchIdx];

    String currentQi = '';
    int currentQiPalace = 0;
    int remainDays = 0;
    String currentQiGanZhi = '';

    if (dayN >= 1 && dayN <= 15) {
      currentQi = LegendText.yiQi; currentQiPalace = yiPalace; currentQiGanZhi = yiGanZhi; remainDays = 15 - dayN;
    } else if (dayN >= 16 && dayN <= 45) {
      currentQi = LegendText.bingQi; currentQiPalace = bingPalace; currentQiGanZhi = bingGanZhi; remainDays = 30 - (dayN - 15);
    } else if (dayN >= 46 && dayN <= 90) {
      currentQi = LegendText.dingQi; currentQiPalace = dingPalace; currentQiGanZhi = dingGanZhi; remainDays = 45 - (dayN - 45);
    } else {
      currentQi = '超出90天范围'; remainDays = 0;
    }

    final Map<String, int> yueSanQiPalaces = _queryYueSanQi(lunarObj, yearZhi);
    final DateTime baJieDateDay = DateTime(baJieDate.year, baJieDate.month, baJieDate.day);

    return {
      'yearGanZhi': yearGanZhi,
      'baJieName': baJieName,
      'baJieDate': baJieDate,
      'dayN': dayN,
      'jiaZiStartPalace': jiaZiStartPalace,
      'yearGzPalace': yearGzPalace,
      'yiQi': {'palace': yiPalace, 'ganZhi': yiGanZhi, 'startDate': baJieDateDay, 'endDate': baJieDateDay.add(const Duration(days: 14))},
      'bingQi': {'palace': bingPalace, 'ganZhi': bingGanZhi, 'startDate': baJieDateDay.add(const Duration(days: 15)), 'endDate': baJieDateDay.add(const Duration(days: 44))},
      'dingQi': {'palace': dingPalace, 'ganZhi': dingGanZhi, 'startDate': baJieDateDay.add(const Duration(days: 45)), 'endDate': baJieDateDay.add(const Duration(days: 89))},
      'currentQi': currentQi,
      'currentQiPalace': currentQiPalace,
      'currentQiGanZhi': currentQiGanZhi,
      'remainDays': remainDays,
      'yueSanQi': yueSanQiPalaces,
    };
  }

  int _getPalace(int jiaZiPalace, int gzIndex) => (jiaZiPalace - 1 + gzIndex) % 9 + 1;

  Map<String, int> _queryYueSanQi(Lunar lunarObj, String yearZhi) {
    final int lunarMonth = lunarObj.getMonth();
    final String monthKey = _getChineseMonth(lunarMonth);
    final String zhiGroup = _getZhiGroup(yearZhi);
    final result = <String, int>{};
    if (_yueSanQiData.containsKey(monthKey)) {
      final monthData = _yueSanQiData[monthKey] as Map<String, dynamic>?;
      if (monthData != null && monthData.containsKey(zhiGroup)) {
        final qiData = monthData[zhiGroup] as Map<String, dynamic>?;
        if (qiData != null) {
          result['乙'] = _guaNameToPalace(qiData['乙'] as String? ?? '');
          result['丙'] = _guaNameToPalace(qiData['丙'] as String? ?? '');
          result['丁'] = _guaNameToPalace(qiData['丁'] as String? ?? '');
        }
      }
    }
    return result;
  }

  String _getChineseMonth(int month) {
    const months = {1: '正月', 2: '二月', 3: '三月', 4: '四月', 5: '五月', 6: '六月', 7: '七月', 8: '八月', 9: '九月', 10: '十月', 11: '十一月', 12: '十二月'};
    return months[month.abs()] ?? '正月';
  }

  String _getZhiGroup(String zhi) {
    if (['子', '午', '卯', '酉'].contains(zhi)) return '子午卯酉年';
    if (['寅', '申', '巳', '亥'].contains(zhi)) return '寅申巳亥年';
    return '辰戌丑未年';
  }

  int _guaNameToPalace(String guaName) {
    const guaMap = {'坎': 1, '坤': 2, '震': 3, '巽': 4, '中': 5, '乾': 6, '兑': 7, '艮': 8, '离': 9};
    return guaMap[guaName] ?? 5;
  }

  Map<String, dynamic> _findNearestBaJie(DateTime dt) {
    final candidates = <Map<String, dynamic>>[];
    for (int y in [dt.year, dt.year - 1]) {
      final solar = Solar.fromYmd(y, 6, 1);
      final lunarObj = solar.getLunar();
      final jieQiTable = lunarObj.getJieQiTable();

      for (final entry in jieQiTable.entries) {
        if (_baJieNames.contains(entry.key)) {
          final s = entry.value;
          final jieQiDt = DateTime(s.getYear(), s.getMonth(), s.getDay(), s.getHour(), s.getMinute(), s.getSecond());
          final jieQiDay = DateTime(s.getYear(), s.getMonth(), s.getDay());
          final dtDay = DateTime(dt.year, dt.month, dt.day);
          if (!jieQiDay.isAfter(dtDay)) {
            final diffDays = dtDay.difference(jieQiDay).inDays + 1;
            candidates.add({'name': entry.key, 'date': jieQiDt, 'dateDay': jieQiDay, 'dayN': diffDays});
          }
        }
      }
    }
    if (candidates.isEmpty) throw Exception('无法找到基准八节');
    candidates.sort((a, b) => (a['dayN'] as int).compareTo(b['dayN'] as int));
    return candidates.first;
  }

  String _formatResult(Map<String, dynamic> data) {
    final buf = StringBuffer();
    final baJieDate = data['baJieDate'] as DateTime;
    final baJieDateStr = '${baJieDate.year}-${baJieDate.month.toString().padLeft(2, '0')}-${baJieDate.day.toString().padLeft(2, '0')}';
    buf.writeln('═══ 基础信息 ═══');
    buf.writeln('年干支：${data['yearGanZhi']}');
    buf.writeln('基准八节：${data['baJieName']}（$baJieDateStr）');
    buf.writeln('累计天数 N = ${data['dayN']}');
    buf.writeln('');
    buf.writeln('═══ 宫位推算 ═══');
    buf.writeln('甲子起宫：${data['jiaZiStartPalace']}宫');
    buf.writeln('年干支 ${data['yearGanZhi']} 宫位：${data['yearGzPalace']}宫');
    buf.writeln('');
    buf.writeln('═══ 三奇宫位 ═══');
    final yi = data['yiQi'] as Map; final bing = data['bingQi'] as Map; final ding = data['dingQi'] as Map;
    buf.writeln('乙奇（${yi['ganZhi']}）→ ${yi['palace']}宫  [第1~15日]');
    buf.writeln('丙奇（${bing['ganZhi']}）→ ${bing['palace']}宫  [第16~45日]');
    buf.writeln('丁奇（${ding['ganZhi']}）→ ${ding['palace']}宫  [第46~90日]');
    buf.writeln('');
    buf.writeln('═══ 当前结果 ═══');
    buf.writeln('当前为 ${data['currentQi']} 管辖');
    buf.writeln('对应宫位：${data['currentQiPalace']}宫');
    buf.writeln('剩余管辖天数：${data['remainDays']}天');
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(PageTitles.sanqi),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => NianMingGroupSheet.show(
              context,
              hintText: '选择年命组以查看三奇信息',
              onGroupSelected: (group, nianMings) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('已选择年命组: ${group.name}，包含 ${nianMings.length} 个年命'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
            tooltip: '年命组',
          ),
        ],
      ),
      body: ResponsiveContainer(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(PageTitles.sanqi, style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 6.h),
              Text('根据八节起宫、年干支顺推，判定当前三奇管辖及宫位\n注意：八节三奇对宫同吉，中宫对宫为离', style: TextStyle(fontSize: 13.sp, color: palette.quiet)),
              SizedBox(height: 16.h),
              _buildTimeSelector(),
              SizedBox(height: 8.h),
              Center(child: OutlinedButton.icon(
                onPressed: () {
                  final now = DateTime.now();
                  setState(() { _year = now.year; _month = now.month; _day = now.day; _hour = now.hour; _minute = now.minute; });
                  _calculate();
                },
                icon: Icon(Icons.my_location, size: 18.sp),
                label: Text(ButtonLabels.currentTime, style: TextStyle(fontSize: 14.sp)),
              )),
              SizedBox(height: 20.h),
              if (_resultData.isNotEmpty) ...[_buildNineGridVisual()],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(InputLabels.selectTime, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 8.h),
        UnifiedDateTimeField(
          text: '$_year-${_month.toString().padLeft(2, '0')}-${_day.toString().padLeft(2, '0')}  ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
          onTap: () => SimpleWheelDateTimePicker.show(
            context,
            initialYear: _year,
            initialMonth: _month,
            initialDay: _day,
            initialHour: _hour,
            initialMinute: _minute,
            title: '选择时间',
            onConfirm: (year, month, day, hour, minute) {
              setState(() {
                _year = year;
                _month = month;
                _day = day;
                _hour = hour;
                _minute = minute;
              });
              _calculate();
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNineGridVisual() {
    if (_resultData.isEmpty) return const SizedBox.shrink();
    final palette = SuiyiPalette.of(context);
    final yi = _resultData['yiQi'] as Map;
    final bing = _resultData['bingQi'] as Map;
    final ding = _resultData['dingQi'] as Map;
    final currentQi = _resultData['currentQi'] as String;
    final yearPalace = _resultData['yearGzPalace'] as int;
    final yueSanQi = _resultData['yueSanQi'] as Map<String, int>? ?? {};

    const loShuOrder = [4, 9, 2, 3, 5, 7, 8, 1, 6];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('三奇宫位图：', style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 8.h),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4.w, mainAxisSpacing: 4.w, childAspectRatio: 1.2),
          itemCount: 9,
          itemBuilder: (context, index) {
            final palace = loShuOrder[index];
            final labels = <_PalaceLabel>[];
            final yueLabels = <_PalaceLabel>[];

            _addLabel(labels, yi, palace, LegendText.yiQi, SanqiColors.yiOf(palette), currentQi);
            _addLabel(labels, bing, palace, LegendText.bingQi, SanqiColors.bingOf(palette), currentQi);
            _addLabel(labels, ding, palace, LegendText.dingQi, SanqiColors.dingOf(palette), currentQi);

            if (yueSanQi['乙'] == palace) yueLabels.add(_PalaceLabel(LegendText.yueYi, SanqiColors.yueYiOf(palette), false));
            if (yueSanQi['丙'] == palace) yueLabels.add(_PalaceLabel(LegendText.yueBing, SanqiColors.yueBingOf(palette), false));
            if (yueSanQi['丁'] == palace) yueLabels.add(_PalaceLabel(LegendText.yueDing, SanqiColors.yueDingOf(palette), false));

            final isYearPalace = yearPalace == palace;

            return _buildPalaceCell(palette, palace, labels, yueLabels, isYearPalace);
          },
        ),
        SizedBox(height: 8.h),
        _buildLegend(palette),
      ],
    );
  }

  void _addLabel(List<_PalaceLabel> labels, Map qi, int palace, String name, Color color, String currentQi) {
    if (qi['palace'] == palace) {
      final startDate = qi['startDate'] as DateTime;
      final endDate = qi['endDate'] as DateTime;
      labels.add(_PalaceLabel(name, color, currentQi == name, dateRange: '${startDate.month}/${startDate.day}-${endDate.month}/${endDate.day}'));
    }
  }

  Widget _buildPalaceCell(SuiyiPalette palette, int palace, List<_PalaceLabel> labels, List<_PalaceLabel> yueLabels, bool isYearPalace) {
    return Container(
      decoration: BoxDecoration(
        color: labels.any((l) => l.isActive) ? palette.gold.withOpacity(0.15) : palette.wash,
        borderRadius: BorderRadius.circular(Radii.small),
        border: Border.all(color: labels.any((l) => l.isActive) ? palette.gold : palette.rule, width: labels.any((l) => l.isActive) ? 2 : 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$palace宫', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold, color: palette.quiet)),
              if (isYearPalace) ...[SizedBox(width: 4.w), Icon(Icons.person, size: 14.sp, color: palette.inkWater)],
            ],
          ),
          SizedBox(height: 2.h),
          if (labels.isEmpty)
            Text('—', style: TextStyle(fontSize: 12.sp, color: palette.quiet))
          else
            ...labels.map((l) => _buildLabelTag(l)),
          if (yueLabels.isNotEmpty) ...yueLabels.map((l) => _buildYueLabelTag(l)),
        ],
      ),
    );
  }

  Widget _buildLabelTag(_PalaceLabel l) {
    return Container(
      margin: EdgeInsets.only(top: 2.h),
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      decoration: BoxDecoration(
        color: l.isActive ? l.color.withOpacity(0.2) : l.color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(Radii.small),
        border: l.isActive ? Border.all(color: l.color, width: 1.5) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.isActive ? '★${l.name}' : l.name, style: TextStyle(fontSize: 12.sp, color: l.color, fontWeight: l.isActive ? FontWeight.bold : FontWeight.normal)),
          if (l.dateRange != null) ...[SizedBox(height: 1.h), Text(l.dateRange!, style: TextStyle(fontSize: 9.sp, color: l.color.withOpacity(0.8), height: 1.0))],
        ],
      ),
    );
  }

  Widget _buildYueLabelTag(_PalaceLabel l) {
    return Container(
      margin: EdgeInsets.only(top: 2.h),
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 1.h),
      decoration: BoxDecoration(color: l.color.withOpacity(0.08), borderRadius: BorderRadius.circular(Radii.small)),
      child: Text(l.name, style: TextStyle(fontSize: 11.sp, color: l.color)),
    );
  }

  Widget _buildLegend(SuiyiPalette palette) {
    return Column(
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('八节三奇：', style: TextStyle(fontSize: 11.sp, color: palette.quiet)),
          SizedBox(width: 8.w),
          _legendItem(palette, LegendText.yiQi, SanqiColors.yiOf(palette)),
          SizedBox(width: 12.w),
          _legendItem(palette, LegendText.bingQi, SanqiColors.bingOf(palette)),
          SizedBox(width: 12.w),
          _legendItem(palette, LegendText.dingQi, SanqiColors.dingOf(palette)),
          SizedBox(width: 12.w),
          Icon(Icons.person, size: 14.sp, color: palette.inkWater),
          SizedBox(width: 4.w),
          Text('太岁', style: TextStyle(fontSize: 12.sp, color: palette.quiet)),
        ]),
        SizedBox(height: 4.h),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('月三奇：', style: TextStyle(fontSize: 11.sp, color: palette.quiet)),
          SizedBox(width: 8.w),
          _legendItem(palette, LegendText.yueYi, SanqiColors.yueYiOf(palette)),
          SizedBox(width: 12.w),
          _legendItem(palette, LegendText.yueBing, SanqiColors.yueBingOf(palette)),
          SizedBox(width: 12.w),
          _legendItem(palette, LegendText.yueDing, SanqiColors.yueDingOf(palette)),
        ]),
      ],
    );
  }

  Widget _legendItem(SuiyiPalette palette, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10.w, height: 10.w, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        SizedBox(width: 4.w),
        Text(label, style: TextStyle(fontSize: 12.sp, color: palette.quiet)),
      ],
    );
  }
}

class _PalaceLabel {
  final String name;
  final Color color;
  final bool isActive;
  final String? dateRange;
  _PalaceLabel(this.name, this.color, this.isActive, {this.dateRange});
}
