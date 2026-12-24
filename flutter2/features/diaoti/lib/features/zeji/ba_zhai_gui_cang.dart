import '../../utils/twentyfour_mountains.dart';

const Map<String, String> baZhaiGuaCodes = {
  '乾': '111',
  '坤': '000',
  '艮': '100',
  '兑': '011',
  '坎': '010',
  '离': '101',
  '震': '001',
  '巽': '110',
};

const Map<String, String> _guaNamesByCode = {
  '111': '乾',
  '000': '坤',
  '100': '艮',
  '011': '兑',
  '010': '坎',
  '101': '离',
  '001': '震',
  '110': '巽',
};

const Map<String, String> _stemGuaCodes = {
  '甲': '111',
  '壬': '111',
  '乙': '000',
  '癸': '000',
  '丙': '100',
  '丁': '011',
  '戊': '010',
  '己': '101',
  '庚': '001',
  '辛': '110',
};

const Map<String, String> _branchGuaCodes = {
  '戌': '111',
  '亥': '111',
  '未': '000',
  '申': '000',
  '丑': '100',
  '寅': '100',
  '酉': '011',
  '子': '010',
  '午': '101',
  '卯': '001',
  '辰': '110',
  '巳': '110',
};

const Map<int, String> _palaceGuaNames = {
  1: '坎',
  2: '坤',
  3: '震',
  4: '巽',
  6: '乾',
  7: '兑',
  8: '艮',
  9: '离',
};

const Map<String, ({String star, String grade, bool auspicious})>
baZhaiYouXing = {
  '艮': (star: '生气', grade: '大吉', auspicious: true),
  '兑': (star: '天医', grade: '次吉', auspicious: true),
  '乾': (star: '延年', grade: '中吉', auspicious: true),
  '坤': (star: '伏位', grade: '小吉', auspicious: true),
  '巽': (star: '五鬼', grade: '大凶', auspicious: false),
  '离': (star: '六煞', grade: '次凶', auspicious: false),
  '震': (star: '祸害', grade: '小凶', auspicious: false),
  '坎': (star: '绝命', grade: '极凶', auspicious: false),
};

String xorGuaCodes(Iterable<String> codes) {
  var value = 0;
  var found = false;
  for (final code in codes) {
    if (!_guaNamesByCode.containsKey(code)) continue;
    value ^= int.parse(code, radix: 2);
    found = true;
  }
  return found ? value.toRadixString(2).padLeft(3, '0') : '';
}

String guaCodeFromGanzhi(String ganzhi) {
  if (ganzhi.length < 2) return '';
  final stem = _stemGuaCodes[ganzhi[0]];
  final branch = _branchGuaCodes[ganzhi[ganzhi.length - 1]];
  if (stem == null || branch == null) return '';
  return xorGuaCodes([stem, branch]);
}

String guaCodeFromFourPillars(Iterable<String> pillars) {
  final characterCodes = <String>[];
  for (final pillar in pillars) {
    if (pillar.length < 2) continue;
    final stem = _stemGuaCodes[pillar[0]];
    final branch = _branchGuaCodes[pillar[pillar.length - 1]];
    if (stem != null) characterCodes.add(stem);
    if (branch != null) characterCodes.add(branch);
  }
  return xorGuaCodes(characterCodes);
}

String guaNameFromCode(String code) => _guaNamesByCode[code] ?? '';

String guaNameFromMountain(String mountain) =>
    _palaceGuaNames[mountainToPalace(mountain)] ?? '';

class BaZhaiGuiCangResult {
  final String sittingGua;
  final String directionGua;
  final String timeGua;
  final String mingGua;
  final String resultGua;
  final String star;
  final String grade;
  final bool auspicious;

  const BaZhaiGuiCangResult({
    required this.sittingGua,
    required this.directionGua,
    required this.timeGua,
    required this.mingGua,
    required this.resultGua,
    required this.star,
    required this.grade,
    required this.auspicious,
  });
}

BaZhaiGuiCangResult? calculateBaZhaiGuiCang({
  required String sittingGua,
  required String mountain,
  required List<String> timePillars,
  String mingGuaCode = '',
  bool useMingGua = false,
}) {
  final sittingCode = baZhaiGuaCodes[sittingGua];
  final directionGua = guaNameFromMountain(mountain);
  final directionCode = baZhaiGuaCodes[directionGua];
  final timeGuaCode = guaCodeFromFourPillars(timePillars);
  if (sittingCode == null || directionCode == null || timeGuaCode.isEmpty) {
    return null;
  }
  final actualMingGuaCode =
      useMingGua && _guaNamesByCode.containsKey(mingGuaCode) ? mingGuaCode : '';
  final resultCode = xorGuaCodes([
    sittingCode,
    directionCode,
    timeGuaCode,
    if (actualMingGuaCode.isNotEmpty) actualMingGuaCode,
  ]);
  final resultGua = guaNameFromCode(resultCode);
  final youXing = baZhaiYouXing[resultGua];
  if (youXing == null) return null;
  return BaZhaiGuiCangResult(
    sittingGua: sittingGua,
    directionGua: directionGua,
    timeGua: guaNameFromCode(timeGuaCode),
    mingGua: guaNameFromCode(actualMingGuaCode),
    resultGua: resultGua,
    star: youXing.star,
    grade: youXing.grade,
    auspicious: youXing.auspicious,
  );
}
