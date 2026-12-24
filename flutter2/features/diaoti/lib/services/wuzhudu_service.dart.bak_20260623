library;

/// 五主度服务层 - 核心计算逻辑
///
/// 提供五主度页面的核心计算功能，包括：
/// - 八字计算
/// - 节气查询
/// - 斗指/日躔映射
/// - 干支主度计算
/// - 命宫主计算

import 'package:lunar/lunar.dart';
import '../utils/solar_longitude_calc.dart';
import '../utils/star_mansions_calc.dart';
import '../constants/diaoti_constants.dart';

// ============================================================================
// 斗指/日躔映射数据
// ============================================================================

/// 默认斗指映射（干支对应节气）
const Map<String, List<String>> kDefaultDouZhiMapping = {
  "甲": ["立春"], "寅": ["立春"], "乙": ["惊蛰"], "卯": ["惊蛰"],
  "辰": ["清明"], "丙": ["立夏"], "巳": ["立夏"], "丁": ["芒种"], "午": ["芒种"],
  "未": ["小暑"], "庚": ["立秋"], "申": ["立秋"], "辛": ["白露"], "酉": ["白露"],
  "戌": ["寒露"], "壬": ["立冬"], "亥": ["立冬"], "癸": ["大雪"], "子": ["大雪"],
  "丑": ["小寒"]
};

/// 默认日躔映射（干支对应中气）
const Map<String, List<String>> kDefaultRiChanMapping = {
  "甲": ["小雪"], "寅": ["小雪"], "乙": ["霜降"], "卯": ["霜降"],
  "辰": ["秋分"], "丙": ["处暑"], "巳": ["处暑"], "丁": ["大暑"], "午": ["大暑"],
  "未": ["夏至"], "庚": ["小满"], "申": ["小满"], "辛": ["谷雨"], "酉": ["谷雨"],
  "戌": ["春分"], "壬": ["雨水"], "亥": ["雨水"], "癸": ["大寒"], "子": ["大寒"],
  "丑": ["冬至"]
};

// ============================================================================
// 结果数据类
// ============================================================================

/// 干支主度计算结果
class GanZhiMainDegree {
  final String label;        // 标签（如"年干"、"日支"）
  final String char;         // 原字符
  final String? searchKey;   // 映射搜索键
  final String? note;        // 备注（如寄宫说明）
  final String? termName;    // 对应节气/中气
  final double? degree;      // 计算出的主度

  GanZhiMainDegree({
    required this.label,
    required this.char,
    this.searchKey,
    this.note,
    this.termName,
    this.degree,
  });

  String get displayText {
    if (termName == null || degree == null) return '$label[$char]$note';
    return '$label[$char]$note -> 对应节气: $termName | 主度: ${degree!.toStringAsFixed(4)}°';
  }
}

/// 命宫主计算结果
class MingGongZhuResult {
  final String char;         // 日干
  final String? termName;    // 对应中气
  final double? refLon;      // 基准黄经
  final double? chartAngle;  // 盘面方位角
  final String? error;       // 错误信息

  MingGongZhuResult({
    required this.char,
    this.termName,
    this.refLon,
    this.chartAngle,
    this.error,
  });

  String get displayText {
    if (error != null) return '  $error';
    if (termName == null || refLon == null || chartAngle == null) {
      return '  无法获取中气信息';
    }
    return '  日干[$char] -> 对应中气: $termName | 基准黄经: ${refLon!.toStringAsFixed(4)}° | 命宫主盘面方位角: ${chartAngle!.toStringAsFixed(4)}°';
  }
}

/// 五主度标注数据
class WuZhuDuMarkerData {
  final String label;
  final double degree;
  final int colorValue;

  WuZhuDuMarkerData({
    required this.label,
    required this.degree,
    required this.colorValue,
  });
}

/// 五主度完整计算结果
class WuzhuduResult {
  final Map<String, Map<String, String>> bazi;
  final Map<String, dynamic> prevJie;
  final Map<String, dynamic> nextQi;
  final double sunLon;
  final double jieLon;
  final double qiLon;
  final double douZhiPosition;
  final List<GanZhiMainDegree> mainDegrees;
  final MingGongZhuResult? mingGongZhu;
  final List<MansionResult> mansions;
  final List<WuZhuDuMarkerData> markers;
  final String resultText;

  WuzhuduResult({
    required this.bazi,
    required this.prevJie,
    required this.nextQi,
    required this.sunLon,
    required this.jieLon,
    required this.qiLon,
    required this.douZhiPosition,
    required this.mainDegrees,
    this.mingGongZhu,
    required this.mansions,
    required this.markers,
    required this.resultText,
  });
}

// ============================================================================
// 五主度服务类
// ============================================================================

/// 五主度服务类
class WuzhuduService {
  WuzhuduService._();

  // ============================================================================
  // 节气常量
  // ============================================================================

  /// 二十四节气名称（按顺序）
  static const List<String> solarTermsName = [
    "冬至", "小寒", "大寒", "立春", "雨水", "惊蛰", "春分", "清明", "谷雨", "立夏",
    "小满", "芒种", "夏至", "小暑", "大暑", "立秋", "处暑", "白露", "秋分", "寒露",
    "霜降", "立冬", "小雪", "大雪",
  ];

  // ============================================================================
  // 八字计算
  // ============================================================================

  /// 计算八字
  /// 
  /// [dt] 日期时间
  /// 返回包含年、月、日、时干支的Map
  static Map<String, Map<String, String>> getBaZi(DateTime dt) {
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

  // ============================================================================
  // 节气查询
  // ============================================================================

  /// 获取指定节气的精确时间
  /// 
  /// [year] 年份
  /// [termName] 节气名称
  /// 返回节气发生的DateTime，如果找不到返回null
  static DateTime? getTermTimeByName(int year, String termName) {
    // 优先在年初和年末附近查找
    for (int y in [year, year + 1, year - 1]) {
      try {
        final solar = Solar.fromYmd(y, 6, 1);
        final lunar = solar.getLunar();
        final jieQiTable = lunar.getJieQiTable();
        for (var entry in jieQiTable.entries) {
          if (entry.key == termName) {
            final s = entry.value;
            return DateTime(s.getYear(), s.getMonth(), s.getDay(), s.getHour(), s.getMinute(), s.getSecond());
          }
        }
      } catch (_) {}
    }
    // 在关键月份查找
    for (int y in [year, year + 1, year - 1]) {
      for (int m in [1, 3, 6, 9, 12]) {
        try {
          final solar = Solar.fromYmd(y, m, 1);
          final lunar = solar.getLunar();
          final jieQiTable = lunar.getJieQiTable();
          for (var entry in jieQiTable.entries) {
            if (entry.key == termName) {
              final s = entry.value;
              return DateTime(s.getYear(), s.getMonth(), s.getDay(), s.getHour(), s.getMinute(), s.getSecond());
            }
          }
        } catch (_) {}
      }
    }
    return null;
  }

  /// 查找最近的节气
  /// 
  /// [targetDt] 目标时间
  /// 返回包含前一个节和后一个气的Map
  static Map<String, Map<String, dynamic>> findNearestJieQi(DateTime targetDt) {
    List<Map<String, dynamic>> jieCandidates = [];
    List<Map<String, dynamic>> qiCandidates = [];

    // 遍历前后一年范围内的日期
    for (int y in [targetDt.year - 1, targetDt.year, targetDt.year + 1]) {
      Set<String> foundTerms = {};
      for (int m in [1, 3, 5, 7, 9, 11]) {
        try {
          final solar = Solar.fromYmd(y, m, 15);
          final lunar = solar.getLunar();
          final jieQiTable = lunar.getJieQiTable();
          for (var entry in jieQiTable.entries) {
            final name = entry.key;
            final jqIndex = solarTermsName.indexOf(name);
            if (jqIndex == -1) continue;

            final uniqueKey = '${name}_${entry.value.getYear()}';
            if (foundTerms.contains(uniqueKey)) continue;
            foundTerms.add(uniqueKey);

            final s = entry.value;
            final dt = DateTime(s.getYear(), s.getMonth(), s.getDay(), s.getHour(), s.getMinute(), s.getSecond());
            final item = {"name": name, "dt": dt, "index": jqIndex};
            // 节气索引为奇数（1,3,5...），中气索引为偶数（0,2,4...）
            if (jqIndex % 2 != 0) {
              jieCandidates.add(item);
            } else {
              qiCandidates.add(item);
            }
          }
        } catch (_) {}
      }
    }

    // 找出最近的前一个节
    final prevJieList = jieCandidates.where((x) => !(x['dt'] as DateTime).isAfter(targetDt)).toList();
    prevJieList.sort((a, b) => (a['dt'] as DateTime).compareTo(b['dt'] as DateTime));

    // 找出最近的后一个气
    final nextQiList = qiCandidates.where((x) => !(x['dt'] as DateTime).isBefore(targetDt)).toList();
    nextQiList.sort((a, b) => (a['dt'] as DateTime).compareTo(b['dt'] as DateTime));

    final prevJie = prevJieList.isNotEmpty ? prevJieList.last : {"name": "未知", "dt": targetDt, "index": -1};
    final nextQi = nextQiList.isNotEmpty ? nextQiList.first : {"name": "未知", "dt": targetDt, "index": -1};

    return {"prevJie": prevJie, "nextQi": nextQi};
  }

  // ============================================================================
  // 戊己寄宫处理
  // ============================================================================

  /// 获取戊己的寄宫目标
  /// 
  /// [char] 干支字符
  /// [birthDt] 出生时间
  /// 返回寄宫后的字符（戊->辰/戌，己->未/丑）
  static String getWuJiMappingTarget(String char, DateTime birthDt) {
    if (char != '戊' && char != '己') return char;

    final int year = birthDt.year;
    final DateTime? chunFen = getTermTimeByName(year, "春分");
    final DateTime? xiaZhi = getTermTimeByName(year, "夏至");
    final DateTime? qiuFen = getTermTimeByName(year, "秋分");
    final DateTime? dongZhi = getTermTimeByName(year, "冬至");

    if (chunFen == null || xiaZhi == null || qiuFen == null || dongZhi == null) return char;

    if (char == '戊') {
      return (!birthDt.isBefore(chunFen) && birthDt.isBefore(qiuFen)) ? '辰' : '戌';
    }
    if (char == '己') {
      return (!birthDt.isBefore(xiaZhi) && birthDt.isBefore(dongZhi)) ? '未' : '丑';
    }
    return char;
  }

  // ============================================================================
  // 干支主度计算
  // ============================================================================

  /// 计算所有干支的主度
  /// 
  /// [bazi] 八字Map
  /// [mapping] 斗指映射
  /// [localDt] 本地时间
  /// [sunLon] 当前太阳黄经
  /// [jieLon] 前一个节的太阳黄经
  /// [qiLon] 后一个气的太阳黄经
  static List<GanZhiMainDegree> calculateMainDegrees(
    Map<String, Map<String, String>> bazi,
    Map<String, dynamic> mapping,
    DateTime localDt,
    double sunLon,
    double jieLon,
    double qiLon,
  ) {
    final results = <GanZhiMainDegree>[];

    // 计算斗指偏移
    final offsetDou = (sunLon - jieLon) % 360.0;

    // 目标干支列表
    final targets = [
      {"label": "年干", "char": bazi['year']!['gan']!},
      {"label": "年支", "char": bazi['year']!['zhi']!},
      {"label": "日干", "char": bazi['day']!['gan']!},
      {"label": "日支", "char": bazi['day']!['zhi']!},
    ];

    final douZhiMap = mapping['斗指'] as Map<String, dynamic>?;

    for (int ti = 0; ti < targets.length; ti++) {
      final label = targets[ti]['label']!;
      final char = targets[ti]['char']!;
      final searchKey = getWuJiMappingTarget(char, localDt);
      final note = char != searchKey ? "(原:$char -> 寄宫:$searchKey)" : "";

      if (douZhiMap == null) continue;
      final termNames = douZhiMap[searchKey];
      if (termNames == null || termNames is! List || termNames.isEmpty) continue;

      final termName = termNames[0] as String;
      final refDt = getTermTimeByName(localDt.year, termName);
      if (refDt == null) {
        results.add(GanZhiMainDegree(
          label: label,
          char: char,
          searchKey: searchKey,
          note: note,
        ));
        continue;
      }

      final double refTrueLon = SolarLongitudeCalc.getSolarLongitude(refDt);
      final double dispMain = ((refTrueLon + offsetDou) % 360.0 + 90.0) % 360.0;

      results.add(GanZhiMainDegree(
        label: label,
        char: char,
        searchKey: searchKey,
        note: note,
        termName: termName,
        degree: dispMain,
      ));
    }

    return results;
  }

  // ============================================================================
  // 命宫主计算
  // ============================================================================

  /// 计算命宫主
  /// 
  /// [bazi] 八字Map
  /// [mapping] 日躔映射
  /// [localDt] 本地时间
  /// [sunLon] 当前太阳黄经
  /// [qiLon] 后一个气的太阳黄经
  static MingGongZhuResult calculateMingGongZhu(
    Map<String, Map<String, String>> bazi,
    Map<String, dynamic> mapping,
    DateTime localDt,
    double sunLon,
    double qiLon,
  ) {
    final dayGan = bazi['day']!['gan']!;
    final riChanMap = mapping['日躔'] as Map<String, dynamic>?;
    
    if (riChanMap == null) {
      return MingGongZhuResult(char: dayGan, error: '未找到日躔映射');
    }

    final searchKey = getWuJiMappingTarget(dayGan, localDt);
    final termNames = riChanMap[searchKey];

    if (termNames == null || termNames is! List || termNames.isEmpty) {
      return MingGongZhuResult(char: dayGan, error: '未找到映射: $searchKey');
    }

    final termName = termNames[0] as String;
    final refDt = getTermTimeByName(localDt.year, termName);
    
    if (refDt == null) {
      return MingGongZhuResult(char: dayGan, termName: termName, error: '无法获取 $termName 时间');
    }

    final double refTrueLon = SolarLongitudeCalc.getSolarLongitude(refDt);

    // 盘面映射角度计算
    double getChartAngle(double lon) => (315.0 - lon) % 360.0;
    final double angleBirth = getChartAngle(sunLon);
    final double angleNext = getChartAngle(qiLon);
    final double angleRef = getChartAngle(refTrueLon);
    final double offsetOnChart = (angleBirth - angleNext) % 360.0;
    final double finalChartAngle = (angleRef - offsetOnChart) % 360.0;

    return MingGongZhuResult(
      char: dayGan,
      termName: termName,
      refLon: refTrueLon,
      chartAngle: finalChartAngle,
    );
  }

  // ============================================================================
  // 综合计算
  // ============================================================================

  /// 执行完整的五主度计算
  /// 
  /// [localDt] 本地日期时间
  /// [mapping] 斗指/日躔映射
  static WuzhuduResult calculate(DateTime localDt, Map<String, dynamic> mapping) {
    final StringBuffer result = StringBuffer();
    
    // 1. 头部信息
    result.writeln('★ 干支·斗柄·日躔 综合排盘程序 ★');
    result.writeln('=' * 50);
    result.writeln('输入时间 (北京时间): ${localDt.year}-${localDt.month.toString().padLeft(2, '0')}-${localDt.day.toString().padLeft(2, '0')} ${localDt.hour.toString().padLeft(2, '0')}:${localDt.minute.toString().padLeft(2, '0')}:${localDt.second.toString().padLeft(2, '0')}');

    // 2. 计算八字
    final bazi = getBaZi(localDt);
    result.writeln('-' * 50);
    result.writeln('八字: ${bazi['year']!['gan']}${bazi['year']!['zhi']}年  ${bazi['month']!['gan']}${bazi['month']!['zhi']}月  ${bazi['day']!['gan']}${bazi['day']!['zhi']}日  ${bazi['hour']!['gan']}${bazi['hour']!['zhi']}时');

    // 3. 查找最近节气
    final jieQiResult = findNearestJieQi(localDt);
    final prevJie = jieQiResult['prevJie']!;
    final nextQi = jieQiResult['nextQi']!;

    result.writeln('-' * 50);
    result.writeln('最近的前一个节: 【${prevJie['name']}】 | 最近的后一个气: 【${nextQi['name']}】');

    // 4. 计算太阳黄经
    final double trueSunLon = SolarLongitudeCalc.getSolarLongitude(localDt);
    final double trueJieLon = SolarLongitudeCalc.getSolarLongitude(prevJie['dt'] as DateTime);
    final double trueQiLon = SolarLongitudeCalc.getSolarLongitude(nextQi['dt'] as DateTime);

    result.writeln('-' * 50);
    final double displayDouNow = (trueSunLon + 90.0) % 360.0;
    result.writeln('【当前斗指位置】: ${displayDouNow.toStringAsFixed(4)}° (显示已加90°)');
    result.writeln('【当前太阳黄经】: ${trueSunLon.toStringAsFixed(4)}° (真实天文位置)');

    // 5. 干支主度计算
    result.writeln('-' * 50);
    result.writeln('【干支主度计算】 (基于斗指映射，显示已加90°)');

    final mainDegrees = calculateMainDegrees(
      bazi,
      mapping,
      localDt,
      trueSunLon,
      trueJieLon,
      trueQiLon,
    );

    final List<WuZhuDuMarkerData> markers = [];
    // 添加斗指标记
    markers.add(WuZhuDuMarkerData(
      label: '斗指',
      degree: displayDouNow,
      colorValue: WuzhuduColors.douzhi.value,
    ));

    for (int i = 0; i < mainDegrees.length; i++) {
      final md = mainDegrees[i];
      result.writeln(md.displayText);
      
      if (md.degree != null) {
        int colorValue;
        switch (i) {
          case 0: colorValue = WuzhuduColors.nianGan.value; break;
          case 1: colorValue = WuzhuduColors.nianZhi.value; break;
          case 2: colorValue = WuzhuduColors.riGan.value; break;
          default: colorValue = WuzhuduColors.riZhi.value;
        }
        markers.add(WuZhuDuMarkerData(
          label: '${md.label}[${md.char}]',
          degree: md.degree!,
          colorValue: colorValue,
        ));
      }
    }

    // 6. 命宫主计算
    result.writeln('-' * 50);
    result.writeln('【命宫主计算】 (已转换为盘面映射方位角)');

    final mingGongZhu = calculateMingGongZhu(
      bazi,
      mapping,
      localDt,
      trueSunLon,
      trueQiLon,
    );
    result.writeln(mingGongZhu.displayText);

    if (mingGongZhu.chartAngle != null) {
      markers.add(WuZhuDuMarkerData(
        label: '命宫主',
        degree: mingGongZhu.chartAngle!,
        colorValue: WuzhuduColors.mingGong.value,
      ));
    }

    result.writeln('=' * 50);

    // 7. 计算二十八宿
    final mansions = StarMansionsCalc.calculate(localDt);

    return WuzhuduResult(
      bazi: bazi,
      prevJie: prevJie,
      nextQi: nextQi,
      sunLon: trueSunLon,
      jieLon: trueJieLon,
      qiLon: trueQiLon,
      douZhiPosition: displayDouNow,
      mainDegrees: mainDegrees,
      mingGongZhu: mingGongZhu,
      mansions: mansions,
      markers: markers,
      resultText: result.toString(),
    );
  }
}
