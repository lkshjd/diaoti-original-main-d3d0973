/// 择吉计算引擎
///
/// 遍历指定日期范围内每日白天时段（5:00-19:00，每20分钟），
/// 依次执行八步筛选，输出吉时+吉方度数列表。
library zeji_calculator;

import 'package:lunar/lunar.dart';
import 'twentyfour_mountains.dart';
import 'xiong_fang_calculator.dart';
import 'diaoti_utils.dart';
import '../services/python_ephemeris.dart';
import 'true_solar_time.dart';
import '../models/shen_json_model.dart';

const Map<String, List<String>> _diZhiXing = {
  '子': ['卯'],
  '丑': ['戌'],
  '寅': ['巳'],
  '卯': ['子'],
  '辰': ['辰'],
  '巳': ['申'],
  '午': ['午'],
  '未': ['丑'],
  '申': ['寅'],
  '酉': ['酉'],
  '戌': ['未'],
  '亥': ['亥'],
};

/// 单条择吉结果
class ZejiResult {
  final DateTime time;
  final DateTime? clockTime;
  final double degree;
  bool hasTianYueDe = false;
  bool hasZhengMa = false;
  bool hasTianLu = false;
  bool usesTrueLuMa = false;
  bool hasPeachBlossom = false;
  bool hasHongLuan = false;
  bool hasTianXi = false;
  bool hasRenDao = false;
  bool hasShengQi = false;
  bool hasTianYi = false;
  bool hasBaZhaiGuiCang = false;
  bool hasYinGui = false;
  bool hasYangGui = false;
  bool hasSanHeJu = false;
  bool hasDiXing = false;
  bool hasZunXing = false;
  bool hasSuiDe = false;
  String sanHeJu = '';
  String solarTerm = '';
  String zunDiSource = '';
  String diMountain = '';
  String zunMountain = '';
  List<String> yinGuiSources = [];
  List<String> yangGuiSources = [];
  List<String> zhengMaSources = [];
  List<String> tianLuSources = [];
  List<String> peachBlossomSources = [];
  List<String> hongLuanSources = [];
  List<String> tianXiSources = [];
  List<String> shengQiSources = [];
  List<String> tianYiSources = [];
  String renDaoMountain = '';
  String renDaoSource = '';
  String baZhaiGuiCangStar = '';
  String baZhaiGuiCangGrade = '';
  String baZhaiGuiCangResultGua = '';
  String baZhaiGuiCangDetail = '';
  List<String> tianYueDeSources = [];
  List<String> nianShenShaSources = [];
  List<String> suiDeSources = [];
  final String mountain;
  final List<String> matchedStars;
  final String direction;
  final List<List<double>> xiongRanges;

  // 详情上下文
  final List<String> yearDiaotiGanzhi;
  final List<String> monthDiaotiGanzhi;
  final List<String> dayDiaotiGanzhi;
  final List<String> hourDiaotiGanzhi;
  final List<String> yearTiGanzhi;
  final List<String> monthTiGanzhi;
  final List<String> dayTiGanzhi;
  final List<String> hourTiGanzhi;
  final int lunarMonth; // 农历月 (1-12)
  final String yearGanzhi;
  final String monthGanzhi;
  final String dayGanzhi;
  final String hourGanzhi;

  // 天星位置数据
  final Map<String, double> planetLongitudes; // 天体名 -> 黄道经度
  final Map<String, double> planetAzimuths; // 天体名 -> 地平方位角
  final double ascDegree; // 命度 (Ascendant)
  final Map<String, List<String>> hitYaoStars; // 命中的天体 -> 对应曜星

  int level = 1; // 星神分级: 1=仅年有, 2=仅月有, 3=年月都有

  ZejiResult({
    required this.time,
    this.clockTime,
    required this.degree,
    required this.mountain,
    required this.matchedStars,
    required this.direction,
    this.xiongRanges = const [],
    this.yearDiaotiGanzhi = const [],
    this.monthDiaotiGanzhi = const [],
    this.dayDiaotiGanzhi = const [],
    this.hourDiaotiGanzhi = const [],
    this.yearTiGanzhi = const [],
    this.monthTiGanzhi = const [],
    this.dayTiGanzhi = const [],
    this.hourTiGanzhi = const [],
    this.lunarMonth = 1,
    this.yearGanzhi = '',
    this.monthGanzhi = '',
    this.dayGanzhi = '',
    this.hourGanzhi = '',
    this.planetLongitudes = const {},
    this.planetAzimuths = const {},
    this.ascDegree = 0,
    this.hitYaoStars = const {},
    this.level = 1,
  });

  /// Starts another assessment with the same underlying candidate data.
  ZejiResult forAssessment() => ZejiResult(
    time: time,
    clockTime: clockTime,
    degree: degree,
    mountain: mountain,
    matchedStars: matchedStars,
    direction: direction,
    xiongRanges: xiongRanges,
    yearDiaotiGanzhi: yearDiaotiGanzhi,
    monthDiaotiGanzhi: monthDiaotiGanzhi,
    dayDiaotiGanzhi: dayDiaotiGanzhi,
    hourDiaotiGanzhi: hourDiaotiGanzhi,
    yearTiGanzhi: yearTiGanzhi,
    monthTiGanzhi: monthTiGanzhi,
    dayTiGanzhi: dayTiGanzhi,
    hourTiGanzhi: hourTiGanzhi,
    lunarMonth: lunarMonth,
    yearGanzhi: yearGanzhi,
    monthGanzhi: monthGanzhi,
    dayGanzhi: dayGanzhi,
    hourGanzhi: hourGanzhi,
    planetLongitudes: planetLongitudes,
    planetAzimuths: planetAzimuths,
    ascDegree: ascDegree,
    hitYaoStars: hitYaoStars,
  );

  @override
  String toString() =>
      '${_fmt(time)} ${degree.toStringAsFixed(1)}° $mountain $matchedStars';
  static String _fmt(DateTime t) =>
      '${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} '
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

/// 择吉计算器
String? luoJiSunSameHorizonMountain(List<double> azimuths) {
  if (azimuths.length <= 8) return null;
  final sun = azimuths[0];
  final luo = azimuths[7];
  final ji = azimuths[8];
  if (!sun.isFinite || !luo.isFinite || !ji.isFinite) return null;
  final sunMountain = degreeToMountain(sun);
  if (degreeToMountain(luo) != sunMountain ||
      degreeToMountain(ji) != sunMountain) {
    return null;
  }
  return sunMountain;
}

List<double> buildTianXingCandidateDegrees({
  required double sunChartDegree,
  required Set<String> jiMountains,
  bool enableSunSanHeOpposite = true,
}) {
  if (enableSunSanHeOpposite) {
    return [
      sunChartDegree,
      (sunChartDegree + 180) % 360,
      (sunChartDegree + 120) % 360,
      (sunChartDegree + 240) % 360,
    ];
  }
  return [
    for (final mountain in mountains24)
      if (jiMountains.contains(mountain))
        mountainToDegreeStart(mountain).toDouble(),
  ];
}

List<String> buildTiGanzhiGrid(
  List<String> diaotiGrid,
  String diaotiCenterGanzhi,
  bool isYangDun,
  int diaotiZaNum,
) {
  if (diaotiCenterGanzhi.length < 2) return List<String>.filled(9, '');
  const branchToDisplayIndex = <String, int>{
    '子': 7,
    '未': 2,
    '申': 2,
    '卯': 3,
    '辰': 0,
    '巳': 0,
    '戌': 8,
    '亥': 8,
    '酉': 5,
    '丑': 6,
    '寅': 6,
    '午': 1,
  };
  final centerBranch = diaotiCenterGanzhi[diaotiCenterGanzhi.length - 1];
  final sourceIndex = branchToDisplayIndex[centerBranch];
  if (sourceIndex == null) return List<String>.filled(9, '');
  if (sourceIndex < 0 || sourceIndex >= diaotiGrid.length) {
    return List<String>.filled(9, '');
  }
  final sourceGanzhis = diaotiGrid[sourceIndex]
      .split('、')
      .map((item) => item.trim())
      .where((item) => item.length >= 2)
      .toList();
  if (sourceGanzhis.isEmpty) return List<String>.filled(9, '');

  final sourceGrid = DiaotiUtils.generateGrid(
    sourceGanzhis.first,
    isYangDun,
    diaotiZaNum,
  );
  final grid = List<String>.filled(9, '');
  for (int index = 0; index < sourceGrid.length && index < 9; index++) {
    if (sourceGrid[index].isEmpty) continue;
    grid[index] = sourceGrid[index]
        .map((item) => item.split(' ').first)
        .where((item) => item.isNotEmpty)
        .join('、');
  }
  return grid;
}

bool shouldRejectBySiZhuConflicts({
  required String yearGz,
  required String monthGz,
  required String dayGz,
  required String hourGz,
  bool enableDiZhiChong = true,
  bool enableTianGanChongDay = true,
  bool enableDiZhiXingDay = true,
}) {
  final yearGan = yearGz[0];
  final monthGan = monthGz[0];
  final dayGan = dayGz[0];
  final hourGan = hourGz[0];
  final yearZhi = yearGz[yearGz.length - 1];
  final monthZhi = monthGz[monthGz.length - 1];
  final dayZhi = dayGz[dayGz.length - 1];
  final hourZhi = hourGz[hourGz.length - 1];

  if (enableDiZhiChong) {
    final allZhi = [yearZhi, monthZhi, dayZhi, hourZhi];
    for (int i = 0; i < allZhi.length; i++) {
      for (int j = i + 1; j < allZhi.length; j++) {
        if (diZhiChong[allZhi[i]] == allZhi[j]) return true;
      }
    }
  }
  if (enableTianGanChongDay) {
    for (final gan in [yearGan, monthGan, hourGan]) {
      if (tianGanChong[gan] == dayGan) return true;
    }
  }
  if (enableDiZhiXingDay) {
    for (final zhi in [yearZhi, monthZhi, hourZhi]) {
      if ((_diZhiXing[zhi] ?? const <String>[]).contains(dayZhi)) return true;
    }
  }
  return false;
}

bool hasDayPillarNianMingConflict(
  String dayGz,
  List<Map<String, String>> nianMingList,
) {
  for (final nianMing in nianMingList) {
    final nianMingGz = '${nianMing['gan'] ?? ''}${nianMing['zhi'] ?? ''}';
    if (nianMingGz.length >= 2 && isGanZhiChong(dayGz, nianMingGz)) {
      return true;
    }
  }
  return false;
}

class ZejiCalculator {
  static bool debugEnabled = false; // 调试输出开关，由设置页面控制
  final DateTime startDate;
  final DateTime endDate;
  final double latitude;
  final double longitude;
  final List<Map<String, String>> nianMingList;
  final Map<String, dynamic> tianXingData;
  final ShenJsonModel? yongShenModel;
  final String currentYearGanzhi;
  final int diaotiZaNum;
  final bool enableTaiSui;
  final bool enableNianPo;
  final bool enableTianGuanFu;
  final bool enableDiGuanFu;
  final bool enableWuJiDuTian;
  final bool enableDiaotiTaiSuiNianPo;
  final bool enableDiaotiGuanFu;
  final bool enableZiBaiWuHuang;
  final bool enableMonthBingDing;
  final bool enableYearBingDing;
  final bool enableMonthWuJiDuTian;
  final bool enableWuZiSha;
  final bool enableChongYouSha;
  final bool enableDiaotiChongNianMing;
  final bool enableYinFu;
  final bool enableLiShi;
  final bool enableTianJinShen;
  final bool enableDiJinShen;
  final bool enableSanSha;
  final bool enableLuoJiSunSameMountain;
  final bool enableDayPillarChongNianMing;
  final bool enableSiZhuDiZhiChong;
  final bool enableSiZhuTianGanChongDay;
  final bool enableSiZhuDiZhiXingDay;
  final bool enableTianXingSanHeOpposite;

  final Future<List<MoiraPlanetResult>> Function(List<BatchRequest>)
  _computeBatch;
  List<ZejiResult> results = [];
  bool _isComputing = false;
  String _progress = '';
  double _progressFraction = 0.0;

  ZejiCalculator({
    required this.startDate,
    required this.endDate,
    required this.latitude,
    required this.longitude,
    required this.nianMingList,
    required this.tianXingData,
    this.yongShenModel,
    required this.currentYearGanzhi,
    this.diaotiZaNum = 1,
    this.enableTaiSui = true,
    this.enableNianPo = true,
    this.enableTianGuanFu = true,
    this.enableDiGuanFu = true,
    this.enableWuJiDuTian = true,
    this.enableDiaotiTaiSuiNianPo = true,
    this.enableDiaotiGuanFu = true,
    this.enableZiBaiWuHuang = true,
    this.enableMonthBingDing = true,
    this.enableYearBingDing = true,
    this.enableMonthWuJiDuTian = true,
    this.enableWuZiSha = true,
    this.enableChongYouSha = true,
    this.enableDiaotiChongNianMing = true,
    this.enableYinFu = true,
    this.enableLiShi = false,
    this.enableTianJinShen = false,
    this.enableDiJinShen = false,
    this.enableSanSha = false,
    this.enableLuoJiSunSameMountain = true,
    this.enableDayPillarChongNianMing = true,
    this.enableSiZhuDiZhiChong = true,
    this.enableSiZhuTianGanChongDay = true,
    this.enableSiZhuDiZhiXingDay = true,
    this.enableTianXingSanHeOpposite = true,
    Future<List<MoiraPlanetResult>> Function(List<BatchRequest>)? computeBatch,
  }) : _computeBatch = computeBatch ?? PythonEphemeris().computeBatch;

  bool get isComputing => _isComputing;
  String get progress => _progress;
  double get progressFraction => _progressFraction;

  static const Map<String, int> _bodyToPlanet = {
    '日': 0,
    '月': 1,
    '水': 2,
    '金': 3,
    '火': 4,
    '木': 5,
    '土': 6,
    '罗': 7,
    '计': 8,
    '孛': 9,
    '气': 10,
  };

  /// 黄道经度 → 罗盘盘面度数（与 ChartPainter.computePlanetHits 一致）
  /// chartDeg = (315° - eclDeg) % 360°, 自逆
  static double toChartDeg(double eclDeg) =>
      ((315.0 - eclDeg) % 360.0 + 360.0) % 360.0;

  Future<void> calculate() async {
    _isComputing = true;
    results = [];
    final slices = _generateTimeSlices();
    final total = slices.length;
    if (total == 0) {
      _isComputing = false;
      return;
    }

    // 收集所有切片的 jdUt，构建批量请求
    _progress = '计算行星位置...';
    final batchRequests = <BatchRequest>[];
    for (int si = 0; si < total; si++) {
      final clockDt = slices[si];
      try {
        final solar = Solar.fromYmdHms(
          clockDt.year,
          clockDt.month,
          clockDt.day,
          clockDt.hour,
          clockDt.minute,
          0,
        );
        final jdUt = solar.getJulianDay() - 8.0 / 24.0;
        batchRequests.add(
          BatchRequest(jdUt: jdUt, lat: latitude, lon: longitude),
        );
      } catch (_) {
        batchRequests.add(BatchRequest(jdUt: 0, lat: latitude, lon: longitude));
      }
    }

    // 一次 Python 批量调用
    late final List<MoiraPlanetResult> planetResults;
    try {
      planetResults = await _computeBatch(batchRequests);
      if (debugEnabled) print('[择吉] Python批量计算完成: ${planetResults.length}条');
    } catch (e) {
      print('[择吉] Python批量计算失败: $e');
      _isComputing = false;
      return;
    }

    // 逐切片筛选
    for (int si = 0; si < total; si++) {
      _progressFraction = si / total;
      _progress = '${((si / total) * 100).toStringAsFixed(0)}%';
      try {
        if (si < planetResults.length) {
          final clockDt = slices[si];
          final baziDt = toTrueSolarTime(clockDt, longitude);
          results.addAll(
            _processTimeSlice(
              clockDt,
              baziDt,
              planetResults[si],
              clockTime: clockDt,
            ),
          );
        }
      } catch (_) {}
    }
    if (debugEnabled)
      print('[择吉] === 计算完成: ${slices.length}个切片 → ${results.length}条结果 ===');
    _progressFraction = 1.0;
    _progress = '完成';
    _isComputing = false;
    results.sort((a, b) => a.time.compareTo(b.time));
  }

  List<DateTime> _generateTimeSlices() {
    final slices = <DateTime>[];
    var day = DateTime(startDate.year, startDate.month, startDate.day);
    final lastDay = DateTime(endDate.year, endDate.month, endDate.day);
    while (!day.isAfter(lastDay)) {
      for (int h = 6; h < 21; h++) {
        for (int m = 0; m < 60; m += 20) {
          slices.add(DateTime(day.year, day.month, day.day, h, m));
        }
      }
      day = day.add(const Duration(days: 1));
    }
    return slices;
  }

  List<ZejiResult> _processTimeSlice(
    DateTime clockDt,
    DateTime baziDt,
    MoiraPlanetResult planetResult, {
    DateTime? clockTime,
  }) {
    final solar = Solar.fromYmdHms(
      baziDt.year,
      baziDt.month,
      baziDt.day,
      baziDt.hour,
      baziDt.minute,
      0,
    );
    final lunar = Lunar.fromSolar(solar);
    final dayGz = lunar.getDayInGanZhiExact2();
    final yearGz = lunar.getYearInGanZhiExact();
    final monthGz = lunar.getMonthInGanZhiExact();
    final hourGz = lunar.getTimeInGanZhi();
    if (dayGz.length < 2 ||
        yearGz.length < 2 ||
        monthGz.length < 2 ||
        hourGz.length < 2)
      return [];

    if (enableDayPillarChongNianMing) {
      if (hasDayPillarNianMingConflict(dayGz, nianMingList)) return [];
    }

    if (shouldRejectBySiZhuConflicts(
      yearGz: yearGz,
      monthGz: monthGz,
      dayGz: dayGz,
      hourGz: hourGz,
      enableDiZhiChong: enableSiZhuDiZhiChong,
      enableTianGanChongDay: enableSiZhuTianGanChongDay,
      enableDiZhiXingDay: enableSiZhuDiZhiXingDay,
    )) {
      return [];
    }

    final dayGan = dayGz[0];
    final yearZhi = yearGz[yearGz.length - 1];

    // Step 2: 日干克方 + 生日干方剔除
    final dayElement = ganElement[dayGan] ?? '';
    final excludedMountains = <String>{};
    if (dayElement.isNotEmpty) {
      final overcomeTarget = wuXingOvercome[dayElement] ?? '';
      final bornTarget = wuXingBornBy[dayElement] ?? '';
      for (final m in mountains24) {
        final me = mountainElement[m] ?? '';
        if (me == overcomeTarget || me == bornTarget) excludedMountains.add(m);
      }
    }

    // Step 3: 吊替
    final yearDiaotiGanzhi = _runDiaoti(yearGz, true);
    final monthDiaotiGanzhi = _runDiaoti(monthGz, true);
    // 日吊替：冬至后夏至前为阳遁，否则阴遁
    final dayIsYang = _isDayYangDun(lunar, solar);
    final dayDiaotiGanzhi = _runDiaoti(dayGz, dayIsYang);
    final hourDiaotiGanzhi = _runDiaoti(hourGz, dayIsYang);
    final yearTiGanzhi = _runTi(yearDiaotiGanzhi, yearGz, true);
    final monthTiGanzhi = _runTi(monthDiaotiGanzhi, monthGz, true);
    final dayTiGanzhi = _runTi(dayDiaotiGanzhi, dayGz, dayIsYang);
    final hourTiGanzhi = _runTi(hourDiaotiGanzhi, hourGz, dayIsYang);
    final jiPalaces = <int>{};
    for (int p = 0; p < 9; p++) {
      if (p == 4) continue; // 中宫跳过
      if (yearDiaotiGanzhi[p].isNotEmpty || monthDiaotiGanzhi[p].isNotEmpty) {
        // 顺序索引: palace = index + 1
        jiPalaces.add(p + 1);
      }
    }
    final jiMountains = <String>{};
    for (final palace in jiPalaces) {
      for (final m in (palaceToMountains[palace] ?? [])) {
        if (!excludedMountains.contains(m)) jiMountains.add(m);
      }
    }
    if (jiMountains.isEmpty) return [];

    // Step 4: 凶方
    if (debugEnabled) {
      print(
        '[择吉] $yearGz $monthGz $dayGz $hourGz | 日干=$dayGan 克${wuXingOvercome[ganElement[dayGan] ?? ''] ?? '?'}剔除${excludedMountains.length}山 | 吉山=${jiMountains.length}',
      );
    }
    final yearZiBai = _computeZiBaiGrid(
      lunar.getYearNineStar().getIndex() + 1,
      true,
    );
    final monthZiBai = _computeZiBaiGrid(
      lunar.getMonthNineStar().getIndex() + 1,
      true,
    );
    final dayZiBai = _computeDayZiBaiGrid(lunar, solar);
    final allNianMing = List<Map<String, String>>.from(nianMingList);
    // 加入选择时间的年柱
    if (yearGz.length >= 2) {
      final yg = yearGz[0];
      final yz = yearGz[yearGz.length - 1];
      if (!allNianMing.any((nm) => nm['gan'] == yg && nm['zhi'] == yz)) {
        allNianMing.add({'gan': yg, 'zhi': yz});
      }
    }
    // 加入选择时间的月柱
    if (monthGz.length >= 2) {
      final mg = monthGz[0];
      final mz = monthGz[monthGz.length - 1];
      if (!allNianMing.any((nm) => nm['gan'] == mg && nm['zhi'] == mz)) {
        allNianMing.add({'gan': mg, 'zhi': mz});
      }
    }
    final xiongRanges = XiongFangCalculator.calculate(
      yearZhi: yearZhi,
      yearGanzhi: yearGz,
      yearDiaotiGanzhi: _runDiaotiFirstRound(yearGz, true),
      monthDiaotiGanzhi: _runDiaotiFirstRound(monthGz, true),
      yearZiBai: yearZiBai,
      monthZiBai: monthZiBai,
      dayZiBai: dayZiBai,
      nianMingList: allNianMing,
      enableTaiSui: enableTaiSui,
      enableNianPo: enableNianPo,
      enableTianGuanFu: enableTianGuanFu,
      enableDiGuanFu: enableDiGuanFu,
      enableWuJiDuTian: enableWuJiDuTian,
      enableDiaotiTaiSuiNianPo: enableDiaotiTaiSuiNianPo,
      enableDiaotiGuanFu: enableDiaotiGuanFu,
      enableZiBaiWuHuang: enableZiBaiWuHuang,
      enableMonthBingDing: enableMonthBingDing,
      enableYearBingDing: enableYearBingDing,
      enableMonthWuJiDuTian: enableMonthWuJiDuTian,
      enableWuZiSha: enableWuZiSha,
      enableChongYouSha: enableChongYouSha,
      enableDiaotiChongNianMing: enableDiaotiChongNianMing,
      enableYinFu: enableYinFu,
      enableLiShi: enableLiShi,
      enableTianJinShen: enableTianJinShen,
      enableDiJinShen: enableDiJinShen,
      enableSanSha: enableSanSha,
    );
    if (enableLuoJiSunSameMountain) {
      final mountain = luoJiSunSameHorizonMountain(planetResult.azimuths);
      if (mountain != null) {
        xiongRanges.add(mountainToDegreeRange(mountain));
        if (debugEnabled) {
          print('[凶方] 地平静盘 罗、计、太阳同${mountain}山');
        }
      }
    }
    final mergedXiongRanges = mergeDegreeRanges(xiongRanges);
    if (debugEnabled) {
      print('[择吉] Step4 凶方区间=${mergedXiongRanges.length}');
    }
    for (final r in mergedXiongRanges) {
      final m1 = degreeToMountain(r[0]);
      final m2 = degreeToMountain(r[1]);
      if (debugEnabled) {
        print(
          '[择吉]   凶方 ${r[0].toStringAsFixed(1)}°${m1}山 ~ ${r[1].toStringAsFixed(1)}°${m2}山',
        );
      }
    }

    // Step 5-6: 可选限制为太阳本山、对照山及三合山；关闭时使用全部吊替吉山
    final sunLon = _normalizeDeg(planetResult.longitudes[0]);
    final sunChart = toChartDeg(sunLon);
    final candidateDegrees = buildTianXingCandidateDegrees(
      sunChartDegree: sunChart,
      jiMountains: jiMountains,
      enableSunSanHeOpposite: enableTianXingSanHeOpposite,
    );
    if (debugEnabled) {
      print(
        '[择吉] Step5-6 天星日三合对照=${enableTianXingSanHeOpposite ? '开启' : '关闭'} | 太阳盘面=${sunChart.toStringAsFixed(1)}° ${degreeToMountain(sunChart)}山 | 候选: ${candidateDegrees.map((d) => '${d.toStringAsFixed(0)}°${degreeToMountain(d)}').toList()}',
      );
    }

    // Step 7: 剔除凶方（全部使用盘面度数，与天星择日悬浮显示一致）
    final surviving = <double>[];
    final rejectedReasons = <String>[];
    for (final deg in candidateDegrees) {
      if (isDegreeInRanges(deg, mergedXiongRanges)) {
        rejectedReasons.add('${deg.toStringAsFixed(1)}°(盘面)=凶区');
        continue;
      }
      final m = degreeToMountain(deg);
      if (!jiMountains.contains(m)) {
        rejectedReasons.add('${deg.toStringAsFixed(1)}°(盘面${m}山)=不在吉山');
        continue;
      }
      surviving.add(deg);
    }
    if (debugEnabled) {
      print(
        '[择吉] Step7 保留=${surviving.map((d) => '${d.toStringAsFixed(0)}°${degreeToMountain(d)}').toList()} (剔除: $rejectedReasons)',
      );
    }
    if (surviving.isEmpty) return [];

    // Step 8: 吉星匹配（全部盘面度数，直接比山）
    final jiStars = _getAuspiciousBodies();
    final xiongStars = _getInauspiciousBodies();
    if (debugEnabled) {
      print('[择吉] Step8 吉星=${jiStars.toList()}');
      print('[择吉] Step8 凶星=${xiongStars.toList()}');
    }
    if (jiStars.isEmpty) return [];

    final planetPositions = <String, double>{};
    final planetAzimuths = <String, double>{};
    final bodyYaoStars = _getBodyYaoStars();
    for (final body in _bodyToPlanet.keys) {
      final idx = _bodyToPlanet[body];
      if (idx == null || idx >= planetResult.longitudes.length) continue;
      planetPositions[body] = _normalizeDeg(planetResult.longitudes[idx]);
    }
    for (final body in _bodyToPlanet.keys) {
      final idx = _bodyToPlanet[body];
      if (idx == null || idx >= planetResult.azimuths.length) continue;
      planetAzimuths[body] = _normalizeDeg(planetResult.azimuths[idx]);
    }
    final ascDeg = _normalizeDeg(planetResult.ascendant);

    final found = <ZejiResult>[];

    for (final deg in surviving) {
      final targetMountain = degreeToMountain(deg);
      final eclipticBadHits = <String>[];
      final horizonBadHits = <String>[];
      final eclipticHits = <String>[];
      final horizonHits = <String>[];

      for (final e in planetPositions.entries) {
        if (!xiongStars.contains(e.key)) continue;
        final planetChart = toChartDeg(e.value);
        if (_withinTolerance(planetChart, deg, 3.0)) {
          eclipticBadHits.add('${e.key}@${planetChart.toStringAsFixed(1)}°');
        }
      }
      for (final e in planetAzimuths.entries) {
        if (!xiongStars.contains(e.key)) continue;
        if (_withinTolerance(e.value, deg, 3.0)) {
          horizonBadHits.add('${e.key}@${e.value.toStringAsFixed(1)}°');
        }
      }

      if (eclipticBadHits.isNotEmpty || horizonBadHits.isNotEmpty) {
        if (debugEnabled) {
          print(
            '[择吉] Step8 剔除 $deg°${targetMountain}山：凶神逼近'
            '${eclipticBadHits.isNotEmpty ? ' 静盘=${eclipticBadHits.join(",")}' : ''}'
            '${horizonBadHits.isNotEmpty ? ' 动盘=${horizonBadHits.join(",")}' : ''}',
          );
        }
        continue;
      }

      for (final e in planetPositions.entries) {
        if (!jiStars.contains(e.key)) continue;
        final planetChart = toChartDeg(e.value);
        if (degreeToMountain(planetChart) == targetMountain) {
          eclipticHits.add(e.key);
        }
      }
      for (final e in planetAzimuths.entries) {
        if (!jiStars.contains(e.key)) continue;
        if (degreeToMountain(e.value) == targetMountain) {
          horizonHits.add(e.key);
        }
      }

      if (eclipticHits.isNotEmpty) {
        found.add(
          ZejiResult(
            time: baziDt,
            clockTime: clockTime,
            degree: deg,
            mountain: targetMountain,
            matchedStars: eclipticHits,
            direction: '黄道静盘',
            xiongRanges: mergedXiongRanges,
            yearDiaotiGanzhi: yearDiaotiGanzhi,
            monthDiaotiGanzhi: monthDiaotiGanzhi,
            dayDiaotiGanzhi: dayDiaotiGanzhi,
            hourDiaotiGanzhi: hourDiaotiGanzhi,
            yearTiGanzhi: yearTiGanzhi,
            monthTiGanzhi: monthTiGanzhi,
            dayTiGanzhi: dayTiGanzhi,
            hourTiGanzhi: hourTiGanzhi,
            lunarMonth: lunar.getMonth(),
            yearGanzhi: yearGz,
            monthGanzhi: monthGz,
            dayGanzhi: dayGz,
            hourGanzhi: hourGz,
            planetLongitudes: planetPositions,
            planetAzimuths: planetAzimuths,
            ascDegree: ascDeg,
            hitYaoStars: {
              for (final body in eclipticHits)
                if (bodyYaoStars[body] != null) body: bodyYaoStars[body]!,
            },
          ),
        );
      }
      if (horizonHits.isNotEmpty) {
        found.add(
          ZejiResult(
            time: baziDt,
            clockTime: clockTime,
            degree: deg,
            mountain: targetMountain,
            matchedStars: horizonHits,
            direction: '地平动盘',
            xiongRanges: mergedXiongRanges,
            yearDiaotiGanzhi: yearDiaotiGanzhi,
            monthDiaotiGanzhi: monthDiaotiGanzhi,
            dayDiaotiGanzhi: dayDiaotiGanzhi,
            hourDiaotiGanzhi: hourDiaotiGanzhi,
            yearTiGanzhi: yearTiGanzhi,
            monthTiGanzhi: monthTiGanzhi,
            dayTiGanzhi: dayTiGanzhi,
            hourTiGanzhi: hourTiGanzhi,
            lunarMonth: lunar.getMonth(),
            yearGanzhi: yearGz,
            monthGanzhi: monthGz,
            dayGanzhi: dayGz,
            hourGanzhi: hourGz,
            planetLongitudes: planetPositions,
            planetAzimuths: planetAzimuths,
            ascDegree: ascDeg,
            hitYaoStars: {
              for (final body in horizonHits)
                if (bodyYaoStars[body] != null) body: bodyYaoStars[body]!,
            },
          ),
        );
      }
    }

    if (found.isNotEmpty && debugEnabled) {
      for (final r in found) {
        print(
          '[择吉] Step8 命中! ${r.direction} ${r.matchedStars.join(",")}→${r.degree.toStringAsFixed(1)}° ${r.mountain}山',
        );
      }
    }
    return found;
  }

  // ---- Helpers ----

  // 顺序索引 palace→grid: grid[0]=坎宫 ... grid[8]=离宫

  List<String> _runDiaoti(String ganzhi, bool isYangDun) {
    final sourceGrid = DiaotiUtils.generateGrid(ganzhi, isYangDun, diaotiZaNum);
    final grid = List<String>.filled(9, '');
    for (int i = 0; i < sourceGrid.length && i < 9; i++) {
      final palaceItems = sourceGrid[i];
      if (palaceItems.isEmpty) continue;
      grid[i] = palaceItems
          .map((item) => item.split(' ').first)
          .where((item) => item.isNotEmpty)
          .join('、');
    }
    return grid;
  }

  List<String> _runDiaotiFirstRound(String ganzhi, bool isYangDun) {
    final sourceGrid = DiaotiUtils.generateGrid(ganzhi, isYangDun, 1);
    final grid = List<String>.filled(9, '');
    for (int i = 0; i < sourceGrid.length && i < 9; i++) {
      final palaceItems = sourceGrid[i];
      if (palaceItems.isEmpty) continue;
      grid[i] = palaceItems.first.split(' ').first;
    }
    return grid;
  }

  List<String> _runTi(
    List<String> diaotiGrid,
    String diaotiCenterGanzhi,
    bool isYangDun,
  ) {
    return buildTiGanzhiGrid(
      diaotiGrid,
      diaotiCenterGanzhi,
      isYangDun,
      diaotiZaNum,
    );
  }

  static List<int> _computeZiBaiGrid(int centerNum, bool isShun) {
    // 标准洛书飞行路径 (紫白九星)
    final order = isShun
        ? const [5, 9, 6, 7, 2, 8, 3, 4, 1]
        : const [5, 1, 4, 3, 8, 2, 7, 6, 9];
    final result = List.filled(9, 0);
    for (int i = 0; i < 9; i++) {
      int palace = order[i];
      result[palace - 1] = ((centerNum - 1 + i) % 9) + 1;
    }
    return result;
  }

  List<int> _computeDayZiBaiGrid(Lunar lunar, Solar solar) {
    final epoch = DateTime(1744, 1, 29);
    final target = DateTime(solar.getYear(), solar.getMonth(), solar.getDay());
    final delta = target.difference(epoch).inDays;
    const cycle = [1, 9, 8, 7, 6, 5, 4, 3, 2];
    return _computeZiBaiGrid(cycle[delta % 9], _isZiBaiShun(lunar, solar));
  }

  static bool _isZiBaiShun(Lunar lunar, Solar solar) {
    final jieQi = lunar.getJieQiTable();
    final dongZhi = jieQi['冬至'] ?? jieQi['DONG_ZHI'];
    final xiaZhi = jieQi['夏至'];
    if (dongZhi == null || xiaZhi == null) return true;
    return solar.toYmd().compareTo(dongZhi.toYmd()) >= 0 &&
        solar.toYmd().compareTo(xiaZhi.toYmd()) < 0;
  }

  Set<String> _getAuspiciousBodies() {
    final bodies = <String>{};
    for (final nm in nianMingList) {
      final ganzhi = '${nm['gan'] ?? ''}${nm['zhi'] ?? ''}';
      final entry = tianXingData['${ganzhi}化曜'];
      if (entry == null) continue;
      for (final star in (entry['main_stars'] as List? ?? [])) {
        if (star is Map) {
          final body = star['celestial_body']?.toString() ?? '';
          final yaoStars = (star['yao_stars'] as List? ?? const []);
          if (_bodyToPlanet.containsKey(body) && yaoStars.isNotEmpty) {
            bodies.add(body);
          }
        }
      }
    }
    return bodies;
  }

  Set<String> _getInauspiciousBodies() {
    final seenBodies = <String>{};
    final auspiciousBodies = <String>{};
    for (final nm in nianMingList) {
      final ganzhi = '${nm['gan'] ?? ''}${nm['zhi'] ?? ''}';
      final entry = tianXingData['${ganzhi}化曜'];
      if (entry == null) continue;
      for (final star in (entry['main_stars'] as List? ?? [])) {
        if (star is Map) {
          final body = star['celestial_body']?.toString() ?? '';
          if (!_bodyToPlanet.containsKey(body)) continue;
          seenBodies.add(body);
          final yaoStars = (star['yao_stars'] as List? ?? const []);
          if (yaoStars.isNotEmpty) {
            auspiciousBodies.add(body);
          }
        }
      }
    }
    return seenBodies.difference(auspiciousBodies);
  }

  Map<String, List<String>> _getBodyYaoStars() {
    final result = <String, List<String>>{};
    for (final nm in nianMingList) {
      final ganzhi = '${nm['gan'] ?? ''}${nm['zhi'] ?? ''}';
      final entry = tianXingData['${ganzhi}化曜'];
      if (entry == null) continue;
      for (final star in (entry['main_stars'] as List? ?? [])) {
        if (star is Map) {
          final body = star['celestial_body']?.toString() ?? '';
          final yaoStars = (star['yao_stars'] as List? ?? const [])
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList();
          if (body.isNotEmpty && yaoStars.isNotEmpty) {
            result.putIfAbsent(body, () => <String>[]).addAll(yaoStars);
          }
        }
      }
    }
    for (final e in result.entries) {
      e.value.toSet().forEach((_) {});
      result[e.key] = e.value.toSet().toList();
    }
    return result;
  }

  /// 判断日遁阴阳: 冬至到夏至前为阳遁(顺飞), 否则阴遁
  static bool _isDayYangDun(Lunar lunar, Solar solar) {
    final jieQi = lunar.getJieQiTable();
    final dongZhi = jieQi['冬至'] ?? jieQi['DONG_ZHI'];
    final xiaZhi = jieQi['夏至'];
    if (dongZhi == null || xiaZhi == null) return true;
    return solar.toYmd().compareTo(dongZhi.toYmd()) >= 0 &&
        solar.toYmd().compareTo(xiaZhi.toYmd()) < 0;
  }

  static double _normalizeDeg(double deg) => ((deg % 360) + 360) % 360;

  static bool _withinTolerance(double a, double b, double tolerance) {
    double diff = (a - b).abs();
    if (diff > 180) diff = 360 - diff;
    return diff <= tolerance;
  }
}
