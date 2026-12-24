library constants;

/// Moira Flutter - 天星择日
/// Core constants: 24 Mountains, 28 Mansions, Five Elements, House Systems, Zodiac

// ---- 24 Mountains (二十四山) ----
// Order: 子正北(0°) clockwise per Chinese compass
const List<String> mountainNames = [
  '子', '癸', '丑', '艮', '寅', '甲',
  '卯', '乙', '辰', '巽', '巳', '丙',
  '午', '丁', '未', '坤', '申', '庚',
  '酉', '辛', '戌', '乾', '亥', '壬',
];

const List<double> mountainAngles = [
  0.0, 15.0, 30.0, 45.0, 60.0, 75.0,
  90.0, 105.0, 120.0, 135.0, 150.0, 165.0,
  180.0, 195.0, 210.0, 225.0, 240.0, 255.0,
  270.0, 285.0, 300.0, 315.0, 330.0, 345.0,
];

const double mountainBaseOffset = 22.5;

// ---- Orthodox Five Elements (正体五行) ----
// Per Moira full_mountain_main_signs, aligned with mountainNames:
// 子水,癸水,丑土,艮土,寅木,甲木,卯木,乙木,辰土,巽木,巳火,丙火,午火,丁火,未土,坤土,申金,庚金,酉金,辛金,戌土,乾金,亥水,壬水
const List<String> fiveElements = [
  '水', '水', '土', '土', '木', '木',
  '木', '木', '土', '木', '火', '火',
  '火', '火', '土', '土', '金', '金',
  '金', '金', '土', '金', '水', '水',
];

// ---- 12 Zodiac Signs ----
const List<String> zodiacShort = [
  'Ari', 'Tau', 'Gem', 'Can', 'Leo', 'Vir',
  'Lib', 'Sco', 'Sag', 'Cap', 'Aqu', 'Pis',
];

const List<String> zodiacFull = [
  'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo',
  'Libra', 'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces',
];

const List<String> zodiacMarkers = [
  'Ari', 'Tau', 'Gem', 'Can', 'Leo', 'Vir',
  'Lib', 'Sco', 'Sag', 'Cap', 'Aqu', 'Pis',
];

// ---- 28 Lunar Mansions (二十八宿) ----
// Per Moira full_stellar_signs: 娄金,胃土,昴日,毕月,觜火,参水,井木,鬼金,柳土,星日,张月,翼火,轸水,角木,亢金,氐土,房日,心月,尾火,箕水,斗木,牛金,女土,虚日,危月,室火,壁水,奎木
// Widths derived from compass_stellar_names (cumulative degrees, 今宿制)
class LunarMansion {
  final String name;
  final double width; // degrees in modern (今宿) system
  final String rulingPlanet; // ruling five-element planet
  const LunarMansion(this.name, this.width, this.rulingPlanet);
}

const List<LunarMansion> lunarMansions = [
  LunarMansion('角', 12.0, '木'),   // 0: Spica region
  LunarMansion('亢', 9.0, '金'),   // 1
  LunarMansion('氐', 15.0, '土'),  // 2
  LunarMansion('房', 5.0, '日'),   // 3
  LunarMansion('心', 5.0, '月'),   // 4
  LunarMansion('尾', 18.0, '火'),  // 5
  LunarMansion('箕', 11.0, '水'),  // 6
  LunarMansion('斗', 26.0, '木'),  // 7
  LunarMansion('牛', 8.0, '金'),   // 8
  LunarMansion('女', 12.0, '土'),  // 9
  LunarMansion('虚', 10.0, '日'),  // 10
  LunarMansion('危', 17.0, '月'),  // 11
  LunarMansion('室', 16.0, '火'),  // 12
  LunarMansion('壁', 9.0, '水'),   // 13
  LunarMansion('奎', 16.0, '木'),  // 14
  LunarMansion('娄', 12.0, '金'),  // 15
  LunarMansion('胃', 14.0, '土'),  // 16
  LunarMansion('昴', 11.0, '日'),  // 17
  LunarMansion('毕', 16.0, '月'),  // 18
  LunarMansion('觜', 2.0, '火'),   // 19
  LunarMansion('参', 9.0, '水'),   // 20
  LunarMansion('井', 33.0, '木'),  // 21
  LunarMansion('鬼', 4.0, '金'),   // 22
  LunarMansion('柳', 15.0, '土'),  // 23
  LunarMansion('星', 7.0, '日'),   // 24
  LunarMansion('张', 18.0, '月'),  // 25
  LunarMansion('翼', 18.0, '火'),  // 26
  LunarMansion('轸', 17.0, '水'),  // 27
];

// ---- House Systems ----
const List<String> houseSystems = [
  'P', 'K', 'O', 'R', 'C', 'A', 'E', 'V',
  'X', 'H', 'T', 'B', 'M', 'U', 'Y',
];

const List<String> houseSystemNames = [
  'Placidus', 'Koch', 'Porphyrius', 'Regiomontanus', 'Campanus',
  'Equal (Asc)', 'Equal (MC)', 'Vehlow', 'Axial', 'Horizontal',
  'Polich/Page', 'Alcabitius', 'Morinus', 'Krusinski', 'APC',
];

// ---- Speed States ----
const List<String> speedStates = ['', 'R', 'E', 'S', 'I', '-', '+'];

// ---- Four Elements ----
const List<String> elementalNames = ['火', '土', '风', '水'];
const List<String> elementalStates = ['基本', '固定', '变动'];

// ---- Chart Modes ----
enum ChartMainMode {
  traditional(0),
  sidereal(1),
  pick(2),
  astro(3);

  final int value;
  const ChartMainMode(this.value);

  static ChartMainMode fromValue(int v) {
    return ChartMainMode.values.firstWhere(
      (m) => m.value == v,
      orElse: () => ChartMainMode.traditional,
    );
  }
}

// ---- Astro Sub-Modes ----
enum AstroMode {
  natal(0),
  altNatal(1),
  solarReturn(2),
  lunarReturn(3),
  relationship(4),
  composite(5),
  transit(6),
  primaryDirection(7),
  secondaryProgression(8),
  solarArc(9),
  comparison(10),
  numAstro(11);

  final int value;
  const AstroMode(this.value);
}

// ---- Degree Display Mode ----
enum DegreeMode {
  mountain(0),
  zodiac(1);

  final int value;
  const DegreeMode(this.value);

  static DegreeMode fromValue(int v) => v == 1 ? DegreeMode.zodiac : DegreeMode.mountain;
}

// ---- Sidereal Systems ----
const List<String> siderealSystems = [
  'Fagan/Bradley', 'Lahiri', 'De Luce', 'Raman',
  'Ushashashi', 'Krishnamurti', 'Djwhal Khul',
  'Yukteshwar', 'JN Bhasin', 'Babyl/Kugler 1',
  'Babyl/Kugler 2', 'Babyl/Kugler 3', 'Babyl/Huber',
  'Babyl/Eta Piscium', 'Babyl/Aldebaran', 'Babyl/Regulus',
  'Babyl/Spica', 'Hipparchos', 'Sassanian',
  'Galact Center', 'J2000', 'J1900', 'B1950',
];

// ---- Math Constants ----
const double zodiacWidth = 30.0;
const double mountainWidth = 15.0;
const double degreePrecision = 1.0;
const double halfDegreePrecision = 0.5;

// ---- Planet IDs (七政四余) ----
class PlanetId {
  // 七政
  static const int sun = 0;
  static const int moon = 1;
  static const int mercury = 2;
  static const int venus = 3;
  static const int mars = 4;
  static const int jupiter = 5;
  static const int saturn = 6;
  // 四余
  static const int rahu = 7;     // 罗睺 (True Node)
  static const int ketu = 8;     // 计都 (opposite Rahu)
  static const int bo = 9;       // 孛 (Mean Apogee / Lilith)
  static const int qi = 10;      // 气 (placeholder)
  // Other
  static const int fortune = 1000;
  static const int ascendant = 1001;
  static const int mc = 1002;

  static const List<String> planetSymbols = [
    '日', '月', '水', '金', '火', '木', '土', '罗', '计', '孛', '气',
  ];
}

// ---- Speed State Constants ----
class SpeedState {
  static const int normal = 0;
  static const int reverse = 1;
  static const int eclipse = 2;
  static const int stationary = 3;
  static const int invisible = 4;
  static const int slow = 5;
  static const int fast = 6;
}
