/// 二十四山工具类
///
/// 提供二十四山与洛书九宫的映射关系、度数区间、五行属性、
/// 以及太岁/年破/天官符/地官符的计算逻辑。
library twentyfour_mountains;

import 'dart:math' as math;

/// 二十四山名称（按黄道度数顺序，从子山0°起，每山15°）
const List<String> mountains24 = [
  '子', '癸', '丑', '艮', '寅', '甲', '卯', '乙',
  '辰', '巽', '巳', '丙', '午', '丁', '未', '坤',
  '申', '庚', '酉', '辛', '戌', '乾', '亥', '壬',
];

/// 山名 -> 度数起点 (0-360)
int mountainToDegreeStart(String mountain) {
  final idx = mountains24.indexOf(mountain);
  if (idx < 0) return -1;
  return idx * 15;
}

/// 山名 -> 度数区间 [startDeg, endDeg)
/// 返回盘面度数区间，与 degreeToMountain 一致：山中心在 idx*15°，跨度 ±7.5°
List<double> mountainToDegreeRange(String mountain) {
  final idx = mountains24.indexOf(mountain);
  if (idx < 0) return [-1, -1];
  final center = idx * 15.0;
  final start = ((center - 7.5) % 360 + 360) % 360;
  final end = ((center + 7.5) % 360 + 360) % 360;
  return [start, end];
}

/// 度数 -> 所在山名
String degreeToMountain(double deg) {
  double d = ((deg % 360) + 360) % 360;
  // +7.5° 对齐山中心，与天星择日罗盘悬浮显示一致
  int idx = ((d + 7.5) ~/ 15) % 24;
  return mountains24[idx];
}

/// 山名 -> 对山
const Map<String, String> oppositeMountainMap = {
  '壬': '丙',
  '子': '午',
  '癸': '丁',
  '丑': '未',
  '艮': '坤',
  '寅': '申',
  '甲': '庚',
  '卯': '酉',
  '乙': '辛',
  '辰': '戌',
  '巽': '乾',
  '巳': '亥',
  '丙': '壬',
  '午': '子',
  '丁': '癸',
  '未': '丑',
  '坤': '艮',
  '申': '寅',
  '庚': '甲',
  '酉': '卯',
  '辛': '乙',
  '戌': '辰',
  '乾': '巽',
  '亥': '巳',
};

/// 获取某山的对山；不存在则返回空字符串
String oppositeMountain(String mountain) => oppositeMountainMap[mountain] ?? '';

// ============================================================
// 洛书九宫 -> 三山映射
// 坎(1)=北, 坤(2)=西南, 震(3)=东, 巽(4)=东南,
// 中(5)=无, 乾(6)=西北, 兑(7)=西, 艮(8)=东北, 离(9)=南
// ============================================================

/// 宫号(1-9) -> 所管三山
const Map<int, List<String>> palaceToMountains = {
  1: ['壬', '子', '癸'],   // 坎(北)
  2: ['未', '坤', '申'],   // 坤(西南)
  3: ['甲', '卯', '乙'],   // 震(东)
  4: ['辰', '巽', '巳'],   // 巽(东南)
  5: [],                  // 中宫无山
  6: ['戌', '乾', '亥'],   // 乾(西北)
  7: ['庚', '酉', '辛'],   // 兑(西)
  8: ['丑', '艮', '寅'],   // 艮(东北)
  9: ['丙', '午', '丁'],   // 离(南)
};

/// 山名 -> 所属宫号（1-9，中宫为5）
int mountainToPalace(String mountain) {
  for (final entry in palaceToMountains.entries) {
    if (entry.value.contains(mountain)) return entry.key;
  }
  return -1;
}

/// 宫号 -> 覆盖的度数区间列表（每山15°×3=45°，可能跨360°）
List<List<double>> palaceToDegreeRanges(int palace) {
  final mountains = palaceToMountains[palace] ?? [];
  final ranges = <List<double>>[];
  for (final m in mountains) {
    final r = mountainToDegreeRange(m);
    if (r[0] >= 0) ranges.add(r);
  }
  return ranges;
}

// ============================================================
// 二十四山五行属性（用于日干克山）
// ============================================================

/// 山名 -> 五行
const Map<String, String> mountainElement = {
  // 四正山（子午卯酉）：与卦同五行
  '子': '水',   // 坎
  '午': '火',   // 离
  '卯': '木',   // 震
  '酉': '金',   // 兑
  // 四隅山（乾坤艮巽）：与卦同五行
  '乾': '金',
  '坤': '土',
  '艮': '土',
  '巽': '木',
  // 天干山：天干五行
  '甲': '木', '乙': '木',
  '丙': '火', '丁': '火',
  '庚': '金', '辛': '金',
  '壬': '水', '癸': '水',
  '戊': '土', '己': '土',
  // 地支山：地支五行
  '寅': '木', '申': '金',
  '巳': '火', '亥': '水',
  '辰': '土', '戌': '土',
  '丑': '土', '未': '土',
};

// ============================================================
// 天干/地支五行（通用）
// ============================================================

const Map<String, String> ganElement = {
  '甲': '木', '乙': '木',
  '丙': '火', '丁': '火',
  '戊': '土', '己': '土',
  '庚': '金', '辛': '金',
  '壬': '水', '癸': '水',
};

const Map<String, String> zhiElement = {
  '子': '水', '亥': '水',
  '寅': '木', '卯': '木',
  '巳': '火', '午': '火',
  '申': '金', '酉': '金',
  '辰': '土', '丑': '土', '戌': '土', '未': '土',
};

/// 五行相生：key 生 value
const Map<String, String> wuXingGenerate = {
  '木': '火', '火': '土', '土': '金', '金': '水', '水': '木',
};

/// 五行相克：key 克 value
const Map<String, String> wuXingOvercome = {
  '木': '土', '土': '水', '水': '火', '火': '金', '金': '木',
};

/// 五行相生(反向)：key 被谁生，即生 key 的元素
const Map<String, String> wuXingBornBy = {
  '木': '水', '火': '木', '土': '火', '金': '土', '水': '金',
};

/// 获取字符的五行（天干或地支或山名均可）
String getElement(String char) {
  return ganElement[char] ?? zhiElement[char] ?? mountainElement[char] ?? '';
}

// ============================================================
// 十二地支列表
// ============================================================

const List<String> diZhi12 = [
  '子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥',
];

/// 地支六冲映射
const Map<String, String> diZhiChong = {
  '子': '午', '丑': '未', '寅': '申', '卯': '酉',
  '辰': '戌', '巳': '亥',
  '午': '子', '未': '丑', '申': '寅', '酉': '卯',
  '戌': '辰', '亥': '巳',
};

/// 天干相冲映射（双向）
const Map<String, String> tianGanChong = {
  '甲': '庚', '庚': '甲',
  '乙': '辛', '辛': '乙',
  '丙': '壬', '壬': '丙',
  '丁': '癸', '癸': '丁',
};

// ============================================================
// 太岁 / 年破 / 天官符 / 地官符
// ============================================================

/// 太岁山：年柱地支对应的山（地支山直接同名，如子→子山）
String taiSuiMountain(String yearZhi) => yearZhi;

/// 年破山：与太岁相冲之山（六冲）
String nianPoMountain(String yearZhi) => diZhiChong[yearZhi] ?? '';

/// 天官符山：年支所属三合局的帝旺之位
/// 申子辰合水 → 帝旺在亥 → 亥山
/// 巳酉丑合金 → 帝旺在申 → 申山
/// 寅午戌合火 → 帝旺在巳 → 巳山
/// 亥卯未合木 → 帝旺在寅 → 寅山
const Map<String, String> tianGuanFuMap = {
  '申': '亥', '子': '亥', '辰': '亥',
  '巳': '申', '酉': '申', '丑': '申',
  '寅': '巳', '午': '巳', '戌': '巳',
  '亥': '寅', '卯': '寅', '未': '寅',
};

String tianGuanFuMountain(String yearZhi) => tianGuanFuMap[yearZhi] ?? '';

/// 地官符山：太岁后四辰（顺数第4位）
const Map<String, String> diGuanFuMap = {
  '子': '辰', '丑': '巳', '寅': '午', '卯': '未',
  '辰': '申', '巳': '酉', '午': '戌', '未': '亥',
  '申': '子', '酉': '丑', '戌': '寅', '亥': '卯',
};

String diGuanFuMountain(String yearZhi) => diGuanFuMap[yearZhi] ?? '';

// ============================================================
// 度数区间合并工具
// ============================================================

/// 合并重叠的度数区间
/// 输入: [[start1, end1], [start2, end2], ...] (end可能小于start，表示跨越360°)
/// 输出: 合并后的不重叠区间
List<List<double>> mergeDegreeRanges(List<List<double>> ranges) {
  if (ranges.isEmpty) return [];

  // 展开跨360°的区间为两个[0,360]区间进行处理
  final normalized = <List<double>>[];
  for (final r in ranges) {
    final s = ((r[0] % 360) + 360) % 360;
    final e = ((r[1] % 360) + 360) % 360;
    if (e <= s) {
      // 跨360°: 如 [350, 10]
      normalized.add([s, 360.0]);
      normalized.add([0.0, e]);
    } else {
      normalized.add([s, e]);
    }
  }

  // 按起点排序
  normalized.sort((a, b) => a[0].compareTo(b[0]));

  // 合并
  final merged = <List<double>>[];
  var cur = [normalized[0][0], normalized[0][1]];
  for (int i = 1; i < normalized.length; i++) {
    if (normalized[i][0] <= cur[1]) {
      cur[1] = math.max(cur[1], normalized[i][1]);
    } else {
      merged.add([cur[0], cur[1]]);
      cur = [normalized[i][0], normalized[i][1]];
    }
  }
  merged.add([cur[0], cur[1]]);

  // 首尾跨360°合并: 如果最后一段到360且第一段从0开始，拼成一段
  if (merged.length > 1 && merged.last[1] >= 360 && merged.first[0] <= 0) {
    merged.first[0] = merged.last[0]; // 保留跨360°: [352.5, 7.5]
    merged.removeLast();
  }
  return merged;
}

/// 判断度数是否落在任一区间内
bool isDegreeInRanges(double deg, List<List<double>> ranges) {
  double d = ((deg % 360) + 360) % 360;
  for (final r in ranges) {
    if (r[1] > r[0]) {
      if (d >= r[0] && d < r[1]) return true;
    } else {
      // 跨360°
      if (d >= r[0] || d < r[1]) return true;
    }
  }
  return false;
}

/// 判断干支是否相冲（六冲）
bool isGanZhiChong(String ganzhi1, String ganzhi2) {
  if (ganzhi1.length < 2 || ganzhi2.length < 2) return false;
  final gan1 = ganzhi1[0];
  final gan2 = ganzhi2[0];
  final zhi1 = ganzhi1[ganzhi1.length - 1];
  final zhi2 = ganzhi2[ganzhi2.length - 1];
  // 天干相冲 且 地支相冲，同时满足方为冲
  return tianGanChong[gan1] == gan2 && diZhiChong[zhi1] == zhi2;
}
