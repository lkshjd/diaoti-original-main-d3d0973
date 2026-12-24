/// Chart data model - Core state for astrological chart
library chart_data;

import '../core/constants.dart';
import '../core/calculate.dart';
import '../core/julian.dart';
import '../core/geomag.dart';
import 'chart_mode.dart';

class ChartData {
  List<int> birthDate = [2000, 1, 1, 12, 0];
  String zone = 'GMT';
  double longitude = 0.0;
  double latitude = 0.0;
  String cityName = '';
  String countryName = '';

  double birthJdUt = double.nan;
  double birthJdTt = double.nan;
  double nowJdUt = double.nan;

  List<double> planetLongitudes = List.filled(12, 0.0);
  List<double> planetLatitudes = List.filled(12, 0.0);
  List<double> planetSpeeds = List.filled(12, 0.0);
  List<int> planetSpeedStates = List.filled(12, SpeedState.normal);

  List<double> houseCusps = List.filled(13, 0.0);
  double ascendant = 0.0;
  double mc = 0.0;
  double vertex = 0.0;

  List<double> planetAzimuths = List.filled(12, 0.0);
  double ascAzimuth = 0.0;
  double mcAzimuth = 0.0;

  double magneticShift = 0.0;
  double trueNorthMagneticShift = 0.0;
  String magneticShiftMessage = '';

  double mountainOffset = 0.0;
  double mountainPos = 0.0;
  double ayanamsha = 0.0;

  List<int> elementalCounts = List.filled(4, 0);
  List<int> elementalStateCounts = List.filled(3, 0);

  bool computed = false;

  void setBirthDate(int year, int month, int day, int hour, int minute, String timeZone) {
    birthDate = [year, month, day, hour, minute];
    zone = timeZone;
    computed = false;
  }

  void setLocation(double lon, double lat, String city, String country) {
    longitude = lon;
    latitude = lat;
    cityName = city;
    countryName = country;
    computed = false;
  }

  void setMagneticShift(double val, String? message) {
    magneticShift = val;
    magneticShiftMessage = message ?? '';
    trueNorthMagneticShift = ChartModeState.trueNorth ? magneticShift : 0.0;
    computed = false;
  }

  void setMountainOffset(double offset) {
    mountainOffset = offset;
    mountainPos = offset;
    computed = false;
  }

  void computeChart() {
    if (!_validateInput()) return;
    birthJdUt = dateToJulianDayUt(birthDate);
    if (birthJdUt.isNaN) return;
    _applyTimeZone();
    birthJdTt = utToTt(birthJdUt);
    ayanamsha = _computeAyanamsha();
    _computeMountainPosition();
    if (ChartModeState.autoMagneticDeclination && !ChartModeState.trueNorth) {
      _computeMagneticDeclination();
    }
    computed = true;
  }

  void _applyTimeZone() {
    double offset = _parseZoneOffset(zone);
    birthJdUt -= offset / 24.0;
  }

  double _parseZoneOffset(String tz) {
    tz = tz.toUpperCase().trim();
    if (tz == 'GMT' || tz == 'UTC' || tz == 'Z') return 0.0;
    const Map<String, double> tzOffsets = {
      'ASIA/SHANGHAI': 8.0, 'ASIA/HONG_KONG': 8.0, 'ASIA/MACAU': 8.0, 'ASIA/TAIPEI': 8.0,
      'IST': 5.5, 'CST_CN': 8.0, 'JST': 9.0, 'AEST': 10.0,
    };
    if (tzOffsets.containsKey(tz)) return tzOffsets[tz]!;
    final match = RegExp(r'^([+-])?(\d{1,2}):?(\d{2})?$').firstMatch(tz);
    if (match != null) {
      double hours = double.parse(match.group(2)!);
      double minutes = match.group(3) != null ? double.parse(match.group(3)!) : 0.0;
      double offset = hours + minutes / 60.0;
      if (match.group(1) == '-') offset = -offset;
      return offset;
    }
    return 0.0;
  }

  double _computeAyanamsha() {
    if (!ChartModeState.siderealActive) return 0.0;
    if (ChartModeState.ayanamshaBaseDate != null && ChartModeState.ayanamshaBaseDegree != null) {
      double baseJd = dateToJulianDayUt(ChartModeState.ayanamshaBaseDate!);
      if (!baseJd.isNaN) {
        double yearsSinceBase = (birthJdUt - baseJd) / 365.256363;
        return ChartModeState.ayanamshaBaseDegree! + yearsSinceBase * 0.01397;
      }
    }
    return getMansionAyanamsha(birthJdUt);
  }

  void _computeMagneticDeclination() {
    final date = julianDayUtToDate(birthJdUt);
    final decl = getMagneticShift(date, longitude, latitude);
    setMagneticShift(decl, 'WMM');
  }

  void _computeMountainPosition() {
    mountainPos = 315.0;
    if (mountainPos < 0) mountainPos += 360.0;
  }

  bool _validateInput() {
    if (birthDate[1] < 1 || birthDate[1] > 12) return false;
    if (birthDate[2] < 1 || birthDate[2] > 31) return false;
    if (birthDate[3] < 0 || birthDate[3] > 23) return false;
    if (birthDate[4] < 0 || birthDate[4] > 59) return false;
    if (latitude < -90 || latitude > 90) return false;
    return true;
  }

  String getPlanetMountain(int planetId) {
    if (planetId >= planetLongitudes.length) return '?';
    return getMountain(planetLongitudes[planetId], mountainOffset);
  }

  String getPlanetZodiac(int planetId, {bool full = false}) {
    if (planetId >= planetLongitudes.length) return '?';
    return getZodiac(planetLongitudes[planetId], full: full);
  }

  String get ascMountain => getMountain(ascendant, mountainOffset);
  String get mcMountain => getMountain(mc, mountainOffset);

  String getHouseCuspMountain(int house) {
    if (house < 1 || house > 12) return '?';
    return getMountain(houseCusps[house], mountainOffset);
  }

  String formatChartDegree(double degree, {bool showSecond = true}) {
    bool useMountain = ChartModeState.degreeMode == DegreeMode.mountain;
    return formatDegree(degree, !useMountain, showSecond);
  }

  String formatMountainDegree(double degree) => formatDegree(degree, false, true);

  void tallyElements() {
    elementalCounts = [0, 0, 0, 0];
    elementalStateCounts = [0, 0, 0];
    for (int i = 0; i <= PlanetId.saturn; i++) {
      if (planetLongitudes[i].isNaN) continue;
      elementalCounts[getElementalIndex(planetLongitudes[i])]++;
      elementalStateCounts[getElementalStateIndex(planetLongitudes[i])]++;
    }
  }
}
