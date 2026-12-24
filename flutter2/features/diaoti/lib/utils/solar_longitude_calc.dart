import 'dart:math' as math;
import 'package:lunar/lunar.dart';
import 'package:lunar/calendar/util/ShouXingUtil.dart';

/// 太阳视黄经计算工具
/// 直接使用lunar库中的ShouXingUtil（寿星天文历），精度与DE440星历相当
/// 对应Python整合程序中的 get_solar_longitude() 函数
class SolarLongitudeCalc {
  /// 核心方法：计算指定DateTime的太阳视黄经（度数）
  /// 对应Python整合程序中的 get_solar_longitude(target_dt)
  /// [dt] 北京时间DateTime
  /// 返回值：太阳视黄经（度数，0-360）
  static double getSolarLongitude(DateTime dt) {
    // 1. DateTime -> Solar -> JulianDay
    final solar = Solar.fromYmdHms(
      dt.year,
      dt.month,
      dt.day,
      dt.hour,
      dt.minute,
      dt.second,
    );
    final jd = solar.getJulianDay();

    // 北京时间 -> UTC（减8小时）
    final jdUtc = jd - 8.0 / 24.0;

    // 儒略世纪数（从J2000.0起）
    final t = (jdUtc - Solar.J2000) / 36525.0;

    // 2. 使用ShouXingUtil计算太阳视黄经（弧度）
    //    saLon(t, -1) 使用全精度VSOP87系数
    final lonRad = ShouXingUtil.saLon(t, -1);

    // 3. 弧度 -> 度数，归一化到0-360
    double lonDeg = lonRad * 180.0 / math.pi;
    lonDeg = lonDeg % 360.0;
    if (lonDeg < 0) lonDeg += 360.0;

    return lonDeg;
  }
}
