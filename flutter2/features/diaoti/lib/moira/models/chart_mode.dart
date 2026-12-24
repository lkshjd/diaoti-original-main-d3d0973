/// Chart mode and state management - 天星择日专用
library chart_mode;

import '../core/constants.dart';

class ChartModeState {
  // 默认：天星择日模式
  static ChartMainMode _chartMode = ChartMainMode.pick;
  static AstroMode _astroMode = AstroMode.natal;
  static bool _trueNorth = false;

  static ChartMainMode get chartMode => _chartMode;
  static set chartMode(ChartMainMode mode) => _chartMode = mode;

  static bool get isTraditional => _chartMode == ChartMainMode.traditional;
  static bool get isSidereal => _chartMode == ChartMainMode.sidereal;
  static bool get isPick => _chartMode == ChartMainMode.pick;
  static bool get isAstro => _chartMode == ChartMainMode.astro;

  static AstroMode get astroMode => _astroMode;
  static set astroMode(AstroMode mode) => _astroMode = mode;

  static bool get isAstroDualRing =>
      _astroMode.value >= AstroMode.transit.value;

  static bool get hasReturnRing =>
      _astroMode.value <= AstroMode.lunarReturn.value &&
      _astroMode != AstroMode.altNatal;

  static bool isMultiple({bool extended = false}) =>
      _astroMode == AstroMode.comparison ||
      _astroMode == AstroMode.relationship ||
      _astroMode == AstroMode.composite ||
      (extended && _astroMode == AstroMode.altNatal);

  static bool get isReturn =>
      _astroMode == AstroMode.solarReturn ||
      _astroMode == AstroMode.lunarReturn;

  static bool singleWheelMode = false;

  // ---- 子正磁北 ----
  static bool get trueNorth => _trueNorth;
  static set trueNorth(bool val) => _trueNorth = val;

  // ---- 择日参数 ----
  static bool pickSiderealMode = false;    // 二十八宿今宿制
  static bool pickHouseMode = true;         // 十二宫位
  static bool pickAdjustMode = false;       // 古法修正
  static DegreeMode degreeMode = DegreeMode.mountain; // 默认：二十四山
  static int houseSystemIndex = 3;          // 默认：Regiomontanus 'R'
  static bool autoMagneticDeclination = true; // 自行修正磁偏

  // ---- 恒星系统 ----
  static int siderealSystemIndex = 1;       // 默认：Lahiri
  static List<int>? ayanamshaBaseDate;
  static double? ayanamshaBaseDegree;

  static bool get siderealActive =>
      _chartMode == ChartMainMode.sidereal ||
      (_chartMode == ChartMainMode.pick && pickSiderealMode) ||
      (_chartMode == ChartMainMode.astro && siderealSystemIndex > 0);

  // ---- 显示 ----
  static bool showHoriz = true;             // 默认：地平动盘
  static bool showCompass = true;
  static bool showFixstar = false;
  static bool showGauquelin = false;
  static bool topocentric = false;
  static int altitude = 0;

  // ---- 状态标签 ----

  /// 盘式名称
  static String get modeName {
    if (_chartMode == ChartMainMode.pick) {
      if (pickSiderealMode) return '天星择日 二十八宿今宿制';
      if (pickHouseMode) return pickAdjustMode ? '天星择日 古法修正' : '天星择日 十二宫位';
      return '天星择日';
    }
    switch (_chartMode) {
      case ChartMainMode.sidereal: return '恒星黄道';
      case ChartMainMode.traditional: return '回归黄道';
      default: return '天星择日';
    }
  }

  /// 宫位系统名
  static String get houseSystemName {
    if (houseSystemIndex < houseSystems.length && houseSystemIndex < houseSystemNames.length) {
      return houseSystems[houseSystemIndex] + ' ' + houseSystemNames[houseSystemIndex];
    }
    return 'R Regiomontanus';
  }

  /// 恒星系统名
  static String get siderealSystemName {
    if (siderealSystemIndex > 0 && siderealSystemIndex < siderealSystems.length) {
      return siderealSystems[siderealSystemIndex];
    }
    return '';
  }

  /// 计算方法
  static String get computationMethod => showHoriz ? '地平动盘' : '黄道静盘';

  /// 北向
  static String get northMode => _trueNorth ? '真北' : '子正磁北';

  /// 度数模式
  static String get degreeModeName => degreeMode == DegreeMode.mountain ? '二十四山' : '黄道度数';
}