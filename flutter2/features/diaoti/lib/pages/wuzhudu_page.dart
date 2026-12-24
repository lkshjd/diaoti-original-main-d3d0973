import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:lunar/lunar.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:diaoti_flutter/constants/diaoti_constants.dart';
import 'package:diaoti_flutter/utils/star_mansions_calc.dart';
import 'package:diaoti_flutter/utils/solar_longitude_calc.dart';
import 'package:diaoti_flutter/widgets/mansions_chart_painter.dart';
import 'package:diaoti_flutter/widgets/nianming_group_selector.dart';
import 'package:diaoti_flutter/widgets/wheel_date_time_picker.dart';

// =============================================================================
// 五主度页面 - 一比一复刻 整合程序.py
// =============================================================================
class WuZhuDuPage extends StatefulWidget {
  const WuZhuDuPage({super.key});

  @override
  State<WuZhuDuPage> createState() => _WuZhuDuPageState();
}

class _WuZhuDuPageState extends State<WuZhuDuPage> {
  // 滚轮选择器变量
  int _year = DateTime.now().year;
  int _month = DateTime.now().month;
  int _day = DateTime.now().day;
  int _hour = DateTime.now().hour;
  int _minute = DateTime.now().minute;
  int _second = 0;

  String _resultText = '';
  bool _isCalculating = false;
  List<MansionResult>? _mansionsData;
  List<WuZhuDuMarker> _markers = [];

  // 节气名称列表 (与Python SOLAR_TERMS_NAME完全一致)
  static const List<String> SOLAR_TERMS_NAME = [
    "冬至",
    "小寒",
    "大寒",
    "立春",
    "雨水",
    "惊蛰",
    "春分",
    "清明",
    "谷雨",
    "立夏",
    "小满",
    "芒种",
    "夏至",
    "小暑",
    "大暑",
    "立秋",
    "处暑",
    "白露",
    "秋分",
    "寒露",
    "霜降",
    "立冬",
    "小雪",
    "大雪",
  ];

  // 默认干支映射配置 (与Python DEFAULT_MAPPING_JSON完全一致)
  static const String DEFAULT_MAPPING_JSON = '''
{
    "斗指":{
       "甲":["立春"], "寅":["立春"], "乙":["惊蛰"], "卯":["惊蛰"],
       "辰":["清明"], "丙":["立夏"], "巳":["立夏"], "丁":["芒种"], "午":["芒种"],
       "未":["小暑"], "庚":["立秋"], "申":["立秋"], "辛":["白露"], "酉":["白露"],
       "戌":["寒露"], "壬":["立冬"], "亥":["立冬"], "癸":["大雪"], "子":["大雪"],
       "丑":["小寒"]
    },
    "日躔":{
       "甲":["小雪"], "寅":["小雪"], "乙":["霜降"], "卯":["霜降"],
       "辰":["秋分"], "丙":["处暑"], "巳":["处暑"], "丁":["大暑"], "午":["大暑"],
       "未":["夏至"], "庚":["小满"], "申":["小满"], "辛":["谷雨"], "酉":["谷雨"],
       "戌":["春分"], "壬":["雨水"], "亥":["雨水"], "癸":["大寒"], "子":["大寒"],
       "丑":["冬至"]
    }
}
''';

  late Map<String, dynamic> _mapping;
  bool _isLoadingMapping = true;

  @override
  void initState() {
    super.initState();
    _loadMapping();
  }

  // 从assets加载干支对应配置 (对应Python load_gan_zhi_mapping)
  Future<void> _loadMapping() async {
    try {
      final String jsonString = await rootBundle.loadString('assets/干支对应.json');
      setState(() {
        _mapping = json.decode(jsonString);
        _isLoadingMapping = false;
      });
    } catch (e) {
      setState(() {
        _mapping = json.decode(DEFAULT_MAPPING_JSON);
        _isLoadingMapping = false;
      });
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  // ==========================================================================
  // 核心算法：使用lunar库替代sxtwl
  // ==========================================================================

  /// 计算八字 (对应Python get_bazi)
  Map<String, Map<String, String>> _getBaZi(DateTime dt) {
    final solar = Solar.fromYmdHms(
      dt.year,
      dt.month,
      dt.day,
      dt.hour,
      dt.minute,
      dt.second,
    );
    final lunar = solar.getLunar();
    final eightChar = lunar.getEightChar();

    return {
      "year": {"gan": eightChar.getYearGan(), "zhi": eightChar.getYearZhi()},
      "month": {"gan": eightChar.getMonthGan(), "zhi": eightChar.getMonthZhi()},
      "day": {"gan": eightChar.getDayGan(), "zhi": eightChar.getDayZhi()},
      "hour": {"gan": eightChar.getTimeGan(), "zhi": eightChar.getTimeZhi()},
    };
  }

  /// 获取指定年份某个节气的精确DateTime (对应Python get_term_time_by_name)
  /// 使用lunar库的getJieQiTable获取精确节气时间
  DateTime? _getTermTimeByName(int year, String termName) {
    // 搜索year, year+1, year-1年的节气（与Python一致）
    for (int y in [year, year + 1, year - 1]) {
      // 用LunarYear获取节气精确时间
      try {
        // 通过遍历天来搜索该年份的节气
        // 构造该年某日的Lunar对象获取jieQiTable
        final solar = Solar.fromYmd(y, 6, 1);
        final lunar = solar.getLunar();
        final jieQiTable = lunar.getJieQiTable();

        for (var entry in jieQiTable.entries) {
          if (entry.key == termName) {
            final s = entry.value;
            return DateTime(
              s.getYear(),
              s.getMonth(),
              s.getDay(),
              s.getHour(),
              s.getMinute(),
              s.getSecond(),
            );
          }
        }
      } catch (_) {}
    }

    // 再尝试用更完善的搜索方式
    for (int y in [year, year + 1, year - 1]) {
      // 在不同月份尝试获取节气表
      for (int m in [1, 3, 6, 9, 12]) {
        try {
          final solar = Solar.fromYmd(y, m, 1);
          final lunar = solar.getLunar();
          final jieQiTable = lunar.getJieQiTable();
          for (var entry in jieQiTable.entries) {
            if (entry.key == termName) {
              final s = entry.value;
              return DateTime(
                s.getYear(),
                s.getMonth(),
                s.getDay(),
                s.getHour(),
                s.getMinute(),
                s.getSecond(),
              );
            }
          }
        } catch (_) {}
      }
    }
    return null;
  }

  /// 查找最近的前一个节和后一个气 (对应Python find_nearest_jie_qi)
  Map<String, Map<String, dynamic>> _findNearestJieQi(DateTime targetDt) {
    // 收集前后年份的所有节气
    List<Map<String, dynamic>> jieCandidates = [];
    List<Map<String, dynamic>> qiCandidates = [];

    for (int y in [targetDt.year - 1, targetDt.year, targetDt.year + 1]) {
      // 通过不同月份获取完整节气表
      Set<String> foundTerms = {};
      for (int m in [1, 3, 5, 7, 9, 11]) {
        try {
          final solar = Solar.fromYmd(y, m, 15);
          final lunar = solar.getLunar();
          final jieQiTable = lunar.getJieQiTable();

          for (var entry in jieQiTable.entries) {
            final name = entry.key;
            final jqIndex = SOLAR_TERMS_NAME.indexOf(name);
            if (jqIndex == -1) continue;

            // 用名称+年份做唯一标识避免重复
            final uniqueKey = '${name}_${entry.value.getYear()}';
            if (foundTerms.contains(uniqueKey)) continue;
            foundTerms.add(uniqueKey);

            final s = entry.value;
            final dt = DateTime(
              s.getYear(),
              s.getMonth(),
              s.getDay(),
              s.getHour(),
              s.getMinute(),
              s.getSecond(),
            );

            final item = {"name": name, "dt": dt, "index": jqIndex};

            if (jqIndex % 2 != 0) {
              jieCandidates.add(item);
            } else {
              qiCandidates.add(item);
            }
          }
        } catch (_) {}
      }
    }

    // 对应Python: prev_jie = sorted([x for x in jie_candidates if x['dt'] <= target_utc], key=...)[- 1]
    final prevJieList = jieCandidates
        .where((x) => !(x['dt'] as DateTime).isAfter(targetDt))
        .toList();
    prevJieList.sort(
      (a, b) => (a['dt'] as DateTime).compareTo(b['dt'] as DateTime),
    );

    // 对应Python: next_qi = sorted([x for x in qi_candidates if x['dt'] >= target_utc], key=...)[0]
    final nextQiList = qiCandidates
        .where((x) => !(x['dt'] as DateTime).isBefore(targetDt))
        .toList();
    nextQiList.sort(
      (a, b) => (a['dt'] as DateTime).compareTo(b['dt'] as DateTime),
    );

    final prevJie = prevJieList.isNotEmpty
        ? prevJieList.last
        : {"name": "未知", "dt": targetDt, "index": -1};
    final nextQi = nextQiList.isNotEmpty
        ? nextQiList.first
        : {"name": "未知", "dt": targetDt, "index": -1};

    return {"prevJie": prevJie, "nextQi": nextQi};
  }

  /// 戊己寄宫映射 (对应Python get_wuji_mapping_target)
  String _getWuJiMappingTarget(String char, DateTime birthDt) {
    if (char != '戊' && char != '己') return char;

    final int year = birthDt.year;
    final DateTime? chunFen = _getTermTimeByName(year, "春分");
    final DateTime? xiaZhi = _getTermTimeByName(year, "夏至");
    final DateTime? qiuFen = _getTermTimeByName(year, "秋分");
    final DateTime? dongZhi = _getTermTimeByName(year, "冬至");

    if (chunFen == null ||
        xiaZhi == null ||
        qiuFen == null ||
        dongZhi == null) {
      return char;
    }

    // 对应Python: if char == '戊': return '辰' if chun_fen <= birth_utc < qiu_fen else '戌'
    if (char == '戊') {
      return (!birthDt.isBefore(chunFen) && birthDt.isBefore(qiuFen))
          ? '辰'
          : '戌';
    }

    // 对应Python: if char == '己': return '未' if xia_zhi <= birth_utc < dong_zhi else '丑'
    if (char == '己') {
      return (!birthDt.isBefore(xiaZhi) && birthDt.isBefore(dongZhi))
          ? '未'
          : '丑';
    }

    return char;
  }

  // ==========================================================================
  // 4. 主计算流程 (对应Python main函数)
  // ==========================================================================
  void _calculate() {
    if (_isLoadingMapping) {
      setState(() {
        _resultText = '正在加载配置文件，请稍候...';
      });
      return;
    }

    setState(() {
      _isCalculating = true;
      _resultText = '';
    });

    // 使用Future.delayed让UI先更新
    Future.delayed(const Duration(milliseconds: 50), () {
      try {
        final year = _year;
        final month = _month;
        final day = _day;
        final hour = _hour;
        final minute = _minute;
        final second = _second;

        final localDt = DateTime(year, month, day, hour, minute, second);

        StringBuffer result = StringBuffer();
        result.writeln('★ 干支·斗柄·日躔 综合排盘程序 ★');
        result.writeln('=' * 50);
        result.writeln(
          '输入时间 (北京时间): $year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')} ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:${second.toString().padLeft(2, '0')}',
        );

        // === 计算八字 (对应Python get_bazi) ===
        final bazi = _getBaZi(localDt);
        result.writeln('-' * 50);
        result.writeln(
          '八字: '
          '${bazi['year']!['gan']}${bazi['year']!['zhi']}年  '
          '${bazi['month']!['gan']}${bazi['month']!['zhi']}月  '
          '${bazi['day']!['gan']}${bazi['day']!['zhi']}日  '
          '${bazi['hour']!['gan']}${bazi['hour']!['zhi']}时',
        );

        // === 查找最近的节气 (对应Python find_nearest_jie_qi) ===
        final jieQiResult = _findNearestJieQi(localDt);
        final prevJie = jieQiResult['prevJie']!;
        final nextQi = jieQiResult['nextQi']!;

        result.writeln('-' * 50);
        result.writeln(
          '最近的前一个节: 【${prevJie['name']}】 | 最近的后一个气: 【${nextQi['name']}】',
        );

        // === 1. 获取基础物理数值 (太阳视黄经) ===
        final double trueSunLon = SolarLongitudeCalc.getSolarLongitude(localDt);
        final double trueJieLon = SolarLongitudeCalc.getSolarLongitude(
          prevJie['dt'] as DateTime,
        );
        final double trueQiLon = SolarLongitudeCalc.getSolarLongitude(
          nextQi['dt'] as DateTime,
        );

        // === 2. 计算物理偏移量 ===
        final double offsetDou = (trueSunLon - trueJieLon) % 360.0;

        result.writeln('-' * 50);
        // === 3. 斗指显示层：加 90 度 ===
        final double displayDouNow = (trueSunLon + 90.0) % 360.0;
        result.writeln(
          '【当前斗指位置】: ${displayDouNow.toStringAsFixed(4)}° (显示已加90°)',
        );
        result.writeln('【当前太阳黄经】: ${trueSunLon.toStringAsFixed(4)}° (真实天文位置)');

        // === 计算干支主度 (斗指映射) ===
        result.writeln('-' * 50);
        result.writeln('【干支主度计算】 (基于斗指映射，显示已加90°)');

        final douZhiMap = _mapping['斗指'] as Map<String, dynamic>;
        final targets = [
          {"label": "年干", "char": bazi['year']!['gan']!},
          {"label": "年支", "char": bazi['year']!['zhi']!},
          {"label": "日干", "char": bazi['day']!['gan']!},
          {"label": "日支", "char": bazi['day']!['zhi']!},
        ];

        // 收集五主度标注
        final List<WuZhuDuMarker> collectedMarkers = [];
        // 斗指位置
        collectedMarkers.add(
          WuZhuDuMarker(
            label: '斗指',
            degree: displayDouNow,
            color: WuzhuduColors.douzhi,
          ),
        );

        // 干支主度配色（色弱友好：明度/色相差异最大化）
        const ganZhiColors = [
          WuzhuduColors.nianGan,
          WuzhuduColors.nianZhi,
          WuzhuduColors.riGan,
          WuzhuduColors.riZhi,
        ];

        for (int ti = 0; ti < targets.length; ti++) {
          final label = targets[ti]['label']!;
          final char = targets[ti]['char']!;
          final searchKey = _getWuJiMappingTarget(char, localDt);
          final note = char != searchKey ? "(原:$char -> 寄宫:$searchKey)" : "";

          final termNames = douZhiMap[searchKey];
          if (termNames == null || termNames is! List || termNames.isEmpty)
            continue;

          final termName = termNames[0] as String;
          final refDt = _getTermTimeByName(localDt.year, termName);
          if (refDt == null) continue;

          final double refTrueLon = SolarLongitudeCalc.getSolarLongitude(refDt);
          final double mainDegreeTrue = (refTrueLon + offsetDou) % 360.0;
          final double dispMain = (mainDegreeTrue + 90.0) % 360.0;

          result.writeln(
            '  $label[$char]$note -> 对应节气: $termName | 主度: ${dispMain.toStringAsFixed(4)}°',
          );

          collectedMarkers.add(
            WuZhuDuMarker(
              label: '$label[$char]',
              degree: dispMain,
              color: ganZhiColors[ti],
            ),
          );
        }

        // === 计算命宫主 (日躔映射：315 - 视黄经) ===
        result.writeln('-' * 50);
        result.writeln('【命宫主计算】 (已转换为盘面映射方位角)');

        final dayGan = bazi['day']!['gan']!;
        final riChanMap = _mapping['日躔'] as Map<String, dynamic>;
        final searchKey = _getWuJiMappingTarget(dayGan, localDt);
        final termNames = riChanMap[searchKey];

        if (termNames != null && termNames is List && termNames.isNotEmpty) {
          final termName = termNames[0] as String;
          final refDt = _getTermTimeByName(localDt.year, termName);
          if (refDt != null) {
            final double refTrueLon = SolarLongitudeCalc.getSolarLongitude(
              refDt,
            );

            // 对应Python: def get_chart_angle(lon): return (315.0-lon)%360.0
            double getChartAngle(double lon) => (315.0 - lon) % 360.0;

            // 2. 将三个关键点全部转换为盘面角度
            final double angleBirth = getChartAngle(trueSunLon);
            final double angleNext = getChartAngle(trueQiLon);
            final double angleRef = getChartAngle(refTrueLon);
            final double offsetOnChart = (angleBirth - angleNext) % 360.0;
            final double finalChartAngle = (angleRef - offsetOnChart) % 360.0;

            result.writeln(
              '  日干[$dayGan] -> 对应中气: $termName | 基准黄经: ${refTrueLon.toStringAsFixed(4)}° | 命宫主盘面方位角: ${finalChartAngle.toStringAsFixed(4)}°',
            );

            collectedMarkers.add(
              WuZhuDuMarker(
                label: '命宫主',
                degree: finalChartAngle,
                color: WuzhuduColors.mingGong,
              ),
            );
          } else {
            result.writeln('  无法获取 $termName 时间');
          }
        } else {
          result.writeln('  未找到映射: $searchKey');
        }

        result.writeln('=' * 50);

        // === 计算二十八宿黄道分布 ===
        final mansions = StarMansionsCalc.calculate(localDt);

        setState(() {
          _resultText = result.toString();
          _mansionsData = mansions;
          _markers = collectedMarkers;
          _isCalculating = false;
        });
      } catch (e, stackTrace) {
        setState(() {
          _resultText = '计算错误: $e\n$stackTrace';
          _mansionsData = null;
          _markers = [];
          _isCalculating = false;
        });
      }
    });
  }

  // ==========================================================================
  // UI 构建
  // ==========================================================================
  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('五主度'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => NianMingGroupSheet.show(
              context,
              hintText: '选择年命组以自动填入八字信息',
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '请选择公历出生时间',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            // 时间显示 + 点击弹出滚轮
            UnifiedDateTimeField(
              text:
                  '$_year-${_month.toString().padLeft(2, '0')}-${_day.toString().padLeft(2, '0')}  ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}:${_second.toString().padLeft(2, '0')}',
              onTap: () => WheelDateTimePicker.show(
                context,
                initialYear: _year,
                initialMonth: _month,
                initialDay: _day,
                initialHour: _hour,
                initialMinute: _minute,
                initialSecond: _second,
                title: '选择时间',
                onConfirm: (year, month, day, hour, minute, second) {
                  setState(() {
                    _year = year;
                    _month = month;
                    _day = day;
                    _hour = hour;
                    _minute = minute;
                    _second = second;
                  });
                },
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _isCalculating ? null : _calculate,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isCalculating
                  ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('计算', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 24),
            if (_resultText.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.wash,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.rule),
                ),
                child: SelectableText(
                  _resultText,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
                ),
              ),
            // 二十八宿黄道分布图（点击可查看大图）
            if (_mansionsData != null && _mansionsData!.isNotEmpty) ...[
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _MansionsFullScreen(
                        data: _mansionsData!,
                        timeStr:
                            '$_year-${_month.toString().padLeft(2, '0')}-${_day.toString().padLeft(2, '0')} '
                            '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
                        markers: _markers,
                      ),
                    ),
                  );
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: palette.panel,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: palette.rule),
                  ),
                  child: Stack(
                    children: [
                      MansionsChart(
                        data: _mansionsData!,
                        timeStr:
                            '$_year-${_month.toString().padLeft(2, '0')}-${_day.toString().padLeft(2, '0')} '
                            '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
                        markers: _markers,
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.ink.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.zoom_in,
                                color: palette.paper,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '点击放大',
                                style: TextStyle(
                                  color: palette.paper,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 全屏查看二十八宿图（支持手势缩放平移）
// =============================================================================
class _MansionsFullScreen extends StatelessWidget {
  final List<MansionResult> data;
  final String timeStr;
  final List<WuZhuDuMarker> markers;

  const _MansionsFullScreen({
    required this.data,
    required this.timeStr,
    required this.markers,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SuiyiPalette.of(context).panel,
      appBar: AppBar(
        title: const Text('二十八宿黄道分布图'),
      ),
      body: InteractiveViewer(
        minScale: 0.5,
        maxScale: 5.0,
        child: Center(
          child: MansionsChart(data: data, timeStr: timeStr, markers: markers),
        ),
      ),
    );
  }
}
