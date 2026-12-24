/// 真太阳时工具
///
/// 将钟表时间（北京时间 UTC+8）转换为真太阳时，
/// 用于四柱推算和星体位置计算。
library true_solar_time;

import 'dart:math' as math;

/// 将北京时间调整为真太阳时，返回调整后的 DateTime
///
/// [clockTime] 北京时间（东八区钟表时）
/// [lon] 观测地经度（东经为正）
///
/// 调整包含两部分：
/// 1. 经度偏移：东经 120° 为北京时间基准，每差 1° 偏移 4 分钟
/// 2. 均时差（Spencer 公式）：真太阳日与平太阳日之差，约 -14~+16 分钟
DateTime toTrueSolarTime(DateTime clockTime, double lon) {
  final h = clockTime.hour;
  final m = clockTime.minute;
  final y = clockTime.year;
  final month = clockTime.month;
  final d = clockTime.day;

  // 1. 经度偏移（分钟）
  final lonOffsetMin = (lon - 120.0) * 4.0;

  // 2. 均时差（Spencer 公式）
  final eotMin = _spencerEot(y, month, d);

  // 3. 真太阳分钟数
  final rawMin = h * 60.0 + m + lonOffsetMin + eotMin;
  final dayOffset = (rawMin / 1440.0).floor();
  final adjMin = rawMin - dayOffset * 1440.0;
  final adjH = adjMin ~/ 60;
  final adjM = (adjMin % 60).round();

  return DateTime(y, month, d, adjH, adjM).add(Duration(days: dayOffset));
}

/// Spencer 均时差公式，返回分钟数
double _spencerEot(int year, int month, int day) {
  final doy = _dayOfYear(year, month, day);
  final g = 2.0 * math.pi * (doy - 1) / 365.0;
  return 229.18 *
      (0.000075 +
          0.001868 * math.cos(g) -
          0.032077 * math.sin(g) -
          0.014615 * math.cos(2 * g) -
          0.040849 * math.sin(2 * g));
}

/// 返回一年中的第几天（1-366）
int _dayOfYear(int year, int month, int day) {
  const cumDays = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  int doy = cumDays[month - 1] + day;
  final leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
  if (month > 2 && leap) doy++;
  return doy;
}
