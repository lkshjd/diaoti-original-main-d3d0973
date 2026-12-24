/// BaZi (八字) / Four Pillars calculation.
/// Computes year, month, day, hour pillars from Gregorian date + solar terms.
library bazi;

import 'julian.dart';

const List<String> tianGan = ['甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'];
const List<String> diZhi = ['子', '丑', '寅', '卯', '辰', '巳', '午', '未', '申', '酉', '戌', '亥'];
const List<String> shengXiao = ['鼠', '牛', '虎', '兔', '龙', '蛇', '马', '羊', '猴', '鸡', '狗', '猪'];

/// A single pillar: stem + branch
class Pillar {
  final int stem;   // 0=甲, ..., 9=癸
  final int branch; // 0=子, ..., 11=亥

  const Pillar(this.stem, this.branch);

  String get stemChar => tianGan[stem];
  String get branchChar => diZhi[branch];
  String get fullName => '$stemChar$branchChar';
  String get shengXiaoName => shengXiao[branch];

  @override
  String toString() => fullName;
}

/// Four pillars
class BaZi {
  final Pillar year;
  final Pillar month;
  final Pillar day;
  final Pillar hour;

  const BaZi({required this.year, required this.month, required this.day, required this.hour});

  String get fullString => '${year.fullName} ${month.fullName} ${day.fullName} ${hour.fullName}';

  @override
  String toString() => '年$year 月$month 日$day 时$hour';
}

/// Compute BaZi from Gregorian date. [jdUt] is Julian Day UT.
/// [lon] is used for true solar time correction of the hour pillar.
BaZi computeBaZi(DateTime dt, double jdUt, double lon) {
  int y = dt.year;
  int m = dt.month;
  int d = dt.day;
  int h = dt.hour;

  // ---- Year Pillar (年柱) ----
  // Chinese year starts at 立春 (approx Feb 4).
  // If before 立春, use previous year.
  double lichunJd = _lichunJd(y);
  int chineseYear = (jdUt >= lichunJd) ? y : y - 1;
  int yearStem = (chineseYear - 4) % 10;
  if (yearStem < 0) yearStem += 10;
  int yearBranch = (chineseYear - 4) % 12;
  if (yearBranch < 0) yearBranch += 12;

  // ---- Month Pillar (月柱) ----
  // Determine which solar-term month we're in.
  int monthNum = _solarMonth(jdUt, y);
  // Month branch: 寅=0, 卯=1, ..., 丑=11 in our convention
  int monthBranch = (monthNum + 1) % 12; // month 1 -> 寅(2), month 2 -> 卯(3), ...
  if (monthBranch < 0) monthBranch += 12;
    // Month stem determined by year stem
    // Rule: 甲己之年丙作首 (year stem 0,5 -> month 1 stem=2)
    int monthStem = (yearStem % 5) * 2 + 2; // base stem for month 1 (寅月)
    monthStem = (monthStem + (monthNum - 1)) % 10;
  if (monthStem < 0) monthStem += 10;

  // ---- Day Pillar (日柱) ----
  // Sexagenary cycle: base is Jan 1, 1900 = 甲戌 (stem=0, branch=10)
  // Actually: Jan 1, 1900 (JD 2415020.5) is sexagenary day 0
  // Standard formula: sexagenary = floor(JD + 0.5) mod 60, offset to align with known dates
  // Known: 1900-01-01 was a 甲戌 day (cycle day 10)
  // JD of 1900-01-01 00:00 UT = 2415020.5
  // floor(2415020.5 + 0.5) = 2415021
  // 2415021 mod 60 = 21. But 甲戌 should be cycle day 10.
  // Offset: 10 - 21 = -11 → offset 49 (= -11 + 60)
  // So: sexagenaryDay = (floor(JD + 0.5) + 49) % 60
  // Let me use a verified reference: 2000-01-01 = 戊午 (stem=4, branch=6)
  // JD 2000-01-01 00:00 UT = 2451544.5
  // floor(2451544.5 + 0.5) = 2451545
  // 2451545 % 60 = 5. But 戊午 is cycle day 54 (4*12+6=54).
  // Offset: 54 - 5 = 49. Same offset!
  int sexaDay = ((jdUt + 0.5).floor() + 49) % 60;
  if (sexaDay < 0) sexaDay += 60;
  int dayStem = sexaDay % 10;
  int dayBranch = sexaDay % 12;

  // ---- Hour Pillar (时柱) ----
  // Correct for true solar time: longitude offset + equation of time
  final eotMin = _eotMinutes(y, m, d);
  double localHour = h + (lon - 120.0) / 15.0 + eotMin / 60.0;
  if (localHour < 0) localHour += 24;
  if (localHour >= 24) localHour -= 24;

  // 时辰: 子时 = 23:00-00:59, 丑时 = 01:00-02:59, ...
  int hourBranchIdx = ((localHour + 1) ~/ 2).toInt() % 12; // 0=子, 1=丑, ...
  // Hour stem: 甲己还加甲 (day stem 0,5 -> hour stem 0 for 子时)
  int hourStem = (dayStem % 5) * 2; // base for 子时
  hourStem = (hourStem + hourBranchIdx) % 10;
  if (hourStem < 0) hourStem += 10;

  return BaZi(
    year: Pillar(yearStem, yearBranch),
    month: Pillar(monthStem, monthBranch),
    day: Pillar(dayStem, dayBranch),
    hour: Pillar(hourStem, hourBranchIdx),
  );
}

/// Approximate JD of 立春 (Start of Spring) for [year].
/// 立春 is when solar longitude = 315°.
/// Approximation: Feb 4 + small variation.
double _lichunJd(int year) {
  // Use a simple approximation from Meeus
  // 立春 occurs around Feb 4. The exact moment varies.
  // For BaZi year boundary, we only need the day boundary, not the exact time.
  // Approximate: Feb 3-5 depending on year.
  int y = year;
  if (year < 2000) {
    // Before 2000: mostly Feb 4 or 5
    return dateToJulianDayUt([y, 2, 4, 12, 0]); // Feb 4 noon as safe cutoff
  } else {
    // 2000-2100: mostly Feb 3 or 4
    return dateToJulianDayUt([y, 2, 3, 12, 0]);
  }
}

/// Determine the solar-term month number (1-12) for [jdUt] in [year].
/// Month 1 = 寅月 (立春→惊蛰), Month 2 = 卯月 (惊蛰→清明), etc.
int _solarMonth(double jdUt, int year) {
  // Approximate solar term dates for 2020-2030 range
  // Each month starts at: 立春(315°), 惊蛰(345°), 清明(15°), 立夏(45°),
  //   芒种(75°), 小暑(105°), 立秋(135°), 白露(165°), 寒露(195°),
  //   立冬(225°), 大雪(255°), 小寒(285°)
  //
  // We use a table of approximate JD offsets from Jan 1 for each solar term.
  // More precisely, we should compute Sun's longitude and find which 30-degree
  // segment it falls in. But for BaZi, the boundary is exact solar term moments.
  
  // Compute approximate solar longitude
  // Sun's mean longitude: L = 280.466 + 36000.770 * T
  // T = (jdUt - 2451545.0) / 36525.0
  double T = (jdUt - 2451545.0) / 36525.0;
  double meanLon = (280.466 + 36000.770 * T) % 360.0;
  if (meanLon < 0) meanLon += 360.0;
  
  // Add equation of center (approximate)
  double meanAnom = (357.529 + 35999.050 * T) % 360.0;
  if (meanAnom < 0) meanAnom += 360.0;
  double eqCenter = 1.915 * _sinDeg(meanAnom) + 0.020 * _sinDeg(2 * meanAnom);
  double trueLon = (meanLon + eqCenter) % 360.0;
  if (trueLon < 0) trueLon += 360.0;
  
  // Apply precession to get tropical longitude in traditional Chinese system
  // Chinese solar terms use the tropical zodiac: 立春 = Sun at 315° tropical
  
  // Map solar longitude to month (立春=315° is month 1, 惊蛰=345° is month 2, ...)
  // Month number: (solar_lon - 315 + 360) % 360 / 30 + 1
  int monthNum = (((trueLon - 315.0) % 360.0 + 360.0) % 360.0 ~/ 30) + 1;
  if (monthNum < 1) monthNum = 1;
  if (monthNum > 12) monthNum = 12;
  
  return monthNum;
}


/// Spencer equation of time (minutes), used for true solar time hour correction
double _eotMinutes(int year, int month, int day) {
  final doy = _dayOfYear(year, month, day);
  final g = 2.0 * 3.141592653589793 * (doy - 1) / 365.0;
  return 229.18 *
      (0.000075 +
          0.001868 * _cos(g) -
          0.032077 * _sin(g) -
          0.014615 * _cos(2 * g) -
          0.040849 * _sin(2 * g));
}

int _dayOfYear(int year, int month, int day) {
  const cumDays = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  int doy = cumDays[month - 1] + day;
  final leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
  if (month > 2 && leap) doy++;
  return doy;
}

double _sinDeg(double deg) {
  return _sin(deg * 3.141592653589793 / 180.0);
}

double _cosDeg(double deg) {
  return _cos(deg * 3.141592653589793 / 180.0);
}

double _sin(double x) {
  x = x % 6.283185307179586;
  double x2 = x * x;
  return x * (1 - x2 / 6 * (1 - x2 / 20 * (1 - x2 / 42 * (1 - x2 / 72))));
}

double _cos(double x) => _sin(x + 1.5707963267948966);
