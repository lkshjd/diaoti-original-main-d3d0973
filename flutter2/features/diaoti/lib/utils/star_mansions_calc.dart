import 'dart:math' as math;

/// 二十八宿主星黄道经度计算
/// 一比一复刻Python版：使用Hipparcos星表数据 + 岁差修正 + 赤道→黄道坐标转换
class StarMansionsCalc {
  // J2000.0 黄赤交角 (度)
  static const double _obliquityJ2000 = 23.4392911;

  // 28颗主星的Hipparcos数据 (J2000.0 ICRS)
  // 格式: [HIP_ID, RA(度), Dec(度), pmRA(mas/yr), pmDec(mas/yr)]
  // pmRA 已乘以cos(dec)
  static const Map<String, List<double>> _mansionsData = {
    '角': [65474, 201.29824, -11.16131, -42.50, -31.73],
    '亢': [69974, 214.85303, -10.27309, -60.46, -37.84],
    '氐': [72622, 222.71964, -16.04177, -105.69, -69.00],
    '房': [78401, 240.08357, -26.11411, -12.08, -23.96],
    '心': [80763, 245.29719, -25.59281, -10.16, -23.21],
    '尾': [82396, 249.28997, -28.21597, -8.29, -24.05],
    '箕': [88635, 271.45203, -26.99077, 32.67, -124.05],
    '斗': [92041, 281.41397, -26.99077, 35.85, -22.71],
    '牛': [100064, 305.25274, -14.78144, 45.34, -5.01],
    '女': [106278, 325.02263, -9.08817, 31.68, -7.24],
    '虚': [109074, 331.52979, -5.57117, 18.77, -8.21],
    '危': [109864, 334.17971, -0.31965, 17.34, -9.79],
    '室': [113963, 346.19023, 15.20527, 61.10, -42.56],
    '壁': [14328, 46.18792, 28.66078, 22.48, -17.20],
    '奎': [3881, 12.44041, 24.26735, 14.17, -16.23],
    '娄': [8903, 28.66034, 20.80805, 98.74, -110.41],
    '胃': [13165, 42.49585, 27.26078, 12.22, -22.74],
    '昴': [17702, 56.87115, 24.10514, 19.35, -43.11],
    '毕': [21421, 68.98016, 16.50930, 62.78, -189.36],
    '觜': [26207, 83.78458, -2.39973, 0.64, 1.64],
    '参': [25930, 83.00167, -0.29909, 1.67, -0.56],
    '井': [30343, 95.74012, 22.51381, 56.83, -110.81],
    '鬼': [41704, 127.93244, 11.85777, -2.44, -7.23],
    '柳': [42313, 130.07357, -5.99356, -17.30, 22.14],
    '星': [46390, 141.89684, -8.65860, -14.49, 33.25],
    '张': [48356, 148.76556, -36.13725, -15.33, 16.71],
    '翼': [53910, 164.94360, -18.29895, -137.46, 5.65],
    '轸': [59803, 183.95154, -17.54195, -159.58, 22.31],
  };

  /// 计算指定时间二十八宿各主星的黄道经度
  /// [dt] 北京时间DateTime
  /// 返回列表，每项包含 name, lonDeg, width
  static List<MansionResult> calculate(DateTime dt) {
    // 1. 计算从J2000.0到目标时间的年数
    // J2000.0 = 2000-01-01 12:00 TT ≈ 2000-01-01 11:58:55.816 UTC
    final j2000 = DateTime.utc(2000, 1, 1, 12, 0, 0);
    // 北京时间转UTC
    final dtUtc = dt.subtract(const Duration(hours: 8));
    final deltaYears =
        dtUtc.difference(j2000).inMilliseconds / 1000.0 / 86400.0 / 365.25;

    // 2. 计算目标历元的黄赤交角
    final t = deltaYears / 100.0; // 儒略世纪
    final obliquity =
        _obliquityJ2000 -
        0.013004167 * t -
        1.639e-7 * t * t +
        5.036e-7 * t * t * t;
    final oblRad = obliquity * math.pi / 180.0;

    // 3. 岁差参数 (IAU 2006, 简化)
    final zetaA =
        (0.6406161 * t + 0.0000839 * t * t + 0.0000050 * t * t * t) *
        math.pi /
        180.0;
    final zA =
        (0.6406161 * t + 0.0003041 * t * t + 0.0000051 * t * t * t) *
        math.pi /
        180.0;
    final thetaA =
        (0.5567530 * t - 0.0001185 * t * t - 0.0000116 * t * t * t) *
        math.pi /
        180.0;

    List<MansionResult> results = [];

    for (var entry in _mansionsData.entries) {
      final name = entry.key;
      final data = entry.value;
      final raJ2000 = data[1]; // 度
      final decJ2000 = data[2]; // 度
      final pmRA = data[3]; // mas/yr (已含cos(dec))
      final pmDec = data[4]; // mas/yr

      // 4. 自行修正
      final ra0 = (raJ2000 + pmRA * deltaYears / 3600000.0) * math.pi / 180.0;
      final dec0 =
          (decJ2000 + pmDec * deltaYears / 3600000.0) * math.pi / 180.0;

      // 5. 岁差修正 (刚体旋转)
      final cosD0 = math.cos(dec0);
      final sinD0 = math.sin(dec0);
      final cosRA0Z = math.cos(ra0 + zetaA);
      final sinRA0Z = math.sin(ra0 + zetaA);
      final cosTheta = math.cos(thetaA);
      final sinTheta = math.sin(thetaA);

      final a = cosD0 * sinRA0Z;
      final b = cosTheta * cosD0 * cosRA0Z - sinTheta * sinD0;
      final c = sinTheta * cosD0 * cosRA0Z + cosTheta * sinD0;

      double ra = math.atan2(a, b) + zA;
      double dec = math.asin(c.clamp(-1.0, 1.0));

      // 6. 赤道坐标 → 黄道坐标
      final sinRA = math.sin(ra);
      final cosRA = math.cos(ra);
      final tanDec = math.tan(dec);
      final cosObl = math.cos(oblRad);
      final sinObl = math.sin(oblRad);

      double eclLon = math.atan2(sinRA * cosObl + tanDec * sinObl, cosRA);
      eclLon = eclLon * 180.0 / math.pi;
      eclLon = eclLon % 360.0;
      if (eclLon < 0) eclLon += 360.0;

      results.add(MansionResult(name: name, lonDeg: eclLon, width: 0));
    }

    // 7. 按黄经排序并计算宿距
    results.sort((a, b) => a.lonDeg.compareTo(b.lonDeg));
    for (int i = 0; i < results.length; i++) {
      final next = results[(i + 1) % results.length];
      double width = next.lonDeg - results[i].lonDeg;
      if (width < 0) width += 360;
      results[i] = MansionResult(
        name: results[i].name,
        lonDeg: results[i].lonDeg,
        width: width,
      );
    }

    return results;
  }
}

/// 二十八宿计算结果
class MansionResult {
  final String name;
  final double lonDeg;
  final double width;

  MansionResult({
    required this.name,
    required this.lonDeg,
    required this.width,
  });
}
