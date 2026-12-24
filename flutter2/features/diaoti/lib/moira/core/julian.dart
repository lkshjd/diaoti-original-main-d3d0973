/// Julian Day conversion utilities
/// Based on Jean Meeus' Astronomical Algorithms
library julian;

import 'dart:math';

const int seJulCal = 0;
const int seGregCal = 1;
const int switchYear = 1582;
const int switchMonth = 10;
const int switchDay = 15;
const double switchUt = 2299160.5;
const double halfMinute = 0.5 / (24.0 * 60.0);

double dateToJulianDayUt(List<int> date) {
  final year = date[0], month = date[1], day = date[2];
  final hour = date[3], minute = date[4];
  final dHour = hour + minute / 60.0;
  final calType = (year < switchYear ||
          (year == switchYear &&
              (month < switchMonth || month == switchMonth && day < switchDay)))
      ? seJulCal : seGregCal;
  if (!_checkDate(year, month, day, dHour)) return double.nan;
  // Adjust from midnight-based (chronological) JD to noon-based (astronomical) JD
  // Swiss Ephemeris / Skyfield expect astronomical JD where 0.0 = noon
  return _julDay(year, month, day, dHour, calType) - 0.5;
}

List<int> julianDayUtToDate(double jdUt) {
  final calType = jdUt < switchUt ? seJulCal : seGregCal;
  // Convert astronomical JD (noon-based) to chronological JD (midnight-based) before _revJulDay
  final result = _revJulDay(jdUt + 0.5 + halfMinute, calType);
  final hour = result[3];
  return [result[0].toInt(), result[1].toInt(), result[2].toInt(),
          hour.floor(), ((hour - hour.floor()) * 60.0).floor()];
}

double _julDay(int year, int month, int day, double hour, int calType) {
  final a = ((14 - month) ~/ 12).toDouble();
  final y = year + 4800 - a;
  final m = month + 12 * a - 3;
  if (calType == seGregCal) {
    return day + ((153 * m + 2) ~/ 5).toDouble() + 365 * y +
           (y ~/ 4).toInt() - (y ~/ 100).toInt() + (y ~/ 400).toInt() -
           32045 + hour / 24.0;
  }
  return day + ((153 * m + 2) ~/ 5).toDouble() + 365 * y +
         (y ~/ 4).toInt() - 32083 + hour / 24.0;
}

List<double> _revJulDay(double jd, int calType) {
  double z = jd.floorToDouble(), f = jd - z;
  double a;
  if (calType == seGregCal && z >= 2299161) {
    final alpha = ((z - 1867216.25) / 36524.25).floor();
    a = z + 1 + alpha - (alpha ~/ 4);
  } else a = z;
  final b = a + 1524;
  final c = ((b - 122.1) / 365.25).floorToDouble();
  final d = (365.25 * c).floorToDouble();
  final e = ((b - d) / 30.6001).floorToDouble();
  final day = b - d - (30.6001 * e).floorToDouble() + f;
  final month = e < 14 ? e - 1 : e - 13;
  final year = month > 2 ? c - 4716 : c - 4715;
  return [year, month, day, f * 24.0];
}

bool _checkDate(int year, int month, int day, double hour) =>
    month >= 1 && month <= 12 && day >= 1 && day <= 31 && hour >= 0 && hour < 24;

double deltaT(double jd) {
  final year = (jd - 2451545.0) / 365.25 + 2000.0;
  if (year < -500) {
    final y = (year - 1820) / 100;
    return (-20.0 + 32.0 * y * y) / 86400.0;
  } else if (year < 500) {
    final y = year / 100;
    return (10583.6 - 1014.41 * y + 33.78311 * y * y -
            5.952053 * y * y * y - 0.1798452 * y * y * y * y +
            0.022174192 * y * y * y * y * y +
            0.0090316521 * y * y * y * y * y * y) / 86400.0;
  } else if (year < 1600) {
    final y = (year - 1000) / 100;
    return (1574.2 - 556.01 * y + 71.23472 * y * y +
            0.319781 * y * y * y - 0.8503463 * y * y * y * y -
            0.005050998 * y * y * y * y * y +
            0.0083572073 * y * y * y * y * y * y) / 86400.0;
  } else if (year < 1700) {
    final y = year - 1600;
    return (120.0 - 0.9808 * y - 0.01532 * y * y + y * y * y / 7129.0) / 86400.0;
  } else if (year < 1800) {
    final y = year - 1700;
    return (8.83 + 0.1603 * y - 0.0059285 * y * y +
            0.00013336 * y * y * y - y * y * y * y / 1174000.0) / 86400.0;
  } else if (year < 2000) {
    final y = year - 1900;
    if (year < 1860) {
      return (13.72 - 0.332447 * y + 0.0068612 * y * y +
              0.0041116 * y * y * y - 0.00037436 * y * y * y * y +
              0.0000121272 * y * y * y * y * y -
              0.0000001699 * y * y * y * y * y * y +
              0.000000000875 * y * y * y * y * y * y * y) / 86400.0;
    }
    return (7.62 + 0.5737 * y - 0.251754 * y * y +
            0.01680668 * y * y * y - 0.0004473624 * y * y * y * y +
            y * y * y * y * y / 233174.0) / 86400.0;
  }
  return (62.92 + 0.32217 * (year - 2000) + 0.005589 * (year - 2000) * (year - 2000)) / 86400.0;
}

double utToTt(double jdUt) => jdUt + deltaT(jdUt);
double normalizeDegree(double degree) => ((degree % 360.0) + 360.0) % 360.0;
double degToRad(double deg) => deg * pi / 180.0;
double radToDeg(double rad) => rad * 180.0 / pi;
