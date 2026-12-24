/// Core calculation engine for Chinese astrology
library calculate;

import 'constants.dart';
import 'julian.dart';

String getZodiac(double degree, {bool full = false}) {
  int index = (degree / zodiacWidth).floor();
  if (index < 0) index = 0;
  if (index >= 12) index = 11;
  return full ? zodiacFull[index] : zodiacShort[index];
}

int getZodiacShift(String sign, double degree) {
  int index = (degree / zodiacWidth).floor();
  for (int i = 0; i < zodiacShort.length; i++) {
    if (zodiacShort[i] == sign) {
      int gap = index - i;
      if (gap < 0) gap += 12;
      return gap;
    }
  }
  return 0;
}

String getMountain(double degree, [double mountainOffset = 0.0]) {
  double val = degree - mountainBaseOffset + mountainOffset;
  if (val < 0.0) val += 360.0;
  int index = (val / mountainWidth).floor();
  if (index < 0) index = 0;
  if (index >= 24) index = 23;
  return mountainNames[index];
}

int getMountainIndex(double degree, [double mountainOffset = 0.0]) {
  double val = degree - mountainBaseOffset + mountainOffset;
  if (val < 0.0) val += 360.0;
  int index = (val / mountainWidth).floor();
  if (index < 0) index = 0;
  if (index >= 24) index = 23;
  return index;
}

double getMountainCenter(int index) => mountainAngles[index % 24];

double getMountainBearing(int index) => mountainAngles[index % 24];

String getFiveElement(double degree) {
  int index = getMountainIndex(degree);
  return fiveElements[index];
}

int getElementalIndex(double degree) {
  return ((degree / zodiacWidth).floor()) % 4;
}

int getElementalStateIndex(double degree) {
  return ((degree / zodiacWidth).floor()) % 3;
}

String formatDegree(double degree, bool useSign, bool showSecond) {
  if (degree.isNaN) return '?invalid?';
  double val = degree;
  String str;

  if (useSign) {
    int index = (val / zodiacWidth).floor();
    val -= index * zodiacWidth;
    str = _twoDigit(val.floor()) + zodiacMarkers[index];
  } else {
    val -= mountainBaseOffset;
    if (val < 0.0) val += 360.0;
    int index = (val / mountainWidth).floor();
    val = mountainWidth + index * mountainWidth - val;
    str = (val >= 9.995 ? '*' : _twoDigit(val.floor())) + mountainNames[index];
  }

  if (showSecond) {
    double minutes = (val - val.floor()) * 60.0;
    str += minutes >= 9.95 ? '\u00b0*\u2019' : '\u00b0' + _twoDigit(minutes.floor()) + '\u2019';
  } else {
    str += '\u00b0';
  }

  return str;
}

String formatDegreeFull(double degree, bool useMountain, bool showSecond) {
  String mountainStr = formatDegree(degree, false, showSecond);
  String zodiacStr = formatDegree(degree, true, showSecond);
  return useMountain ? '$mountainStr $zodiacStr' : '$zodiacStr $mountainStr';
}

String formatDegreeAzimuth(double degree, bool showSecond) {
  double az = normalizeDegree(degree);
  return formatDegree(az, false, showSecond);
}

String formatLongLatitude(double degree, bool isLongitude, bool showSecond, bool useNsew) {
  String dir;
  if (isLongitude) {
    dir = degree >= 0 ? (useNsew ? 'E' : '\u4e1c') : (useNsew ? 'W' : '\u897f');
  } else {
    dir = degree >= 0 ? (useNsew ? 'N' : '\u5317') : (useNsew ? 'S' : '\u5357');
  }
  double absVal = degree.abs();
  int deg = absVal.floor();
  double min = (absVal - deg) * 60.0;
  int minInt = min.floor();
  if (showSecond) {
    int sec = ((min - minInt) * 60.0).floor();
    return '$deg\u00b0$minInt\u2019$sec\u201d$dir';
  }
  return '$deg\u00b0$minInt\u2019$dir';
}

List<Object> getLunarMansion(double degree) {
  double pos = normalizeDegree(degree);
  double cumulative = 0.0;
  for (int i = 0; i < lunarMansions.length; i++) {
    cumulative += lunarMansions[i].width;
    if (pos < cumulative) {
      double within = lunarMansions[i].width - (cumulative - pos);
      return [i, lunarMansions[i].name, within];
    }
  }
  double within = lunarMansions[0].width - (cumulative - 360.0 - pos);
  return [0, lunarMansions[0].name, within];
}

double getMansionAyanamsha(double jdUt) => _calcLahiriAyanamsha(jdUt);

double _calcLahiriAyanamsha(double jdUt) {
  return 23.85 + 0.014 * (jdUt - 2451545.0) / 365.25;
}

bool isValid(double degree) => !degree.isNaN && degree != double.minPositive;

String _twoDigit(int n) => n < 10 ? '0$n' : '$n';

double normalizeAngle(double angle) => ((angle % 360.0) + 360.0) % 360.0;
