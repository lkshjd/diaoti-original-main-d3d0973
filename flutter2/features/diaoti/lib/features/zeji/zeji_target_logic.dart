import '../../models/shen_json_model.dart';
import '../../utils/shensha_data.dart';
import '../../utils/twentyfour_mountains.dart';
import '../../utils/xingshen_display_utils.dart';
import '../../utils/zeji_calculator.dart';
import 'package:tyme/tyme.dart';

const Map<int, int> palaceToDisplay = {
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

List<String> splitDiaotiCell(String cell) =>
    cell.split('、').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

const List<String> _renDaoBigMonthMountains = [
  '癸',
  '艮',
  '甲',
  '乙',
  '巽',
  '丙',
  '丁',
  '坤',
  '庚',
  '辛',
  '乾',
  '壬',
];
const List<String> _renDaoSmallMonthMountains = [
  '丁',
  '坤',
  '庚',
  '辛',
  '乾',
  '壬',
  '癸',
  '艮',
  '甲',
  '乙',
  '巽',
  '丙',
];

String renDaoMountainFor(int lunarMonth, {required bool isBigMonth}) {
  if (lunarMonth < 1 || lunarMonth > 12) return '';
  return (isBigMonth
      ? _renDaoBigMonthMountains
      : _renDaoSmallMonthMountains)[lunarMonth - 1];
}

({int lunarMonth, bool isBigMonth, String mountain}) resolveRenDao(
  DateTime time,
) {
  final lunarDay = SolarDay(time.year, time.month, time.day).getLunarDay();
  final lunarMonth = LunarYear.fromYear(lunarDay.year).getMonths().firstWhere(
    (month) => month.getMonthWithLeap() == lunarDay.month,
  );
  final monthNumber = lunarDay.month.abs();
  final isBigMonth = lunarMonth.getDayCount() == 30;
  return (
    lunarMonth: monthNumber,
    isBigMonth: isBigMonth,
    mountain: renDaoMountainFor(monthNumber, isBigMonth: isBigMonth),
  );
}

Map<String, List<String>> collectHealingStarSources(
  ZejiResult result,
  ShenJsonModel? yongShenModel, {
  Set<String> enabledPillarSources = const {'择吉年柱', '择吉月柱', '择吉日柱'},
  bool compareFullGanzhi = false,
}) {
  final matches = <String, List<String>>{'生气': [], '天医': []};
  if (yongShenModel == null || enabledPillarSources.isEmpty) return matches;
  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return matches;
  final index = palaceToDisplay[palace] ?? 4;

  final targetGanzhi = <({String source, String ganzhi})>[];
  void collectGrid(String source, List<String> grid) {
    if (index < 0 || index >= grid.length) return;
    for (final ganzhi in splitDiaotiCell(grid[index])) {
      if (ganzhi.length >= 2) {
        targetGanzhi.add((source: source, ganzhi: ganzhi));
      }
    }
  }

  collectGrid('年吊', result.yearDiaotiGanzhi);
  collectGrid('年替', result.yearTiGanzhi);
  collectGrid('月吊', result.monthDiaotiGanzhi);
  collectGrid('月替', result.monthTiGanzhi);
  collectGrid('日吊', result.dayDiaotiGanzhi);
  collectGrid('日替', result.dayTiGanzhi);
  collectGrid('时吊', result.hourDiaotiGanzhi);
  collectGrid('时替', result.hourTiGanzhi);

  final pillars = <({String setting, String ganzhi})>[
    (setting: '择吉年柱', ganzhi: result.yearGanzhi),
    (setting: '择吉月柱', ganzhi: result.monthGanzhi),
    (setting: '择吉日柱', ganzhi: result.dayGanzhi),
  ];

  bool isMatch(String expected, String actual) => compareFullGanzhi
      ? expected == actual
      : expected.isNotEmpty &&
            actual.isNotEmpty &&
            expected.endsWith(actual[actual.length - 1]);

  for (final pillar in pillars) {
    if (!enabledPillarSources.contains(pillar.setting) ||
        pillar.ganzhi.length < 2) {
      continue;
    }
    final yongShen = yongShenModel.yongShenMap['${pillar.ganzhi}用神'];
    if (yongShen == null) continue;

    final shengQiCandidates = yongShen.ganZhiCollections.entries.where(
      (entry) => entry.value.xingShen.any((star) => star.contains('生气')),
    );
    final tianYiCandidates =
        yongShen.ganZhiCollections.entries
            .where(
              (entry) =>
                  entry.value.xingShen.any((star) => star.contains('天医')),
            )
            .toList()
          ..sort(
            (left, right) => right.value.xingShen.join().length.compareTo(
              left.value.xingShen.join().length,
            ),
          );
    final candidates = <String, Iterable<MapEntry<String, GanZhiCollection>>>{
      '生气': shengQiCandidates,
      '天医': tianYiCandidates.take(1),
    };
    for (final starEntry in candidates.entries) {
      for (final candidate in starEntry.value) {
        for (final target in targetGanzhi) {
          if (!isMatch(candidate.key, target.ganzhi)) continue;
          final label =
              '${pillar.setting}${pillar.ganzhi}→${candidate.key}（${target.source}${target.ganzhi}）';
          if (!matches[starEntry.key]!.contains(label)) {
            matches[starEntry.key]!.add(label);
          }
        }
      }
    }
  }
  return matches;
}

List<Map<String, String>> buildExtendedNianMing(
  List<Map<String, String>> nianMingList,
  ZejiResult r,
) {
  final list = nianMingList
      .take(3)
      .map((item) => Map<String, String>.from(item))
      .toList();
  if (r.yearGanzhi.length >= 2) {
    final yg = r.yearGanzhi[0];
    final yz = r.yearGanzhi[r.yearGanzhi.length - 1];
    final yGz = yg + yz;
    if (!list.any((nm) => (nm['gan'] ?? '') + (nm['zhi'] ?? '') == yGz)) {
      list.add({'gan': yg, 'zhi': yz, 'source': '择吉年柱'});
    }
  }
  return list;
}

List<String> getTargetPalaceGanzhi(ZejiResult r) {
  final palace = mountainToPalace(r.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return [];
  final idx = palaceToDisplay[palace] ?? 4;
  final gzList = <String>[];
  if (idx >= 0 && idx < r.yearDiaotiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.yearDiaotiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.monthDiaotiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.monthDiaotiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.dayDiaotiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.dayDiaotiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.hourDiaotiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.hourDiaotiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.yearTiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.yearTiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.monthTiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.monthTiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.dayTiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.dayTiGanzhi[idx]));
  }
  if (idx >= 0 && idx < r.hourTiGanzhi.length) {
    gzList.addAll(splitDiaotiCell(r.hourTiGanzhi[idx]));
  }
  return gzList;
}

Set<String> collectAllXingshen(
  ZejiResult r,
  ShenJsonModel? yongShenModel,
  List<Map<String, String>> nianMingList,
) {
  final stars = <String>{};
  if (yongShenModel == null || nianMingList.isEmpty) return stars;
  final extNm = buildExtendedNianMing(nianMingList, r);
  final gzSet = <String>{};
  gzSet.addAll(getTargetPalaceGanzhi(r));
  if (r.dayGanzhi.isNotEmpty) gzSet.add(r.dayGanzhi);
  if (r.hourGanzhi.isNotEmpty) gzSet.add(r.hourGanzhi);
  for (final gz in gzSet) {
    final mr = XingshenDisplayUtils.matchXingshen(extNm, yongShenModel, gz);
    stars.addAll(mr.xingShenList);
  }
  return stars;
}

Map<String, List<String>> collectTargetPalaceStarSources(
  ZejiResult r,
  ShenJsonModel? yongShenModel,
  List<Map<String, String>> nianMingList, [
  Set<String>? enabledSources,
]) {
  final stars = <String, List<String>>{};
  if (yongShenModel == null || nianMingList.isEmpty) return stars;
  final extNm = buildExtendedNianMing(nianMingList, r);
  final palace = mountainToPalace(r.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return stars;
  final idx = palaceToDisplay[palace] ?? 4;

  void collect(String sourceLabel, List<String> grid) {
    if (idx < 0 || idx >= grid.length) return;
    for (final gz in splitDiaotiCell(grid[idx])) {
      final mr = XingshenDisplayUtils.matchXingshen(extNm, yongShenModel, gz);
      for (final star in mr.xingShenList) {
        final list = stars.putIfAbsent(star, () => <String>[]);
        if (!list.contains(sourceLabel)) {
          list.add(sourceLabel);
        }
      }
    }
  }

  final enabled = enabledSources ?? const <String>{'月吊替', '日吊替'};
  if (enabled.contains('年吊替')) {
    collect('年吊替', r.yearDiaotiGanzhi);
    collect('年替', r.yearTiGanzhi);
  }
  if (enabled.contains('月吊替')) {
    collect('月吊替', r.monthDiaotiGanzhi);
    collect('月替', r.monthTiGanzhi);
  }
  if (enabled.contains('日吊替')) {
    collect('日吊替', r.dayDiaotiGanzhi);
    collect('日替', r.dayTiGanzhi);
  }
  if (enabled.contains('时吊替')) {
    collect('时吊替', r.hourDiaotiGanzhi);
    collect('时替', r.hourTiGanzhi);
  }
  return stars;
}

const List<String> _trueLuMaStems = [
  '甲',
  '乙',
  '丙',
  '丁',
  '戊',
  '己',
  '庚',
  '辛',
  '壬',
  '癸',
];
const List<String> _trueLuMaBranches = [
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
const Map<String, String> _yinMonthStemByStem = {
  '甲': '丙',
  '己': '丙',
  '乙': '戊',
  '庚': '戊',
  '丙': '庚',
  '辛': '庚',
  '丁': '壬',
  '壬': '壬',
  '戊': '甲',
  '癸': '甲',
};
const Map<String, String> _luBranchByStem = {
  '甲': '寅',
  '乙': '卯',
  '丙': '巳',
  '丁': '午',
  '戊': '巳',
  '己': '午',
  '庚': '申',
  '辛': '酉',
  '壬': '亥',
  '癸': '子',
};
const Map<String, String> _maBranchByBranch = {
  '申': '寅',
  '子': '寅',
  '辰': '寅',
  '寅': '申',
  '午': '申',
  '戌': '申',
  '巳': '亥',
  '酉': '亥',
  '丑': '亥',
  '亥': '巳',
  '卯': '巳',
  '未': '巳',
};

const Map<String, String> _oppositeBranch = {
  '子': '午',
  '午': '子',
  '丑': '未',
  '未': '丑',
  '寅': '申',
  '申': '寅',
  '卯': '酉',
  '酉': '卯',
  '辰': '戌',
  '戌': '辰',
  '巳': '亥',
  '亥': '巳',
};

const List<String> nianShenShaNames = [
  '太岁',
  '太阳',
  '丧门',
  '太阴',
  '官符',
  '死符',
  '岁破',
  '龙德',
  '白虎',
  '福德',
  '吊客',
  '病符',
];

const Map<String, String> suiDeStemByYearStem = {
  '甲': '甲',
  '乙': '庚',
  '丙': '丙',
  '丁': '壬',
  '戊': '戊',
  '己': '甲',
  '庚': '庚',
  '辛': '丙',
  '壬': '壬',
  '癸': '戊',
};

const Map<String, String> _yangGuiBranchByStem = {
  '甲': '丑',
  '戊': '丑',
  '乙': '子',
  '己': '子',
  '丙': '亥',
  '丁': '亥',
  '庚': '寅',
  '辛': '寅',
  '壬': '卯',
  '癸': '卯',
};

const Map<String, String> _yinGuiBranchByStem = {
  '甲': '未',
  '戊': '未',
  '乙': '申',
  '己': '申',
  '丙': '酉',
  '丁': '酉',
  '庚': '午',
  '辛': '午',
  '壬': '巳',
  '癸': '巳',
};

String fiveTigerGanzhi(String stemOrGanzhi, String targetBranch) {
  if (stemOrGanzhi.isEmpty) return '';
  final startStem = _yinMonthStemByStem[stemOrGanzhi[0]];
  final branchIndex = _trueLuMaBranches.indexOf(targetBranch);
  final stemIndex = startStem == null ? -1 : _trueLuMaStems.indexOf(startStem);
  if (stemIndex < 0 || branchIndex < 0) return '';
  return '${_trueLuMaStems[(stemIndex + branchIndex) % 10]}$targetBranch';
}

({String yangGui, String yinGui}) guiRenGanzhiForYongShen(
  String yongShenGanzhi,
) {
  if (yongShenGanzhi.isEmpty) return (yangGui: '', yinGui: '');
  final stem = yongShenGanzhi[0];
  final yangBranch = _yangGuiBranchByStem[stem];
  final yinBranch = _yinGuiBranchByStem[stem];
  return (
    yangGui: yangBranch == null
        ? ''
        : fiveTigerGanzhi(yongShenGanzhi, yangBranch),
    yinGui: yinBranch == null ? '' : fiveTigerGanzhi(yongShenGanzhi, yinBranch),
  );
}

String trueLuMaGanzhi(String yongShenGanzhi, String targetBranch) {
  if (yongShenGanzhi.length < 2) return '';
  return fiveTigerGanzhi(yongShenGanzhi, targetBranch);
}

Map<String, List<String>> collectTrueLuMaSources(
  ZejiResult result,
  List<Map<String, String>> nianMingList, {
  Set<String>? enabledSources,
}) {
  final matches = <String, List<String>>{'真禄': [], '真马': []};
  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return matches;
  final idx = palaceToDisplay[palace] ?? 4;
  final targetGanzhi = <({String source, String ganzhi})>[];
  final enabled = enabledSources ?? const <String>{'月吊替', '日吊替'};

  void collectTargets(String source, List<String> grid) {
    final enabledSource = source == '年替'
        ? '年吊替'
        : source == '月替'
        ? '月吊替'
        : source == '日替'
        ? '日吊替'
        : source == '时替'
        ? '时吊替'
        : source;
    if (!enabled.contains(enabledSource) || idx < 0 || idx >= grid.length) {
      return;
    }
    for (final ganzhi in splitDiaotiCell(grid[idx])) {
      if (ganzhi.length >= 2)
        targetGanzhi.add((source: source, ganzhi: ganzhi));
    }
  }

  collectTargets('年吊替', result.yearDiaotiGanzhi);
  collectTargets('月吊替', result.monthDiaotiGanzhi);
  collectTargets('日吊替', result.dayDiaotiGanzhi);
  collectTargets('时吊替', result.hourDiaotiGanzhi);
  if (enabled.contains('年吊替')) collectTargets('年替', result.yearTiGanzhi);
  if (enabled.contains('月吊替')) collectTargets('月替', result.monthTiGanzhi);
  if (enabled.contains('日吊替')) collectTargets('日替', result.dayTiGanzhi);
  if (enabled.contains('时吊替')) collectTargets('时替', result.hourTiGanzhi);

  final trueLuMaYongShen = <Map<String, String>>[
    ...nianMingList.take(3).map((item) => Map<String, String>.from(item)),
    if (result.yearGanzhi.length >= 2)
      {
        'gan': result.yearGanzhi[0],
        'zhi': result.yearGanzhi[result.yearGanzhi.length - 1],
        'source': '择吉年柱',
      },
  ];
  for (int index = 0; index < trueLuMaYongShen.length; index++) {
    final yongShen = trueLuMaYongShen[index];
    final ganzhi = '${yongShen['gan'] ?? ''}${yongShen['zhi'] ?? ''}';
    if (ganzhi.length < 2) continue;
    final source = yongShen['source'] ?? '年命${index + 1}';
    final luBranch = _luBranchByStem[ganzhi[0]] ?? '';
    final maBranch = _maBranchByBranch[ganzhi[ganzhi.length - 1]] ?? '';
    final trueLu = trueLuMaGanzhi(ganzhi, luBranch);
    final trueMa = trueLuMaGanzhi(ganzhi, maBranch);
    final yearBranch = result.yearGanzhi.isEmpty
        ? ''
        : result.yearGanzhi[result.yearGanzhi.length - 1];
    final trueMaConflictsYear = _oppositeBranch[maBranch] == yearBranch;
    for (final target in targetGanzhi) {
      if (target.ganzhi == trueLu) {
        final text = '$source$ganzhi→$trueLu（${target.source}）';
        if (!matches['真禄']!.contains(text)) matches['真禄']!.add(text);
      }
      if (!trueMaConflictsYear && target.ganzhi == trueMa) {
        final text = '$source$ganzhi→$trueMa（${target.source}）';
        if (!matches['真马']!.contains(text)) matches['真马']!.add(text);
      }
    }
  }
  return matches;
}

Map<String, String> buildNianShenShaGanzhi(String yearGanzhi) {
  if (yearGanzhi.length < 2) return const {};
  final yearBranch = yearGanzhi[yearGanzhi.length - 1];
  final startIndex = _trueLuMaBranches.indexOf(yearBranch);
  if (startIndex < 0) return const {};
  final result = <String, String>{};
  for (int index = 0; index < nianShenShaNames.length; index++) {
    final branch = _trueLuMaBranches[(startIndex + index) % 12];
    result[nianShenShaNames[index]] = trueLuMaGanzhi(yearGanzhi, branch);
  }
  return result;
}

List<String> collectNianShenShaSources(
  ZejiResult result, {
  required Set<String> enabledNames,
  Set<String> enabledSources = const <String>{'年吊替', '月吊替', '日吊替'},
  bool compareFullGanzhi = false,
}) {
  if (enabledNames.isEmpty) return const [];
  final targets = buildNianShenShaGanzhi(result.yearGanzhi);
  if (targets.isEmpty) return const [];
  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return const [];
  final index = palaceToDisplay[palace] ?? 4;
  final sources = <({String setting, String name, List<String> grid})>[
    (setting: '年吊替', name: '年吊', grid: result.yearDiaotiGanzhi),
    (setting: '年吊替', name: '年替', grid: result.yearTiGanzhi),
    (setting: '月吊替', name: '月吊', grid: result.monthDiaotiGanzhi),
    (setting: '月吊替', name: '月替', grid: result.monthTiGanzhi),
    (setting: '日吊替', name: '日吊', grid: result.dayDiaotiGanzhi),
    (setting: '日吊替', name: '日替', grid: result.dayTiGanzhi),
  ];
  final hits = <String>[];
  for (final entry in targets.entries) {
    if (!enabledNames.contains(entry.key) || entry.value.length < 2) continue;
    for (final source in sources) {
      if (!enabledSources.contains(source.setting)) continue;
      if (index < 0 || index >= source.grid.length) continue;
      for (final ganzhi in splitDiaotiCell(source.grid[index])) {
        if (ganzhi.length < 2) continue;
        final matched = compareFullGanzhi
            ? ganzhi == entry.value
            : ganzhi[ganzhi.length - 1] == entry.value[entry.value.length - 1];
        if (!matched) continue;
        final label = '${entry.key}·${entry.value}（${source.name}$ganzhi）';
        if (!hits.contains(label)) hits.add(label);
      }
    }
  }
  return hits;
}

List<String> collectSuiDeSources(
  ZejiResult result, {
  Set<String> enabledSources = const <String>{'年吊替', '月吊替', '日吊替', '日柱', '时柱'},
}) {
  if (result.yearGanzhi.isEmpty) return const [];
  final suiDeStem = suiDeStemByYearStem[result.yearGanzhi[0]];
  if (suiDeStem == null) return const [];
  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return const [];
  final index = palaceToDisplay[palace] ?? 4;
  final hits = <String>[];

  void collectGrid(String setting, String label, List<String> grid) {
    if (!enabledSources.contains(setting) ||
        index < 0 ||
        index >= grid.length) {
      return;
    }
    for (final ganzhi in splitDiaotiCell(grid[index])) {
      if (ganzhi.isEmpty || ganzhi[0] != suiDeStem) continue;
      final text = '岁德·$suiDeStem（$label$ganzhi）';
      if (!hits.contains(text)) hits.add(text);
    }
  }

  collectGrid('年吊替', '年吊', result.yearDiaotiGanzhi);
  collectGrid('年吊替', '年替', result.yearTiGanzhi);
  collectGrid('月吊替', '月吊', result.monthDiaotiGanzhi);
  collectGrid('月吊替', '月替', result.monthTiGanzhi);
  collectGrid('日吊替', '日吊', result.dayDiaotiGanzhi);
  collectGrid('日吊替', '日替', result.dayTiGanzhi);

  void collectPillar(String source, String ganzhi) {
    if (!enabledSources.contains(source) ||
        ganzhi.isEmpty ||
        ganzhi[0] != suiDeStem) {
      return;
    }
    hits.add('岁德·$suiDeStem（$source$ganzhi）');
  }

  collectPillar('日柱', result.dayGanzhi);
  collectPillar('时柱', result.hourGanzhi);
  return hits;
}

Map<String, List<String>> collectTargetPalaceZhiSources(
  ZejiResult r, {
  Set<String>? enabledSources,
}) {
  final sources = <String, List<String>>{};
  final palace = mountainToPalace(r.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return sources;
  final idx = palaceToDisplay[palace] ?? 4;

  void collect(String sourceLabel, List<String> grid) {
    if (idx < 0 || idx >= grid.length) return;
    for (final gz in splitDiaotiCell(grid[idx])) {
      if (gz.length < 2) continue;
      final zhi = gz[gz.length - 1];
      final list = sources.putIfAbsent(zhi, () => <String>[]);
      if (!list.contains(sourceLabel)) {
        list.add(sourceLabel);
      }
    }
  }

  final enabled = enabledSources ?? const <String>{'年吊替', '月吊替', '日吊替'};
  if (enabled.contains('年吊替')) {
    collect('年吊替', r.yearDiaotiGanzhi);
    collect('年替', r.yearTiGanzhi);
  }
  if (enabled.contains('月吊替')) {
    collect('月吊替', r.monthDiaotiGanzhi);
    collect('月替', r.monthTiGanzhi);
  }
  if (enabled.contains('日吊替')) {
    collect('日吊替', r.dayDiaotiGanzhi);
    collect('日替', r.dayTiGanzhi);
  }
  if (enabled.contains('时吊替')) {
    collect('时吊替', r.hourDiaotiGanzhi);
    collect('时替', r.hourTiGanzhi);
  }
  return sources;
}

Map<String, List<String>> collectGuiRenSources(
  ZejiResult result,
  List<Map<String, String>> nianMingList, {
  bool enableYinGui = false,
  bool enableYangGui = false,
  bool compareFullGanzhi = true,
  bool excludeQianXunPalaces = true,
  Set<String> enabledSources = const <String>{'年吊替', '月吊替', '日吊替', '时吊替'},
}) {
  final matches = <String, List<String>>{'阴贵': <String>[], '阳贵': <String>[]};
  if (!enableYinGui && !enableYangGui) {
    return matches;
  }

  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return matches;
  if (excludeQianXunPalaces && (palace == 4 || palace == 6)) return matches;
  final idx = palaceToDisplay[palace] ?? 4;
  final targetGanzhi = <({String source, String ganzhi})>[];

  void collectTargets(String setting, String source, List<String> grid) {
    if (!enabledSources.contains(setting)) return;
    if (idx < 0 || idx >= grid.length) return;
    for (final ganzhi in splitDiaotiCell(grid[idx])) {
      if (ganzhi.length >= 2) {
        targetGanzhi.add((source: source, ganzhi: ganzhi));
      }
    }
  }

  collectTargets('年吊替', '年吊', result.yearDiaotiGanzhi);
  collectTargets('月吊替', '月吊', result.monthDiaotiGanzhi);
  collectTargets('日吊替', '日吊', result.dayDiaotiGanzhi);
  collectTargets('时吊替', '时吊', result.hourDiaotiGanzhi);
  collectTargets('年吊替', '年替', result.yearTiGanzhi);
  collectTargets('月吊替', '月替', result.monthTiGanzhi);
  collectTargets('日吊替', '日替', result.dayTiGanzhi);
  collectTargets('时吊替', '时替', result.hourTiGanzhi);
  if (targetGanzhi.isEmpty) return matches;

  final yongShenGanzhi = <({String source, String ganzhi})>[];
  for (int index = 0; index < nianMingList.length && index < 3; index++) {
    final nianMing = nianMingList[index];
    final ganzhi = '${nianMing['gan'] ?? ''}${nianMing['zhi'] ?? ''}';
    if (ganzhi.length < 2) continue;
    yongShenGanzhi.add((
      source: nianMing['source'] ?? '年命${index + 1}',
      ganzhi: ganzhi,
    ));
  }
  if (result.yearGanzhi.length >= 2) {
    yongShenGanzhi.add((source: '择吉年柱', ganzhi: result.yearGanzhi));
  }
  bool isSameGanzhi(String target, String noble) {
    if (compareFullGanzhi) return target == noble;
    return target[target.length - 1] == noble[noble.length - 1];
  }

  for (final yongShenEntry in yongShenGanzhi) {
    final nobleGanzhi = guiRenGanzhiForYongShen(yongShenEntry.ganzhi);
    final nobleTargets = <({String type, String ganzhi})>[
      if (enableYangGui) (type: '阳贵', ganzhi: nobleGanzhi.yangGui),
      if (enableYinGui) (type: '阴贵', ganzhi: nobleGanzhi.yinGui),
    ];
    for (final nobleTarget in nobleTargets) {
      final nobleGanzhi = nobleTarget.ganzhi;
      if (nobleGanzhi.length < 2) continue;
      final nobleBranch = nobleGanzhi[nobleGanzhi.length - 1];
      final nobleRange = mountainToDegreeRange(nobleBranch);
      if (nobleRange[0] >= 0) {
        final nobleCenter = mountains24.indexOf(nobleBranch) * 15.0;
        if (isDegreeInRanges(nobleCenter, result.xiongRanges)) continue;
      }
      for (final target in targetGanzhi) {
        if (!isSameGanzhi(target.ganzhi, nobleGanzhi)) continue;
        final description =
            '${yongShenEntry.source}${yongShenEntry.ganzhi}→$nobleGanzhi（${target.source}）';
        final sources = matches[nobleTarget.type]!;
        if (!sources.contains(description)) sources.add(description);
      }
    }
  }
  return matches;
}

String matchSanHeJu(ZejiResult result) {
  if (result.yearGanzhi.length < 2 ||
      result.monthGanzhi.length < 2 ||
      result.dayGanzhi.length < 2 ||
      result.hourGanzhi.length < 2) {
    return '';
  }
  final branches = <String>{
    result.yearGanzhi[result.yearGanzhi.length - 1],
    result.monthGanzhi[result.monthGanzhi.length - 1],
    result.dayGanzhi[result.dayGanzhi.length - 1],
    result.hourGanzhi[result.hourGanzhi.length - 1],
  };
  const combinations = ['寅午戌', '亥卯未', '巳酉丑', '申子辰'];
  for (final combination in combinations) {
    if (combination.split('').every(branches.contains)) return combination;
  }
  return '';
}

({String term, String diMountain, String zunMountain}) resolveZunDiStars(
  DateTime dateTime,
) {
  const mountainsByTerm = <String, (String, String)>{
    '立春': ('艮', '坤'),
    '雨水': ('寅', '申'),
    '惊蛰': ('甲', '庚'),
    '春分': ('卯', '酉'),
    '清明': ('乙', '辛'),
    '谷雨': ('辰', '戌'),
    '立夏': ('巽', '乾'),
    '小满': ('巳', '亥'),
    '芒种': ('丙', '壬'),
    '夏至': ('午', '子'),
    '小暑': ('丁', '癸'),
    '大暑': ('未', '丑'),
    '立秋': ('坤', '艮'),
    '处暑': ('申', '寅'),
    '白露': ('庚', '甲'),
    '秋分': ('酉', '卯'),
    '寒露': ('辛', '乙'),
    '霜降': ('戌', '辰'),
    '立冬': ('乾', '巽'),
    '小雪': ('亥', '巳'),
    '大雪': ('壬', '丙'),
    '冬至': ('子', '午'),
    '小寒': ('癸', '丁'),
    '大寒': ('丑', '未'),
  };
  final term = SolarTime.fromYmdHms(
    dateTime.year,
    dateTime.month,
    dateTime.day,
    dateTime.hour,
    dateTime.minute,
    dateTime.second,
  ).getTerm().getName();
  final mountains = mountainsByTerm[term] ?? ('', '');
  return (term: term, diMountain: mountains.$1, zunMountain: mountains.$2);
}

List<String> collectTianYueDeFromDiaoti(
  ZejiResult result, {
  Set<String> enabledSources = const <String>{'月吊替', '日吊替', '日柱', '时柱'},
}) {
  final branches = const [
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

  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return const [];
  final displayIndex = palaceToDisplay[palace] ?? 4;
  final hits = <String>[];
  final sources =
      <
        ({String setting, String name, String pillarGanzhi, List<String> cells})
      >[
        (
          setting: '月吊替',
          name: '月吊',
          pillarGanzhi: result.monthGanzhi,
          cells: result.monthDiaotiGanzhi,
        ),
        (
          setting: '日吊替',
          name: '日吊',
          pillarGanzhi: result.dayGanzhi,
          cells: result.dayDiaotiGanzhi,
        ),
        (
          setting: '月吊替',
          name: '月替',
          pillarGanzhi: result.monthGanzhi,
          cells: result.monthTiGanzhi,
        ),
        (
          setting: '日吊替',
          name: '日替',
          pillarGanzhi: result.dayGanzhi,
          cells: result.dayTiGanzhi,
        ),
      ];

  for (final source in sources) {
    if (source.pillarGanzhi.length < 2) continue;
    final pillarBranch = source.pillarGanzhi[source.pillarGanzhi.length - 1];
    final branchIndex = branches.indexOf(pillarBranch);
    if (branchIndex < 0) continue;
    final virtues = <({String name, String value})>[
      (name: '天德', value: yueTianDe['天德']![branchIndex]),
      (name: '月德', value: yueTianDe['月德']![branchIndex]),
    ];
    if (!enabledSources.contains(source.setting) ||
        displayIndex >= source.cells.length)
      continue;
    final ganzhis = splitDiaotiCell(source.cells[displayIndex]);
    for (final ganzhi in ganzhis) {
      if (ganzhi.length < 2) continue;
      for (final virtue in virtues) {
        final isBranch = '子丑寅卯辰巳午未申酉戌亥'.contains(virtue.value);
        final actual = isBranch ? ganzhi[ganzhi.length - 1] : ganzhi[0];
        if (actual != virtue.value) continue;
        final label = '${virtue.name}·${source.name}$ganzhi';
        if (!hits.contains(label)) hits.add(label);
      }
    }
  }

  List<({String name, String value})> virtuesFor(String pillarGanzhi) {
    if (pillarGanzhi.length < 2) return const [];
    final branch = pillarGanzhi[pillarGanzhi.length - 1];
    final index = branches.indexOf(branch);
    if (index < 0) return const [];
    return [
      (name: '天德', value: yueTianDe['天德']![index]),
      (name: '月德', value: yueTianDe['月德']![index]),
    ];
  }

  void matchPillar({
    required String setting,
    required String ruleSource,
    required String targetSource,
    required String targetGanzhi,
    required List<({String name, String value})> virtues,
  }) {
    if (!enabledSources.contains(setting) || targetGanzhi.length < 2) return;
    for (final virtue in virtues) {
      final isBranch = '子丑寅卯辰巳午未申酉戌亥'.contains(virtue.value);
      final actual = isBranch
          ? targetGanzhi[targetGanzhi.length - 1]
          : targetGanzhi[0];
      if (actual != virtue.value) continue;
      final label = '${virtue.name}·$ruleSource→$targetSource$targetGanzhi';
      if (!hits.contains(label)) hits.add(label);
    }
  }

  final monthVirtues = virtuesFor(result.monthGanzhi);
  final dayVirtues = virtuesFor(result.dayGanzhi);
  matchPillar(
    setting: '日柱',
    ruleSource: '月支',
    targetSource: '日柱',
    targetGanzhi: result.dayGanzhi,
    virtues: monthVirtues,
  );
  matchPillar(
    setting: '时柱',
    ruleSource: '月支',
    targetSource: '时柱',
    targetGanzhi: result.hourGanzhi,
    virtues: monthVirtues,
  );
  matchPillar(
    setting: '时柱',
    ruleSource: '日支',
    targetSource: '时柱',
    targetGanzhi: result.hourGanzhi,
    virtues: dayVirtues,
  );
  return hits;
}

int computeLevel(
  ZejiResult r,
  ShenJsonModel? yongShenModel,
  List<Map<String, String>> nianMingList, [
  Set<String>? tianYueDeEnabledSources,
]) {
  final tianYueDeHits = collectTianYueDeFromDiaoti(
    r,
    enabledSources:
        tianYueDeEnabledSources ?? const <String>{'月吊替', '日吊替', '日柱', '时柱'},
  );
  r.hasTianYueDe = tianYueDeHits.isNotEmpty;
  r.tianYueDeSources = tianYueDeHits;

  final extNianMing = buildExtendedNianMing(nianMingList, r);
  if (yongShenModel == null || extNianMing.isEmpty) return 1;

  final palace = mountainToPalace(r.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return 1;
  final idx = palaceToDisplay[palace] ?? 4;
  final yearGzs = (idx < r.yearDiaotiGanzhi.length)
      ? splitDiaotiCell(r.yearDiaotiGanzhi[idx])
      : const <String>[];
  final yearTiGzs = (idx < r.yearTiGanzhi.length)
      ? splitDiaotiCell(r.yearTiGanzhi[idx])
      : const <String>[];
  final monthGzs = (idx < r.monthDiaotiGanzhi.length)
      ? splitDiaotiCell(r.monthDiaotiGanzhi[idx])
      : const <String>[];
  final monthTiGzs = (idx < r.monthTiGanzhi.length)
      ? splitDiaotiCell(r.monthTiGanzhi[idx])
      : const <String>[];
  final dayDiaoGzs = (idx < r.dayDiaotiGanzhi.length)
      ? splitDiaotiCell(r.dayDiaotiGanzhi[idx])
      : const <String>[];
  final dayTiGzs = (idx < r.dayTiGanzhi.length)
      ? splitDiaotiCell(r.dayTiGanzhi[idx])
      : const <String>[];

  bool yearHas = false, monthHas = false, dayDiaoHas = false;
  for (final nm in extNianMing) {
    final nmGz = nm['gan']! + nm['zhi']!;
    if (nmGz.length < 2) continue;
    for (final yearGz in [...yearGzs, ...yearTiGzs]) {
      final mr = XingshenDisplayUtils.matchXingshen(
        extNianMing,
        yongShenModel,
        yearGz,
      );
      for (int i = 0; i < mr.count; i++) {
        if (mr.nianMingList[i] == nmGz) {
          yearHas = true;
          break;
        }
      }
    }
    for (final monthGz in [...monthGzs, ...monthTiGzs]) {
      final mr = XingshenDisplayUtils.matchXingshen(
        extNianMing,
        yongShenModel,
        monthGz,
      );
      for (int i = 0; i < mr.count; i++) {
        if (mr.nianMingList[i] == nmGz) {
          monthHas = true;
          break;
        }
      }
    }
    for (final dayDiaoGz in [...dayDiaoGzs, ...dayTiGzs]) {
      final mr = XingshenDisplayUtils.matchXingshen(
        extNianMing,
        yongShenModel,
        dayDiaoGz,
      );
      for (int i = 0; i < mr.count; i++) {
        if (mr.nianMingList[i] == nmGz) {
          dayDiaoHas = true;
          break;
        }
      }
    }
  }

  if (yearHas && !monthHas) return 1;
  if (!yearHas && monthHas) return 2;
  if (!yearHas && !monthHas) return 0;

  bool dayIsStar = false, hourIsStar = false;
  for (final nm in extNianMing) {
    final nmGz = nm['gan']! + nm['zhi']!;
    if (nmGz.length < 2) continue;
    if (r.dayGanzhi.isNotEmpty) {
      final mr = XingshenDisplayUtils.matchXingshen(
        extNianMing,
        yongShenModel,
        r.dayGanzhi,
      );
      for (int i = 0; i < mr.count; i++) {
        if (mr.nianMingList[i] == nmGz) {
          dayIsStar = true;
          break;
        }
      }
    }
    if (r.hourGanzhi.isNotEmpty) {
      final mr = XingshenDisplayUtils.matchXingshen(
        extNianMing,
        yongShenModel,
        r.hourGanzhi,
      );
      for (int i = 0; i < mr.count; i++) {
        if (mr.nianMingList[i] == nmGz) {
          hourIsStar = true;
          break;
        }
      }
    }
  }

  final baseLevel = (dayIsStar && hourIsStar) ? 5 : (dayIsStar ? 4 : 3);

  if (baseLevel < 5) return baseLevel;
  if (!dayDiaoHas) return 5;
  return tianYueDeHits.isNotEmpty ? 6 : 5;
}
