/// Swiss Ephemeris wrapper for Dart
library swisseph;

import 'dart:math' as math;

class SweConst {
  static const int seEcl2hor = 0;
  static const int seEqu2hor = 1;
  static const int seHor2equ = 2;
  static const int seflgSwieph = 2;
  static const int seflgMoseph = 4;
  static const int seflgTopoctr = 32768;
  static const int seflgSidereal = 65536;
  static const int seflgSpeed = 256;
  static const int seSidmFaganBradley = 0;
  static const int seSidmLahiri = 1;
  static const int seSidmUser = 255;
  static const int seSun = 0;
  static const int seMoon = 1;
  static const int seMercury = 2;
  static const int seVenus = 3;
  static const int seMars = 4;
  static const int seJupiter = 5;
  static const int seSaturn = 6;
  static const int seFortune = 1000;
  static const int seAsc = 1001;
  static const int seMc = 1002;
  static int get seHsysPlacidus => 'P'.codeUnitAt(0);
  static int get seHsysKoch => 'K'.codeUnitAt(0);
  static int get seHsysRegiomontanus => 'R'.codeUnitAt(0);
  static int get seHsysCampanus => 'C'.codeUnitAt(0);
  static int get seHsysEqual => 'A'.codeUnitAt(0);
  static int get seHsysHoriz => 'H'.codeUnitAt(0);
}


class SwissEph {
  int epheFlag = SweConst.seflgSwieph | SweConst.seflgSpeed;
  bool siderealMode = false;

  void sweSetSidMode(int sidMode, double t0, double ayanT0) {
    siderealMode = true;
    epheFlag |= SweConst.seflgSidereal;
  }

  List<double> sweCalc(double jdUt, int planetId, int flag) {
    double t = (jdUt - 2451545.0) / 36525.0;
    switch (planetId) {
      case 0: return _planetPos(t, 0);   // Sun
      case 1: return _planetPos(t, 1);   // Moon
      case 2: return _planetPos(t, 2);   // Mercury
      case 3: return _planetPos(t, 3);   // Venus
      case 4: return _planetPos(t, 4);   // Mars
      case 5: return _planetPos(t, 5);   // Jupiter
      case 6: return _planetPos(t, 6);   // Saturn
      case 7: return _planetPos(t, 7);   // Uranus
      case 8: return _planetPos(t, 8);   // Neptune
      case 9: return _planetPos(t, 9);   // Pluto
      case 10: return _planetPos(t, 10); // Mean Node
      default: return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
    }
  }

  List<double> _planetPos(double t, int planet) {
    switch (planet) {
      case 0:  return _planetPosSun(t);
      case 1:  return _planetPosMoon(t);
      case 2:  return _planetPosGeo(t, 252.250906, 149472.674586, 174.794787, 149472.515055, 0.20563175, 0.387099, 4.092);
      case 3:  return _planetPosGeo(t, 181.979801,  58519.213030,  50.407094,  58519.163989, 0.00677192, 0.723336, 1.602);
      case 4:  return _planetPosGeo(t, 355.433000,  19141.696447,  19.390198,  19140.568193, 0.09340065, 1.523679, 0.524);
      case 5:  return _planetPosGeo(t,  34.351484,   3036.302789,  19.650592,   3034.986706, 0.04838624, 5.202603, 0.083);
      case 6:  return _planetPosGeo(t,  50.077471,   1223.511069, 316.964511,   1222.265365, 0.05415060, 9.554909, 0.034);
      case 7:  return _planetPosGeo(t, 314.0550, 428.4670, 195.0, 427.0, 0.0473, 19.21845, 0.012);
      case 8:  return _planetPosGeo(t, 304.3487, 218.4862, 270.0, 218.0, 0.00859, 30.11039, 0.006);
      case 9:  return _planetPosGeo(t, 251.0, 145.0, 180.0, 144.0, 0.2488, 39.543, 0.004);
      case 10: return _planetPosMean(t, 125.0445, -1934.1363, 0.002569, -0.053);
      default: return [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
    }
  }

  // ---- Planet position helpers ----

  List<double> _planetPosSun(double t) {
    return [normalizeDegree(sunLongitude(t)), 0.0, 1.000001, 0.9856, 0.0, 0.0];
  }

  List<double> _planetPosMoon(double t) {
    return [normalizeDegree(_moonLongitudeMeeus(t)), 0.0, 0.002569, 13.176, 0.0, 0.0];
  }

  /// 日心 → 地心转换的行星位置（Meeus 平均轨道根数 + 开普勒方程）
  List<double> _planetPosGeo(double t, double L0, double L1, double M0, double M1, double e, double a, double spd) {
    // Earth position (heliocentric)
    double earthHelioLon = normalizeDegree(sunLongitude(t) + 180.0);
    double earthDist = 1.000001;

    // Mean anomaly + equation of center
    double M = normalizeDegree(M0 + M1 * t);
    double e2 = e * e, e3 = e2 * e;
    double c = (2*e - 0.25*e3) * sinDeg(M)
            + 1.25*e2 * sinDeg(2*M)
            + 13.0/12.0*e3 * sinDeg(3*M);

    double helioLon = normalizeDegree(L0 + L1 * t + radToDeg(c));
    double helioDist = a * (1 - e2) / (1 + e * cosDeg(M + radToDeg(c)));

    // heliocentric → geocentric (vector subtraction)
    double px = helioDist * cosDeg(helioLon);
    double py = helioDist * sinDeg(helioLon);
    double ex = earthDist * cosDeg(earthHelioLon);
    double ey = earthDist * sinDeg(earthHelioLon);

    double geoLon = normalizeDegree(atan2Deg(py - ey, px - ex));
    return [geoLon, 0.0, helioDist, spd, 0.0, 0.0];
  }

  List<double> _planetPosMean(double t, double L0, double L1, double dist, double spd) {
    return [normalizeDegree(L0 + L1 * t), 0.0, dist, spd, 0.0, 0.0];
  }

  /// Moon longitude: Meeus low-precision (Ch.47), accuracy ~0.1°
  double _moonLongitudeMeeus(double t) {
    double Lp = 218.3164591 + 481267.88134236*t - 0.0013268*t*t;
    double D  = 297.8502042 + 445267.1115168*t - 0.0016300*t*t;
    double M  = 357.5291092 + 35999.0502909*t - 0.0001536*t*t;
    double Mp = 134.9634114 + 477198.8676313*t + 0.0089970*t*t;
    double F  = 93.2720993 + 483202.0175273*t - 0.0034029*t*t;

    double corr = 0.0;
    corr += 6.289 * sinDeg(Mp);
    corr += 1.274 * sinDeg(2*D - Mp);
    corr += 0.658 * sinDeg(2*D);
    corr += 0.214 * sinDeg(2*Mp);
    corr -= 0.186 * sinDeg(M);
    corr -= 0.114 * sinDeg(2*F);
    corr += 0.059 * sinDeg(2*D - 2*Mp);
    corr -= 0.057 * sinDeg(2*D - M - Mp);
    corr += 0.053 * sinDeg(2*D + Mp);
    corr += 0.046 * sinDeg(2*D - M);
    corr += 0.041 * sinDeg(Mp - M);
    corr -= 0.035 * sinDeg(D);
    corr -= 0.031 * sinDeg(Mp + M);
    corr -= 0.015 * sinDeg(2*F - 2*D);
    corr += 0.011 * sinDeg(Mp - 4*D);

    return Lp + corr;
  }


  List<double> sweHouses(double jdUt, double lat, double lon, int hsys) {
    double asc = approximateAscendant(jdUt, lat, lon);
    double mc = approximateMc(jdUt, lat, lon);
    List<double> cusps = List.filled(13, 0.0);
    for (int i = 1; i <= 12; i++) {
      cusps[i] = normalizeDegree(asc + (i - 1) * 30.0);
    }
    return [...cusps, asc, mc, 0, 0, 0, 0, 0, 0, 0];
  }

  double sweTimeEqu(double jdUt) {
    // Extract calendar year/month/day from JD
    double jd = jdUt + 0.5; int Z = jd.toInt(); double F = jd - Z;
    int A = Z; if (Z >= 2299161) { int alpha = ((Z - 1867216.25) / 36524.25).toInt(); A = Z + 1 + alpha - (alpha / 4).toInt(); }
    int B = A + 1524; int C = ((B - 122.1) / 365.25).toInt(); int D = (365.25 * C).toInt();
    int E = ((B - D) / 30.6001).toInt(); int day = (B - D - (30.6001 * E).toInt() + F).toInt();
    int month = E - 1; if (E > 13) month = E - 13;
    int year = (month < 3) ? C - 4715 : C - 4716;
    // Day of year
    const cumDays = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    int doy = cumDays[month - 1] + day;
    if (month > 2 && ((year % 4 == 0 && year % 100 != 0) || year % 400 == 0)) doy++;
    // Spencer EOT formula
    double g = 2 * 3.141592653589793 * (doy - 1) / 365.0;
    double eotMin = 229.18 * (0.000075 + 0.001868 * _cos(g) - 0.032077 * _sin(g)
        - 0.014615 * _cos(2 * g) - 0.040849 * _sin(2 * g));
    return eotMin / 1440.0;
  }


  double sweGetAyanamsaUt(double jdUt) {
    double t = (jdUt - 2451545.0) / 36525.0;
    return 23.85 + 0.014 * t;
  }

  void sweClose() {}

  double sunLongitude(double t) {
    double m = 357.5291 + 35999.0503 * t - 0.0001559 * t * t;
    double l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t;
    double c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * sinDeg(m) +
               (0.019993 - 0.000101 * t) * sinDeg(2 * m) +
               0.000289 * sinDeg(3 * m);
    return normalizeDegree(l0 + c);
  }



  double approximateAscendant(double jdUt, double lat, double lon) {
    double t = (jdUt - 2451545.0) / 36525.0;
    double lst = localSiderealTime(jdUt, lon);
    double obl = 23.439291 - 0.0130042 * t;
    return normalizeDegree(atan2Deg(
      cosDeg(lst),
      -(sinDeg(obl) * tanDeg(lat) + cosDeg(obl) * sinDeg(lst))
    ));
  }

  double approximateMc(double jdUt, double lat, double lon) {
    double lst = localSiderealTime(jdUt, lon);
    return normalizeDegree(atan2Deg(sinDeg(lst), cosDeg(lst)));
  }

  double localSiderealTime(double jdUt, double lon) {
    double t = (jdUt - 2451545.0) / 36525.0;
    double gmst = 280.46061837 + 360.98564736629 * (jdUt - 2451545.0) +
                  0.000387933 * t * t - t * t * t / 38710000.0;
    return normalizeDegree(gmst + lon);
  }

  double sinDeg(double d) => _sin(degToRad(d));
  double cosDeg(double d) => _cos(degToRad(d));
  double tanDeg(double d) => _sin(degToRad(d)) / _cos(degToRad(d));
  double atan2Deg(double y, double x) => radToDeg(_atan2(y, x));
  double asinDeg(double x) => radToDeg(_asin(x.clamp(-1.0, 1.0)));

  double obliquity(double jdUt) {
    double t = (jdUt - 2451545.0) / 36525.0;
    return 23.439291 - 0.0130042 * t - 1.64e-7 * t * t + 5.04e-7 * t * t * t;
  }

  /// Convert ecliptic to horizontal coordinates (swe_azalt SE_ECL2HOR)
  /// xin: [longitude, latitude, distance, speedLon, speedLat, speedDist]
  /// xaz: output [azimuth (south=0), true_altitude, apparent_altitude]
  void sweAzalt(double jdUt, int coordFlag, List<double> geoPos,
      double pressure, double temp, List<double> xin, List<double> xaz) {
    double eclLon = xin[0];
    double eclLat = xin[1];
    double obsLon = geoPos[0];
    double obsLat = geoPos[1];
    double eps = obliquity(jdUt);
    double sinEps = sinDeg(eps), cosEps = cosDeg(eps);
    double sinLon = sinDeg(eclLon), cosLon = cosDeg(eclLon);
    double sinLat = sinDeg(eclLat), cosLat = cosDeg(eclLat);

    // Ecliptic -> Equatorial
    double y = sinLon * cosEps - (eclLat != 0 ? sinLat * sinEps / cosLat : 0);
    double ra = atan2Deg(y, cosLon);
    double dec = asinDeg(sinLat * cosEps + cosLat * sinEps * sinLon);

    // Equatorial -> Horizontal
    double lst = localSiderealTime(jdUt, obsLon);
    double ha = normalizeDegree(lst - ra);
    double sinHa = sinDeg(ha), cosHa = cosDeg(ha);
    double sinDec = sinDeg(dec), cosDec = cosDeg(dec);
    double sinObs = sinDeg(obsLat), cosObs = cosDeg(obsLat);

    double az = atan2Deg(sinHa, cosHa * sinObs - tanDeg(dec) * cosObs);
    double alt = asinDeg(sinObs * sinDec + cosObs * cosDec * cosHa);
    xaz[0] = normalizeDegree(az + 180.0);
    xaz[1] = alt;
    xaz[2] = alt;
  }

  double _sin(double x) {
    return math.sin(x);
  }
  double _cos(double x) => math.cos(x);
  // Use native dart:math functions (accurate) instead of approximations
  double _atan2(double y, double x) => math.atan2(y, x);
  double _asin(double x) => math.asin(x.clamp(-1.0, 1.0));
}

double normalizeDegree(double d) => ((d % 360.0) + 360.0) % 360.0;
double degToRad(double d) => d * 3.141592653589793 / 180.0;
double radToDeg(double r) => r * 180.0 / 3.141592653589793;
