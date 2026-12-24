import '../../models/shen_json_model.dart';
import '../../utils/zeji_calculator.dart';
import 'ba_zhai_gui_cang.dart';
import 'zeji_target_logic.dart';

class ZejiFilterResult {
  final List<ZejiResult> results;
  final bool categoryNoMatch;

  const ZejiFilterResult({
    required this.results,
    required this.categoryNoMatch,
  });
}

List<ZejiResult> applyOverflowLevelLimit(
  List<ZejiResult> results, {
  required bool enabled,
  required int countThreshold,
  required int minimumLevel,
}) {
  if (!enabled || results.length <= countThreshold) {
    return results;
  }
  return results.where((result) => result.level >= minimumLevel).toList();
}

ZejiFilterResult applyZejiRankAndFilter({
  required List<ZejiResult> raw,
  required String selectedCategory,
  required String luMaCategory,
  String peachBlossomCategory = '桃花生子',
  String peachCategory = '桃花',
  String hongLuanCategory = '红鸾',
  String tianXiCategory = '天喜',
  String healingCategory = '修方却病',
  required Map<String, dynamic> categoryData,
  required int categoryThreshold,
  required ShenJsonModel? yongShenModel,
  required List<Map<String, String>> nianMingList,
  Set<String> luMaEnabledSources = const <String>{'月吊替', '日吊替'},
  Set<String> peachEnabledSources = const <String>{'年吊替', '月吊替', '日吊替'},
  Set<String> peachYongShenSources = const <String>{
    '年命年柱',
    '年命日柱',
    '命宫柱',
    '择吉年柱',
  },
  bool enableHongLuan = false,
  bool enableTianXi = false,
  Set<String> hongLuanTianXiEnabledSources = const <String>{
    '年吊替',
    '月吊替',
    '日吊替',
    '时吊替',
  },
  Set<String> hongLuanTianXiYongShenSources = const <String>{
    '年命年柱',
    '年命日柱',
    '命宫柱',
    '择吉年柱',
  },
  Set<String> tianYueDeEnabledSources = const <String>{
    '月吊替',
    '日吊替',
    '日柱',
    '时柱',
  },
  bool useTrueLuMa = false,
  bool enableYinGui = false,
  bool enableYangGui = false,
  bool guiRenCompareFullGanzhi = true,
  bool excludeGuiRenInQianXunPalaces = true,
  Set<String> guiRenEnabledSources = const <String>{'年吊替', '月吊替', '日吊替', '时吊替'},
  bool enableSanHeJu = false,
  bool enableZunDiStars = false,
  Set<String> enabledNianShenSha = const <String>{},
  Set<String> nianShenShaEnabledSources = const <String>{'年吊替', '月吊替', '日吊替'},
  bool nianShenShaCompareFullGanzhi = false,
  Set<String> suiDeEnabledSources = const <String>{
    '年吊替',
    '月吊替',
    '日吊替',
    '日柱',
    '时柱',
  },
  Set<String> healingPillarSources = const <String>{'择吉年柱', '择吉月柱', '择吉日柱'},
  bool healingCompareFullGanzhi = false,
  String baZhaiSittingGua = '乾',
  bool baZhaiUseMingGua = false,
  String baZhaiMingGuaCode = '',
}) {
  assessZejiCandidates(
    raw: raw,
    yongShenModel: yongShenModel,
    nianMingList: nianMingList,
    luMaEnabledSources: luMaEnabledSources,
    peachEnabledSources: peachEnabledSources,
    peachYongShenSources: peachYongShenSources,
    enableHongLuan: enableHongLuan,
    enableTianXi: enableTianXi,
    hongLuanTianXiEnabledSources: hongLuanTianXiEnabledSources,
    hongLuanTianXiYongShenSources: hongLuanTianXiYongShenSources,
    tianYueDeEnabledSources: tianYueDeEnabledSources,
    useTrueLuMa: useTrueLuMa,
    enableYinGui: enableYinGui,
    enableYangGui: enableYangGui,
    guiRenCompareFullGanzhi: guiRenCompareFullGanzhi,
    excludeGuiRenInQianXunPalaces: excludeGuiRenInQianXunPalaces,
    guiRenEnabledSources: guiRenEnabledSources,
    enableSanHeJu: enableSanHeJu,
    enableZunDiStars: enableZunDiStars,
    enabledNianShenSha: enabledNianShenSha,
    nianShenShaEnabledSources: nianShenShaEnabledSources,
    nianShenShaCompareFullGanzhi: nianShenShaCompareFullGanzhi,
    suiDeEnabledSources: suiDeEnabledSources,
    healingPillarSources: healingPillarSources,
    healingCompareFullGanzhi: healingCompareFullGanzhi,
    baZhaiSittingGua: baZhaiSittingGua,
    baZhaiUseMingGua: baZhaiUseMingGua,
    baZhaiMingGuaCode: baZhaiMingGuaCode,
  );
  return selectZejiCategory(
    raw: raw,
    selectedCategory: selectedCategory,
    luMaCategory: luMaCategory,
    peachBlossomCategory: peachBlossomCategory,
    peachCategory: peachCategory,
    hongLuanCategory: hongLuanCategory,
    tianXiCategory: tianXiCategory,
    healingCategory: healingCategory,
    categoryData: categoryData,
    categoryThreshold: categoryThreshold,
    yongShenModel: yongShenModel,
    nianMingList: nianMingList,
  );
}

/// Evaluates a batch of candidates in place. Supply fresh rows for each pass.
void assessZejiCandidates({
  required List<ZejiResult> raw,
  required ShenJsonModel? yongShenModel,
  required List<Map<String, String>> nianMingList,
  Set<String> luMaEnabledSources = const <String>{'月吊替', '日吊替'},
  Set<String> peachEnabledSources = const <String>{'年吊替', '月吊替', '日吊替'},
  Set<String> peachYongShenSources = const <String>{
    '年命年柱',
    '年命日柱',
    '命宫柱',
    '择吉年柱',
  },
  bool enableHongLuan = false,
  bool enableTianXi = false,
  Set<String> hongLuanTianXiEnabledSources = const <String>{
    '年吊替',
    '月吊替',
    '日吊替',
    '时吊替',
  },
  Set<String> hongLuanTianXiYongShenSources = const <String>{
    '年命年柱',
    '年命日柱',
    '命宫柱',
    '择吉年柱',
  },
  Set<String> tianYueDeEnabledSources = const <String>{
    '月吊替',
    '日吊替',
    '日柱',
    '时柱',
  },
  bool useTrueLuMa = false,
  bool enableYinGui = false,
  bool enableYangGui = false,
  bool guiRenCompareFullGanzhi = true,
  bool excludeGuiRenInQianXunPalaces = true,
  Set<String> guiRenEnabledSources = const <String>{'年吊替', '月吊替', '日吊替', '时吊替'},
  bool enableSanHeJu = false,
  bool enableZunDiStars = false,
  Set<String> enabledNianShenSha = const <String>{},
  Set<String> nianShenShaEnabledSources = const <String>{'年吊替', '月吊替', '日吊替'},
  bool nianShenShaCompareFullGanzhi = false,
  Set<String> suiDeEnabledSources = const <String>{
    '年吊替',
    '月吊替',
    '日吊替',
    '日柱',
    '时柱',
  },
  Set<String> healingPillarSources = const <String>{'择吉年柱', '择吉月柱', '择吉日柱'},
  bool healingCompareFullGanzhi = false,
  String baZhaiSittingGua = '乾',
  bool baZhaiUseMingGua = false,
  String baZhaiMingGuaCode = '',
}) {
  for (final r in raw) {
    r.level = computeLevel(
      r,
      yongShenModel,
      nianMingList,
      tianYueDeEnabledSources,
    );
    r.usesTrueLuMa = useTrueLuMa;
    final targetStars = useTrueLuMa
        ? collectTrueLuMaSources(
            r,
            nianMingList,
            enabledSources: luMaEnabledSources,
          )
        : collectTargetPalaceStarSources(
            r,
            yongShenModel,
            nianMingList,
            luMaEnabledSources,
          );
    r.zhengMaSources = List<String>.from(
      targetStars[useTrueLuMa ? '真马' : '正马'] ?? const [],
    );
    r.tianLuSources = List<String>.from(
      targetStars[useTrueLuMa ? '真禄' : '天禄'] ?? const [],
    );
    r.hasZhengMa = r.zhengMaSources.isNotEmpty;
    r.hasTianLu = r.tianLuSources.isNotEmpty;

    final guiRenSources = collectGuiRenSources(
      r,
      nianMingList,
      enableYinGui: enableYinGui,
      enableYangGui: enableYangGui,
      compareFullGanzhi: guiRenCompareFullGanzhi,
      excludeQianXunPalaces: excludeGuiRenInQianXunPalaces,
      enabledSources: guiRenEnabledSources,
    );
    r.yinGuiSources = List<String>.from(guiRenSources['阴贵'] ?? const []);
    r.yangGuiSources = List<String>.from(guiRenSources['阳贵'] ?? const []);
    r.hasYinGui = r.yinGuiSources.isNotEmpty;
    r.hasYangGui = r.yangGuiSources.isNotEmpty;

    r.sanHeJu = enableSanHeJu ? matchSanHeJu(r) : '';
    r.hasSanHeJu = r.sanHeJu.isNotEmpty;
    final zunDi = resolveZunDiStars(r.clockTime ?? r.time);
    r.solarTerm = zunDi.term;
    r.diMountain = enableZunDiStars ? zunDi.diMountain : '';
    r.zunMountain = enableZunDiStars ? zunDi.zunMountain : '';
    r.hasDiXing = enableZunDiStars && r.mountain == zunDi.diMountain;
    r.hasZunXing = enableZunDiStars && r.mountain == zunDi.zunMountain;
    r.zunDiSource = zunDi.term;
    r.nianShenShaSources = collectNianShenShaSources(
      r,
      enabledNames: enabledNianShenSha,
      enabledSources: nianShenShaEnabledSources,
      compareFullGanzhi: nianShenShaCompareFullGanzhi,
    );
    r.suiDeSources = collectSuiDeSources(
      r,
      enabledSources: suiDeEnabledSources,
    );
    r.hasSuiDe = r.suiDeSources.isNotEmpty;

    final hongLuanTianXi = collectHongLuanTianXiSources(
      r,
      nianMingList,
      enabledYongShenSources: hongLuanTianXiYongShenSources,
      enabledDiaotiSources: hongLuanTianXiEnabledSources,
      enableHongLuan: enableHongLuan,
      enableTianXi: enableTianXi,
    );
    r.hongLuanSources = List<String>.from(hongLuanTianXi['红鸾'] ?? const []);
    r.tianXiSources = List<String>.from(hongLuanTianXi['天喜'] ?? const []);
    r.hasHongLuan = r.hongLuanSources.isNotEmpty;
    r.hasTianXi = r.tianXiSources.isNotEmpty;

    final healingStars = collectHealingStarSources(
      r,
      yongShenModel,
      enabledPillarSources: healingPillarSources,
      compareFullGanzhi: healingCompareFullGanzhi,
    );
    r.shengQiSources = List<String>.from(healingStars['生气'] ?? const []);
    r.tianYiSources = List<String>.from(healingStars['天医'] ?? const []);
    r.hasShengQi = r.shengQiSources.isNotEmpty;
    r.hasTianYi = r.tianYiSources.isNotEmpty;
    final renDao = resolveRenDao(r.clockTime ?? r.time);
    r.renDaoMountain = renDao.mountain;
    const lunarMonthNames = [
      '正月',
      '二月',
      '三月',
      '四月',
      '五月',
      '六月',
      '七月',
      '八月',
      '九月',
      '十月',
      '十一月',
      '十二月',
    ];
    r.renDaoSource =
        '农历${lunarMonthNames[renDao.lunarMonth - 1]}${renDao.isBigMonth ? '大月' : '小月'}·${renDao.mountain}山';
    r.hasRenDao = r.mountain == renDao.mountain;

    final baZhai = calculateBaZhaiGuiCang(
      sittingGua: baZhaiSittingGua,
      mountain: r.mountain,
      timePillars: [r.yearGanzhi, r.monthGanzhi, r.dayGanzhi, r.hourGanzhi],
      mingGuaCode: baZhaiMingGuaCode,
      useMingGua: baZhaiUseMingGua,
    );
    r.baZhaiGuiCangStar = baZhai?.star ?? '';
    r.baZhaiGuiCangGrade = baZhai?.grade ?? '';
    r.baZhaiGuiCangResultGua = baZhai?.resultGua ?? '';
    r.hasBaZhaiGuiCang = baZhai?.auspicious ?? false;
    r.baZhaiGuiCangDetail = baZhai == null
        ? ''
        : '坐卦${baZhai.sittingGua}、方卦${baZhai.directionGua}、'
              '时卦${baZhai.timeGua}'
              '${baZhai.mingGua.isEmpty ? '' : '、命卦${baZhai.mingGua}'}'
              '→${baZhai.resultGua}·${baZhai.star}·${baZhai.grade}';
  }
  applyPeachBlossomSources(
    raw,
    nianMingList,
    peachEnabledSources,
    peachYongShenSources,
  );
}

/// Projects evaluated candidates for the selected category in display order.
ZejiFilterResult selectZejiCategory({
  required List<ZejiResult> raw,
  required String selectedCategory,
  required String luMaCategory,
  String peachBlossomCategory = '桃花生子',
  String peachCategory = '桃花',
  String hongLuanCategory = '红鸾',
  String tianXiCategory = '天喜',
  String healingCategory = '修方却病',
  required Map<String, dynamic> categoryData,
  required int categoryThreshold,
  required ShenJsonModel? yongShenModel,
  required List<Map<String, String>> nianMingList,
}) {
  final ranked = raw.where((result) => result.level > 0).toList();
  final rule = _categoryRule(
    selectedCategory,
    sanHeMatches: (result) => result.hasSanHeJu,
    categoryData: categoryData,
    categoryThreshold: categoryThreshold,
    yongShenModel: yongShenModel,
    nianMingList: nianMingList,
    luMaCategory: luMaCategory,
    peachBlossomCategory: peachBlossomCategory,
    peachCategory: peachCategory,
    hongLuanCategory: hongLuanCategory,
    tianXiCategory: tianXiCategory,
    healingCategory: healingCategory,
  );
  var list = rule == null
      ? List<ZejiResult>.of(ranked)
      : ranked.where(rule.matches).toList();
  final categoryNoMatch =
      rule?.fallback == true && list.isEmpty && ranked.isNotEmpty;
  if (categoryNoMatch) list = List<ZejiResult>.of(ranked);

  list.sort((a, b) => b.level.compareTo(a.level));
  return ZejiFilterResult(results: list, categoryNoMatch: categoryNoMatch);
}

const Map<String, String> _peachBlossomByBranch = {
  '亥': '子',
  '卯': '子',
  '未': '子',
  '巳': '午',
  '酉': '午',
  '丑': '午',
  '寅': '卯',
  '午': '卯',
  '戌': '卯',
  '申': '酉',
  '子': '酉',
  '辰': '酉',
};

const Map<String, String> _hongLuanByBranch = {
  '子': '卯',
  '丑': '寅',
  '寅': '丑',
  '卯': '子',
  '辰': '亥',
  '巳': '戌',
  '午': '酉',
  '未': '申',
  '申': '未',
  '酉': '午',
  '戌': '巳',
  '亥': '辰',
};

const Map<String, String> _tianXiByBranch = {
  '子': '酉',
  '丑': '申',
  '寅': '未',
  '卯': '午',
  '辰': '巳',
  '巳': '辰',
  '午': '卯',
  '未': '寅',
  '申': '丑',
  '酉': '子',
  '戌': '亥',
  '亥': '戌',
};

List<({String source, String ganzhi})> _selectedFourYongShen(
  ZejiResult result,
  List<Map<String, String>> nianMingList,
  Set<String> enabledSources,
) {
  final values = <({String setting, String source, String ganzhi})>[];
  for (int index = 0; index < nianMingList.length && index < 3; index++) {
    final item = nianMingList[index];
    final setting = switch (index) {
      0 => '年命年柱',
      1 => '年命日柱',
      _ => '命宫柱',
    };
    values.add((
      setting: setting,
      source: item['source'] ?? setting,
      ganzhi: '${item['gan'] ?? ''}${item['zhi'] ?? ''}',
    ));
  }
  values.add((setting: '择吉年柱', source: '择吉年柱', ganzhi: result.yearGanzhi));
  return [
    for (final value in values)
      if (enabledSources.contains(value.setting) && value.ganzhi.length >= 2)
        (source: value.source, ganzhi: value.ganzhi),
  ];
}

Map<String, List<String>> collectHongLuanTianXiSources(
  ZejiResult result,
  List<Map<String, String>> nianMingList, {
  required Set<String> enabledYongShenSources,
  required Set<String> enabledDiaotiSources,
  bool enableHongLuan = false,
  bool enableTianXi = false,
}) {
  final matches = <String, List<String>>{'红鸾': [], '天喜': []};
  if (!enableHongLuan && !enableTianXi) return matches;
  final zhiSources = collectTargetPalaceZhiSources(
    result,
    enabledSources: enabledDiaotiSources,
  );
  for (final yongShen in _selectedFourYongShen(
    result,
    nianMingList,
    enabledYongShenSources,
  )) {
    final branch = yongShen.ganzhi[yongShen.ganzhi.length - 1];
    final targets = <({String name, String? branch})>[
      if (enableHongLuan) (name: '红鸾', branch: _hongLuanByBranch[branch]),
      if (enableTianXi) (name: '天喜', branch: _tianXiByBranch[branch]),
    ];
    for (final target in targets) {
      if (target.branch == null) continue;
      for (final source in zhiSources[target.branch] ?? const <String>[]) {
        final label =
            '${yongShen.source}${yongShen.ganzhi}→${target.branch}（$source）';
        if (!matches[target.name]!.contains(label)) {
          matches[target.name]!.add(label);
        }
      }
    }
  }
  return matches;
}

void applyPeachBlossomSources(
  List<ZejiResult> raw,
  List<Map<String, String>> nianMingList,
  Set<String> enabledSources,
  Set<String> enabledYongShenSources,
) {
  for (final r in raw) {
    r.peachBlossomSources = [];
    r.hasPeachBlossom = false;
    final zhiSources = collectTargetPalaceZhiSources(
      r,
      enabledSources: enabledSources,
    );
    final labels = <String>[];
    for (final yongShen in _selectedFourYongShen(
      r,
      nianMingList,
      enabledYongShenSources,
    )) {
      final branch = yongShen.ganzhi[yongShen.ganzhi.length - 1];
      final peachBranch = _peachBlossomByBranch[branch];
      if (peachBranch == null) continue;
      final sources = zhiSources[peachBranch] ?? const <String>[];
      for (final source in sources) {
        final label =
            '${yongShen.source}${yongShen.ganzhi}→$peachBranch（$source）';
        if (!labels.contains(label)) {
          labels.add(label);
        }
      }
    }
    r.peachBlossomSources = labels;
    r.hasPeachBlossom = labels.isNotEmpty;
  }
}

List<String> getCategoryStarNames(
  Map<String, dynamic> categoryData,
  String cat,
) {
  final catData = categoryData[cat];
  if (catData == null) return [];
  final starList = (catData['星神'] as List<dynamic>?) ?? [];
  final names = <String>[];
  for (final s in starList) {
    if (s is Map) {
      final n = s['名称']?.toString() ?? '';
      if (n.isNotEmpty) names.addAll(n.split('/').map((e) => e.trim()));
    }
  }
  return names;
}

bool matchesCategory(
  ZejiResult r,
  List<String> catStars,
  int categoryThreshold,
  ShenJsonModel? yongShenModel,
  List<Map<String, String>> nianMingList,
) {
  final allStars = collectAllXingshen(r, yongShenModel, nianMingList);
  int matchCount = 0;
  for (final xs in allStars) {
    for (final cat in catStars) {
      if (xs.contains(cat) || cat.contains(xs)) {
        matchCount++;
        if (matchCount >= categoryThreshold) return true;
        break;
      }
    }
  }
  return false;
}

Map<String, int> countZejiCategories({
  required List<ZejiResult> raw,
  required List<String> categoryNames,
  required String luMaCategory,
  required String peachBlossomCategory,
  required String peachCategory,
  required String hongLuanCategory,
  required String tianXiCategory,
  required String healingCategory,
  required Map<String, dynamic> categoryData,
  required int categoryThreshold,
  required ShenJsonModel? yongShenModel,
  required List<Map<String, String>> nianMingList,
  required List<ZejiResult> Function(List<ZejiResult>) filterForDisplay,
}) {
  final counts = <String, int>{};
  if (raw.isEmpty) {
    for (final name in categoryNames) {
      counts[name] = 0;
    }
    return counts;
  }

  final ranked = raw.where((result) => result.level > 0).toList();
  counts['全部'] = filterForDisplay(ranked).length;

  for (final category in categoryNames.where((c) => c != '全部')) {
    final rule = _categoryRule(
      category,
      // Counts advertise a potential match even if ranking did not tag it.
      sanHeMatches: (result) =>
          result.hasSanHeJu || matchSanHeJu(result).isNotEmpty,
      categoryData: categoryData,
      categoryThreshold: categoryThreshold,
      yongShenModel: yongShenModel,
      nianMingList: nianMingList,
      luMaCategory: luMaCategory,
      peachBlossomCategory: peachBlossomCategory,
      peachCategory: peachCategory,
      hongLuanCategory: hongLuanCategory,
      tianXiCategory: tianXiCategory,
      healingCategory: healingCategory,
    );
    var filtered = rule == null
        ? <ZejiResult>[]
        : ranked.where(rule.matches).toList();
    if (rule?.fallback == true && filtered.isEmpty && ranked.isNotEmpty) {
      filtered = ranked;
    }
    counts[category] = filterForDisplay(filtered).length;
  }
  return counts;
}

({bool Function(ZejiResult) matches, bool fallback})? _categoryRule(
  String category, {
  required bool Function(ZejiResult) sanHeMatches,
  required String luMaCategory,
  required String peachBlossomCategory,
  required String peachCategory,
  required String hongLuanCategory,
  required String tianXiCategory,
  required String healingCategory,
  required Map<String, dynamic> categoryData,
  required int categoryThreshold,
  required ShenJsonModel? yongShenModel,
  required List<Map<String, String>> nianMingList,
}) {
  final bool Function(ZejiResult)? special = switch (category) {
    _ when category == luMaCategory => (r) => r.hasZhengMa || r.hasTianLu,
    _ when category == peachBlossomCategory =>
      (r) => r.hasPeachBlossom || r.hasHongLuan || r.hasTianXi,
    _ when category == peachCategory => (r) => r.hasPeachBlossom,
    _ when category == hongLuanCategory => (r) => r.hasHongLuan,
    _ when category == tianXiCategory => (r) => r.hasTianXi,
    _ when category == healingCategory => (r) => r.hasRenDao,
    '三合局' => sanHeMatches,
    '岁德' => (r) => r.hasSuiDe,
    _ => null,
  };
  if (special != null) return (matches: special, fallback: false);
  if (category == '全部') return null;

  final stars = getCategoryStarNames(categoryData, category);
  if (stars.isEmpty) return null;
  return (
    matches: (r) => matchesCategory(
      r,
      stars,
      categoryThreshold,
      yongShenModel,
      nianMingList,
    ),
    fallback: true,
  );
}
