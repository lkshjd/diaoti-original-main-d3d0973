/// 凶方禁区计算器
///
/// 综合年柱、吊替、紫白、年命相冲等规则，
/// 计算出该时刻所有不可用的方位度数区间。
library xiong_fang_calculator;

import 'twentyfour_mountains.dart';

const Set<String> yearsWithoutWuJiDuTian = {
  '甲子',
  '辛巳',
  '壬午',
  '庚寅',
  '癸巳',
  '甲午',
  '辛亥',
  '壬子',
  '庚申',
  '癸亥',
};

bool hasWuJiDuTianForYear(String yearGanzhi) =>
    !yearsWithoutWuJiDuTian.contains(yearGanzhi);

class XiongFangCalculator {
  static bool debugEnabled = false;

  static List<String> _splitDiaotiCell(String cell) =>
      cell.split('、').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  static List<String> buildDayWuHuangSummaries(List<int> dayZiBai) {
    const palaceNames = {
      1: '坎',
      2: '坤',
      3: '震',
      4: '巽',
      6: '乾',
      7: '兑',
      8: '艮',
      9: '离',
    };
    const palaceToDisplayIndex = {
      4: 0,
      9: 1,
      2: 2,
      3: 3,
      5: 4,
      7: 5,
      8: 6,
      1: 7,
      6: 8,
    };
    final summaries = <String>[];
    for (final palace in const [1, 2, 3, 4, 6, 7, 8, 9]) {
      final index = palaceToDisplayIndex[palace]!;
      if (index < dayZiBai.length && dayZiBai[index] == 5) {
        summaries.add('日五黄：${palaceNames[palace]}宫');
      }
    }
    return summaries;
  }

  static List<String> buildEnabledRuleSummaries({
    required String yearZhi,
    required String yearGanzhi,
    required List<String> yearDiaotiGanzhi,
    required List<String> monthDiaotiGanzhi,
    required List<int> yearZiBai,
    required List<int> monthZiBai,
    required List<int> dayZiBai,
    required List<Map<String, String>> nianMingList,
    bool enableTaiSui = true,
    bool enableNianPo = true,
    bool enableTianGuanFu = true,
    bool enableDiGuanFu = true,
    bool enableWuJiDuTian = true,
    bool enableDiaotiTaiSuiNianPo = true,
    bool enableDiaotiGuanFu = true,
    bool enableZiBaiWuHuang = true,
    bool enableMonthBingDing = true,
    bool enableYearBingDing = true,
    bool enableMonthWuJiDuTian = true,
    bool enableWuZiSha = true,
    bool enableChongYouSha = true,
    bool enableDiaotiChongNianMing = true,
    bool enableYinFu = true,
    bool enableLiShi = false,
    bool enableTianJinShen = false,
    bool enableDiJinShen = false,
    bool enableSanSha = false,
  }) {
    const pn = {1: '坎', 2: '坤', 3: '震', 4: '巽', 6: '乾', 7: '兑', 8: '艮', 9: '离'};
    const p2d = {4: 0, 9: 1, 2: 2, 3: 3, 5: 4, 7: 5, 8: 6, 1: 7, 6: 8};
    int toIdx(int p) => p2d[p] ?? (p - 1);
    String ps(int p) => pn[p] ?? '$p';
    String palaceSummary(int palace, String ganzhi, [String? prefix]) =>
        '${prefix == null ? '' : '$prefix '} $ganzhi 落${ps(palace)}宫'.trim();

    const diJinShenGanzhi = {
      '甲子',
      '乙丑',
      '壬申',
      '癸酉',
      '庚辰',
      '辛巳',
      '甲午',
      '乙未',
      '壬寅',
      '癸卯',
      '庚戌',
      '辛亥',
    };
    const sanShaMap = {
      '子': {'巳', '午', '未'},
      '丑': {'寅', '卯', '辰'},
      '寅': {'亥', '子', '丑'},
      '卯': {'申', '酉', '戌'},
      '辰': {'巳', '午', '未'},
      '巳': {'寅', '卯', '辰'},
      '午': {'亥', '子', '丑'},
      '未': {'申', '酉', '戌'},
      '申': {'巳', '午', '未'},
      '酉': {'寅', '卯', '辰'},
      '戌': {'亥', '子', '丑'},
      '亥': {'申', '酉', '戌'},
    };
    const zhengYinFuMap = {
      '甲': ['丑', '艮', '寅', '辰', '巽', '巳'],
      '己': ['丑', '艮', '寅', '辰', '巽', '巳'],
      '乙': ['庚', '酉', '辛', '戌', '乾', '亥'],
      '庚': ['庚', '酉', '辛', '戌', '乾', '亥'],
      '丙': ['壬', '子', '癸'],
      '辛': ['壬', '子', '癸'],
      '丁': ['甲', '卯', '乙', '丙', '午', '丁'],
      '壬': ['甲', '卯', '乙', '丙', '午', '丁'],
      '戊': ['未', '坤', '申'],
      '癸': ['未', '坤', '申'],
    };
    const liShiMap = {
      '亥': '寅',
      '子': '寅',
      '丑': '寅',
      '寅': '申',
      '卯': '申',
      '辰': '申',
      '巳': '亥',
      '午': '亥',
      '未': '亥',
      '申': '巳',
      '酉': '巳',
      '戌': '巳',
    };
    const wujiMap = {
      '甲': ['辰', '巳'],
      '己': ['辰', '巳'],
      '乙': ['寅', '卯', '子', '丑'],
      '庚': ['寅', '卯', '子', '丑'],
      '丙': ['戌', '亥'],
      '辛': ['戌', '亥'],
      '丁': ['申', '酉'],
      '壬': ['申', '酉'],
      '戊': ['午', '未'],
      '癸': ['午', '未'],
    };

    final summaries = <String>[];
    final yearGan = yearGanzhi.isNotEmpty ? yearGanzhi[0] : '';

    if (enableTaiSui) summaries.add('太岁：${taiSuiMountain(yearZhi)}山');
    if (enableNianPo) summaries.add('年破：${nianPoMountain(yearZhi)}山');
    if (enableTianGuanFu) summaries.add('天官符：${tianGuanFuMountain(yearZhi)}山');
    if (enableDiGuanFu) summaries.add('地官符：${diGuanFuMountain(yearZhi)}山');
    if (enableWuJiDuTian && hasWuJiDuTianForYear(yearGanzhi)) {
      final mts = wujiMap[yearGan] ?? const <String>[];
      if (mts.isNotEmpty) summaries.add('戊己都天：${mts.join('、')}山');
    }
    if (enableYinFu) {
      final mts = zhengYinFuMap[yearGan] ?? const <String>[];
      if (mts.isNotEmpty) summaries.add('阴府：${mts.join('、')}山');
    }
    if (enableLiShi) {
      final mt = liShiMap[yearZhi] ?? '';
      if (mt.isNotEmpty) summaries.add('力士：$mt山');
    }
    if (enableSanSha) {
      final mts = sanShaMap[yearZhi] ?? const <String>{};
      if (mts.isNotEmpty) summaries.add('三煞：${mts.join('、')}山');
    }

    void addDiaotiSummary(String title, Set<String> checkZhis) {
      if (checkZhis.isEmpty) return;
      final hits = <String>[];
      void checkDiaoti(List<String> diaotiGanzhi, String label) {
        for (int palace = 1; palace <= 9; palace++) {
          if (palace == 5) continue;
          final idx = toIdx(palace);
          if (idx >= diaotiGanzhi.length) continue;
          for (final ganzhi in _splitDiaotiCell(diaotiGanzhi[idx])) {
            if (ganzhi.length < 2) continue;
            final zhi = ganzhi[ganzhi.length - 1];
            if (checkZhis.contains(zhi)) {
              hits.add(palaceSummary(palace, ganzhi, label));
            }
          }
        }
      }

      checkDiaoti(yearDiaotiGanzhi, '年吊替');
      checkDiaoti(monthDiaotiGanzhi, '月吊替');
      if (hits.isNotEmpty) summaries.add('$title：${hits.join('；')}');
    }

    if (enableDiaotiTaiSuiNianPo) {
      addDiaotiSummary('吊替太岁/年破', <String>{
        if (enableTaiSui) taiSuiMountain(yearZhi),
        if (enableNianPo) nianPoMountain(yearZhi),
      });
    }
    if (enableDiaotiGuanFu) {
      addDiaotiSummary('吊替官符', <String>{
        if (enableTianGuanFu) tianGuanFuMountain(yearZhi),
        if (enableDiGuanFu) diGuanFuMountain(yearZhi),
      });
    }

    if (enableZiBaiWuHuang) {
      final hits = <String>[];
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        final y5 = (idx < yearZiBai.length) ? yearZiBai[idx] : 0;
        final m5 = (idx < monthZiBai.length) ? monthZiBai[idx] : 0;
        final d5 = (idx < dayZiBai.length) ? dayZiBai[idx] : 0;
        if (y5 == 5 || m5 == 5 || d5 == 5) {
          final src = [
            if (y5 == 5) '年',
            if (m5 == 5) '月',
            if (d5 == 5) '日',
          ].join('/');
          hits.add('${ps(palace)}宫($src)');
        }
      }
      if (hits.isNotEmpty) summaries.add('紫白五黄：${hits.join('；')}');
    }

    void collectByGanzhi(
      bool enabled,
      List<String> diaotiGanzhi,
      String label,
      bool Function(String gz) predicate,
      String summaryLabel,
    ) {
      if (!enabled) return;
      final hits = <String>[];
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx >= diaotiGanzhi.length) continue;
        for (final ganzhi in _splitDiaotiCell(diaotiGanzhi[idx])) {
          if (predicate(ganzhi)) hits.add(palaceSummary(palace, ganzhi, label));
        }
      }
      if (hits.isNotEmpty) summaries.add('$summaryLabel：${hits.join('；')}');
    }

    collectByGanzhi(
      enableMonthBingDing,
      monthDiaotiGanzhi,
      '月吊替',
      (gz) => gz.isNotEmpty && (gz[0] == '丙' || gz[0] == '丁'),
      '月丙丁独火',
    );
    collectByGanzhi(
      enableYearBingDing,
      yearDiaotiGanzhi,
      '年吊替',
      (gz) => gz.isNotEmpty && (gz[0] == '丙' || gz[0] == '丁'),
      '年丙丁独火',
    );
    collectByGanzhi(
      enableTianJinShen,
      yearDiaotiGanzhi,
      '年吊替',
      (gz) => gz.isNotEmpty && (gz[0] == '庚' || gz[0] == '辛'),
      '天金神',
    );
    collectByGanzhi(
      enableDiJinShen,
      monthDiaotiGanzhi,
      '月吊替',
      (gz) => diJinShenGanzhi.contains(gz),
      '地金神',
    );
    collectByGanzhi(
      enableMonthWuJiDuTian,
      monthDiaotiGanzhi,
      '月吊替',
      (gz) => gz.isNotEmpty && (gz[0] == '戊' || gz[0] == '己'),
      '月戊己都天',
    );

    final wuziInfo = _findWuziPalaceInfo(yearGanzhi);
    if (wuziInfo != null && wuziInfo.palaceNum > 0 && wuziInfo.palaceNum != 5) {
      if (enableWuZiSha) summaries.add('戊子煞：${ps(wuziInfo.palaceNum)}宫');
      if (enableChongYouSha) {
        const order = ['艮', '震', '巽', '离', '坤', '兑', '乾', '坎'];
        const guaToNum = {
          '坎': 1,
          '坤': 2,
          '震': 3,
          '巽': 4,
          '乾': 6,
          '兑': 7,
          '艮': 8,
          '离': 9,
        };
        final chongyouIdx = (wuziInfo.orderIdx + 4) % 8;
        final chongyouPalace = guaToNum[order[chongyouIdx]] ?? -1;
        if (chongyouPalace > 0 && chongyouPalace != 5)
          summaries.add('重游煞：${ps(chongyouPalace)}宫');
      }
    }

    if (enableDiaotiChongNianMing) {
      final hits = <String>[];
      for (final nianMing in nianMingList) {
        final nmGanzhi = '${nianMing['gan'] ?? ''}${nianMing['zhi'] ?? ''}';
        if (nmGanzhi.length < 2) continue;
        void checkChong(List<String> diaotiGanzhi, String label) {
          for (int palace = 1; palace <= 9; palace++) {
            if (palace == 5) continue;
            final idx = toIdx(palace);
            if (idx >= diaotiGanzhi.length) continue;
            for (final ganzhi in _splitDiaotiCell(diaotiGanzhi[idx])) {
              if (isGanZhiChong(ganzhi, nmGanzhi)) {
                hits.add('$label $ganzhi 冲$nmGanzhi 落${ps(palace)}宫');
              }
            }
          }
        }

        checkChong(yearDiaotiGanzhi, '年吊替');
        checkChong(monthDiaotiGanzhi, '月吊替');
      }
      if (hits.isNotEmpty) summaries.add('吊替冲年命：${hits.join('；')}');
    }

    return summaries;
  }

  /// 计算凶方区间集
  ///
  /// [yearZhi] 年柱地支
  /// [yearDiaotiGanzhi] 年柱吊替后的9个干支（按宫索引0-8）
  /// [monthDiaotiGanzhi] 月柱吊替后的9个干支（按宫索引0-8）
  /// [yearZiBai] 年紫白9宫分布（索引0-8为宫号-1对应的数字）
  /// [monthZiBai] 月紫白9宫分布
  /// [dayZiBai] 日紫白9宫分布
  /// [nianMingList] 年命组干支列表（含当前年柱）
  static List<List<double>> calculate({
    required String yearZhi,
    required String yearGanzhi,
    required List<String> yearDiaotiGanzhi,
    required List<String> monthDiaotiGanzhi,
    required List<int> yearZiBai,
    required List<int> monthZiBai,
    required List<int> dayZiBai,
    required List<Map<String, String>> nianMingList,
    bool enableTaiSui = true,
    bool enableNianPo = true,
    bool enableTianGuanFu = true,
    bool enableDiGuanFu = true,
    bool enableWuJiDuTian = true,
    bool enableDiaotiTaiSuiNianPo = true,
    bool enableDiaotiGuanFu = true,
    bool enableZiBaiWuHuang = true,
    bool enableMonthBingDing = true,
    bool enableYearBingDing = true,
    bool enableMonthWuJiDuTian = true,
    bool enableWuZiSha = true,
    bool enableChongYouSha = true,
    bool enableDiaotiChongNianMing = true,
    bool enableYinFu = true,
    bool enableLiShi = false,
    bool enableTianJinShen = false,
    bool enableDiJinShen = false,
    bool enableSanSha = false,
  }) {
    final ranges = <List<double>>[];
    const pn = {1: '坎', 2: '坤', 3: '震', 4: '巽', 6: '乾', 7: '兑', 8: '艮', 9: '离'};
    // palace → display position (与 _lbl 顺序一致)
    const p2d = {4: 0, 9: 1, 2: 2, 3: 3, 5: 4, 7: 5, 8: 6, 1: 7, 6: 8};
    int toIdx(int p) => p2d[p] ?? (p - 1);
    String ps(int p) => pn[p] ?? '$p';
    const diJinShenGanzhi = {
      '甲子',
      '乙丑',
      '壬申',
      '癸酉',
      '庚辰',
      '辛巳',
      '甲午',
      '乙未',
      '壬寅',
      '癸卯',
      '庚戌',
      '辛亥',
    };
    const sanShaMap = {
      '子': {'巳', '午', '未'},
      '丑': {'寅', '卯', '辰'},
      '寅': {'亥', '子', '丑'},
      '卯': {'申', '酉', '戌'},
      '辰': {'巳', '午', '未'},
      '巳': {'寅', '卯', '辰'},
      '午': {'亥', '子', '丑'},
      '未': {'申', '酉', '戌'},
      '申': {'巳', '午', '未'},
      '酉': {'寅', '卯', '辰'},
      '戌': {'亥', '子', '丑'},
      '亥': {'申', '酉', '戌'},
    };
    const zhengYinFuMap = {
      '甲': ['丑', '艮', '寅', '辰', '巽', '巳'],
      '己': ['丑', '艮', '寅', '辰', '巽', '巳'],
      '乙': ['庚', '酉', '辛', '戌', '乾', '亥'],
      '庚': ['庚', '酉', '辛', '戌', '乾', '亥'],
      '丙': ['壬', '子', '癸'],
      '辛': ['壬', '子', '癸'],
      '丁': ['甲', '卯', '乙', '丙', '午', '丁'],
      '壬': ['甲', '卯', '乙', '丙', '午', '丁'],
      '戊': ['未', '坤', '申'],
      '癸': ['未', '坤', '申'],
    };
    const liShiMap = {
      '亥': '寅',
      '子': '寅',
      '丑': '寅',
      '寅': '申',
      '卯': '申',
      '辰': '申',
      '巳': '亥',
      '午': '亥',
      '未': '亥',
      '申': '巳',
      '酉': '巳',
      '戌': '巳',
    };
    // ---- 1. 年柱地支直接定凶山 ----
    void addDirect(String label, String mountain) {
      if (mountain.isEmpty) return;
      final r = mountainToDegreeRange(mountain);
      if (r[0] < 0) return;
      ranges.add(r);
      if (debugEnabled)
        print(
          '[凶方] $label $mountain山 ${r[0].toStringAsFixed(1)}~${r[1].toStringAsFixed(1)}°',
        );
    }

    if (enableTaiSui) addDirect('太岁', taiSuiMountain(yearZhi));
    if (enableNianPo) addDirect('年破', nianPoMountain(yearZhi));
    if (enableTianGuanFu) addDirect('天官符', tianGuanFuMountain(yearZhi));
    if (enableDiGuanFu) addDirect('地官符', diGuanFuMountain(yearZhi));

    // ---- 2. 戊己都天煞: 年干定山 ----
    const wujiMap = {
      '甲': ['辰', '巳'],
      '己': ['辰', '巳'],
      '乙': ['寅', '卯', '子', '丑'],
      '庚': ['寅', '卯', '子', '丑'],
      '丙': ['戌', '亥'],
      '辛': ['戌', '亥'],
      '丁': ['申', '酉'],
      '壬': ['申', '酉'],
      '戊': ['午', '未'],
      '癸': ['午', '未'],
    };
    final yearGan = yearGanzhi.isNotEmpty ? yearGanzhi[0] : '';
    final wujiMountains = wujiMap[yearGan] ?? <String>[];
    if (enableWuJiDuTian && hasWuJiDuTianForYear(yearGanzhi)) {
      for (final m in wujiMountains) {
        addDirect('戊己都天', m);
      }
    }
    if (enableYinFu) {
      for (final mountain in (zhengYinFuMap[yearGan] ?? const <String>[])) {
        addDirect('阴府', mountain);
      }
    }
    if (enableLiShi) {
      addDirect('力士', liShiMap[yearZhi] ?? '');
    }
    // ---- 2. 年月吊替后，年破/太岁与官符所落宫位 ----
    void checkDiaoti(
      List<String> diaotiGanzhi,
      Set<String> checkZhis,
      String groupLabel,
    ) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx >= diaotiGanzhi.length) continue;
        final ganzhis = _splitDiaotiCell(diaotiGanzhi[idx]);
        for (final ganzhi in ganzhis) {
          if (ganzhi.length < 2) continue;
          final zhi = ganzhi[ganzhi.length - 1];
          if (checkZhis.contains(zhi)) {
            ranges.addAll(palaceToDegreeRanges(palace));
            final lbl = identical(diaotiGanzhi, yearDiaotiGanzhi)
                ? '年吊替'
                : '月吊替';
            if (debugEnabled)
              print(
                '[凶方] $groupLabel $lbl $ganzhi 地支$zhi落${ps(palace)}宫($palace)',
              );
          }
        }
      }
    }

    void checkDiaotiGroup(bool enabled, Set<String> checkZhis, String label) {
      if (!enabled || checkZhis.isEmpty) return;
      checkDiaoti(yearDiaotiGanzhi, checkZhis, label);
      checkDiaoti(monthDiaotiGanzhi, checkZhis, label);
    }

    checkDiaotiGroup(enableDiaotiTaiSuiNianPo, <String>{
      if (enableTaiSui) taiSuiMountain(yearZhi),
      if (enableNianPo) nianPoMountain(yearZhi),
    }, '太岁/年破');
    checkDiaotiGroup(enableDiaotiGuanFu, <String>{
      if (enableTianGuanFu) tianGuanFuMountain(yearZhi),
      if (enableDiGuanFu) diGuanFuMountain(yearZhi),
    }, '官符');

    // ---- 3. 紫白五黄所落宫位 ----
    if (enableZiBaiWuHuang) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        final y5 = (idx < yearZiBai.length) ? yearZiBai[idx] : 0;
        final m5 = (idx < monthZiBai.length) ? monthZiBai[idx] : 0;
        final d5 = (idx < dayZiBai.length) ? dayZiBai[idx] : 0;
        if (y5 == 5 || m5 == 5 || d5 == 5) {
          ranges.addAll(palaceToDegreeRanges(palace));
          final src = [
            if (y5 == 5) '年',
            if (m5 == 5) '月',
            if (d5 == 5) '日',
          ].join('/');
          if (debugEnabled) print('[凶方] 紫白五黄($src) 落${ps(palace)}宫($palace)');
        }
      }
    }

    // ---- 4. 月丙丁独火: 月柱吊替后天干为丙/丁的宫位 ----
    if (enableMonthBingDing) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx < monthDiaotiGanzhi.length) {
          for (final ganzhi in _splitDiaotiCell(monthDiaotiGanzhi[idx])) {
            if (ganzhi.isNotEmpty && (ganzhi[0] == '丙' || ganzhi[0] == '丁')) {
              ranges.addAll(palaceToDegreeRanges(palace));
              if (debugEnabled)
                print('[凶方] 丙丁独火 $ganzhi 落${ps(palace)}宫($palace)');
            }
          }
        }
      }
    }

    // ---- 4. 年丙丁独火: 年柱吊替后天干为丙/丁的宫位 ----
    if (enableYearBingDing) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx < yearDiaotiGanzhi.length) {
          for (final ganzhi in _splitDiaotiCell(yearDiaotiGanzhi[idx])) {
            if (ganzhi.isNotEmpty && (ganzhi[0] == '丙' || ganzhi[0] == '丁')) {
              ranges.addAll(palaceToDegreeRanges(palace));
              if (debugEnabled)
                print('[凶方] 年丙丁独火 $ganzhi 落${ps(palace)}宫($palace)');
            }
          }
        }
      }
    }
    // ---- 4a. 天金神: 只看年吊替，天干为庚/辛的宫位 ----
    if (enableTianJinShen) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx >= yearDiaotiGanzhi.length) continue;
        for (final ganzhi in _splitDiaotiCell(yearDiaotiGanzhi[idx])) {
          if (ganzhi.isNotEmpty && (ganzhi[0] == '庚' || ganzhi[0] == '辛')) {
            ranges.addAll(palaceToDegreeRanges(palace));
            if (debugEnabled)
              print('[凶方] 年吊替天金神 $ganzhi 落${ps(palace)}宫($palace)');
          }
        }
      }
    }
    // ---- 4aa. 地金神: 只看月吊替，干支属于纳音金列表的宫位 ----
    if (enableDiJinShen) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx >= monthDiaotiGanzhi.length) continue;
        for (final ganzhi in _splitDiaotiCell(monthDiaotiGanzhi[idx])) {
          if (diJinShenGanzhi.contains(ganzhi)) {
            ranges.addAll(palaceToDegreeRanges(palace));
            if (debugEnabled)
              print('[凶方] 月吊替地金神 $ganzhi 落${ps(palace)}宫($palace)');
          }
        }
      }
    }
    // ---- 4ab. 三煞: 按年支直接定二十四山凶方 ----
    if (enableSanSha) {
      final sanShaZhis = sanShaMap[yearZhi] ?? const <String>{};
      for (final mountain in sanShaZhis) {
        addDirect('三煞', mountain);
        if (debugEnabled) {
          final range = mountainToDegreeRange(mountain);
          print(
            '[凶方] 三煞 $mountain山 ${range[0].toStringAsFixed(1)}~${range[1].toStringAsFixed(1)}°',
          );
        }
      }
    }
    // ---- 4b. 月戊己都天: 月柱吊替后天干为戊/己的宫位 ----
    if (enableMonthWuJiDuTian) {
      for (int palace = 1; palace <= 9; palace++) {
        if (palace == 5) continue;
        final idx = toIdx(palace);
        if (idx < monthDiaotiGanzhi.length) {
          for (final ganzhi in _splitDiaotiCell(monthDiaotiGanzhi[idx])) {
            if (ganzhi.isNotEmpty && (ganzhi[0] == '戊' || ganzhi[0] == '己')) {
              ranges.addAll(palaceToDegreeRanges(palace));
              if (debugEnabled)
                print('[凶方] 月戊己都天 $ganzhi 落${ps(palace)}宫($palace)');
            }
          }
        }
      }
    }
    // ---- 5. 五虎遁戊子所落宫位 ----
    final wuziInfo = _findWuziPalaceInfo(yearGanzhi);
    if (wuziInfo != null &&
        wuziInfo.palaceNum > 0 &&
        wuziInfo.palaceNum != 5 &&
        (enableWuZiSha || enableChongYouSha)) {
      // 戊子煞
      if (enableWuZiSha) {
        ranges.addAll(palaceToDegreeRanges(wuziInfo.palaceNum));
        if (debugEnabled)
          print('[凶方] 戊子煞 落${ps(wuziInfo.palaceNum)}宫(${wuziInfo.palaceNum})');
      }
      // 重游煞: 戊子煞的对宫 (8宫循环中差4位)
      const order = ['艮', '震', '巽', '离', '坤', '兑', '乾', '坎'];
      const guaToNum = {
        '坎': 1,
        '坤': 2,
        '震': 3,
        '巽': 4,
        '乾': 6,
        '兑': 7,
        '艮': 8,
        '离': 9,
      };
      final chongyouIdx = (wuziInfo.orderIdx + 4) % 8;
      final chongyouPalace = guaToNum[order[chongyouIdx]] ?? -1;
      if (enableChongYouSha && chongyouPalace > 0 && chongyouPalace != 5) {
        ranges.addAll(palaceToDegreeRanges(chongyouPalace));
        if (debugEnabled)
          print('[凶方] 重游煞 落${ps(chongyouPalace)}宫($chongyouPalace)');
      }
    }
    // ---- 6. 吊替干支与年命组相冲 ----
    if (enableDiaotiChongNianMing) {
      for (final nianMing in nianMingList) {
        final nmGanzhi = '${nianMing['gan'] ?? ''}${nianMing['zhi'] ?? ''}';
        if (nmGanzhi.length < 2) continue;

        void checkChong(List<String> diaotiGanzhi) {
          for (int palace = 1; palace <= 9; palace++) {
            if (palace == 5) continue;
            final idx = toIdx(palace);
            if (idx >= diaotiGanzhi.length) continue;
            for (final ganzhi in _splitDiaotiCell(diaotiGanzhi[idx])) {
              if (isGanZhiChong(ganzhi, nmGanzhi)) {
                ranges.addAll(palaceToDegreeRanges(palace));
                final lbl = identical(diaotiGanzhi, yearDiaotiGanzhi)
                    ? '年吊替'
                    : '月吊替';
                if (debugEnabled)
                  print(
                    '[凶方] $lbl $ganzhi 冲年命$nmGanzhi 落${ps(palace)}宫($palace)',
                  );
              }
            }
          }
        }

        checkChong(yearDiaotiGanzhi);
        checkChong(monthDiaotiGanzhi);
      }
    }

    // ---- 7. 合并去重 ----
    return mergeDegreeRanges(ranges);
  }

  /// 五虎遁找戊子所落宫位
  /// 返回 palace number (1-9)，未找到返回 -1
  /// 同时返回宫号(1-9)和 palaceOrder 索引(0-7)用于计算对宫
  static ({int palaceNum, int orderIdx})? _findWuziPalaceInfo(
    String yearGanzhi,
  ) {
    if (yearGanzhi.length < 2) return null;

    const tg = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
    const dz = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
    const wuhuMap = {
      '甲': 2,
      '己': 2,
      '乙': 4,
      '庚': 4,
      '丙': 6,
      '辛': 6,
      '丁': 8,
      '壬': 8,
      '戊': 0,
      '癸': 0,
    };
    const palaceOrder = ['艮', '震', '巽', '离', '坤', '兑', '乾', '坎'];
    const monthDz = [
      '寅',
      '卯',
      '辰',
      '巳',
      '午',
      '未',
      '申',
      '酉',
      '戌',
      '亥',
      '子',
      '丑',
    ];
    const guaToPalace = {
      '坎': 1,
      '坤': 2,
      '震': 3,
      '巽': 4,
      '乾': 6,
      '兑': 7,
      '艮': 8,
      '离': 9,
    };

    final yearGan = yearGanzhi[0];
    final firstTg = wuhuMap[yearGan] ?? 0;

    // 找本年太岁泊何月
    int taiSuiMonth = -1;
    for (int m = 0; m < 60; m++) {
      final gan = tg[(firstTg + m) % 10];
      final zhi = monthDz[m % 12];
      if (gan + zhi == yearGanzhi) {
        taiSuiMonth = m;
        break;
      }
    }
    if (taiSuiMonth < 0) return null;

    // 月 → 宫（寅起艮顺排）
    final taiSuiPalace = palaceOrder[taiSuiMonth % 8];
    final startIdx = palaceOrder.indexOf(taiSuiPalace);

    // 逆宫寻戊子
    final baseTg = tg.indexOf(yearGanzhi[0]);
    final baseDz = dz.indexOf(yearGanzhi[1]);

    for (int step = 0; step < 60; step++) {
      final gan = tg[(baseTg + step) % 10];
      final zhi = dz[(baseDz + step) % 12];
      final curGz = gan + zhi;

      // 逆宫
      final palaceIdx = ((startIdx - step) % 8 + 8) % 8;
      final curPalace = palaceOrder[palaceIdx];

      if (curGz == '戊子') {
        return (palaceNum: guaToPalace[curPalace] ?? -1, orderIdx: palaceIdx);
      }
    }

    return null;
  }
}
