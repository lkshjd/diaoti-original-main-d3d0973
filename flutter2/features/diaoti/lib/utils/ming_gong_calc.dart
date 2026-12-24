import 'package:lunar/lunar.dart';

/// 命宫推算工具类
///
/// 根据出生年份天干、月份和时辰，推算命宫
/// 核心逻辑：
/// 1. 从子位起正月，逆时针数到出生月份 → 求【生月落宫位】
/// 2. 以生月落宫位起生时，顺时针数到卯位 → 求【命宫地支】
/// 3. 五虎遁计算命宫天干：年干 → 正月天干 → 顺数到命宫地支
class MingGongCalc {
  /// 10天干固定序列
  static const List<String> ganList = [
    '甲', '乙', '丙', '丁', '戊', '己', '庚', '辛', '壬', '癸'
  ];

  /// 12地支固定序列（子位为起点）
  static const List<String> zhiList = [
    '子', '丑', '寅', '卯', '辰', '巳',
    '午', '未', '申', '酉', '戌', '亥'
  ];

  /// 子位索引
  static const int ziIndex = 0;

  /// 卯位索引
  static const int maoIndex = 3;

  /// 寅位索引（用于五虎遁）
  static const int yinIndex = 2;

  /// 地支总数
  static const int zhiCount = 12;

  /// 天干总数
  static const int ganCount = 10;

  /// 五虎遁核心映射（年干 → 正月(寅)的天干）
  /// 口诀：甲己之年丙作首，乙庚之年戊为头，丙辛必定寻庚起，丁壬壬位顺行流，戊癸甲寅好追求
  static const Map<String, String> wuhuDun = {
    '甲': '丙', '己': '丙',
    '乙': '戊', '庚': '戊',
    '丙': '庚', '辛': '庚',
    '丁': '壬', '壬': '壬',
    '戊': '甲', '癸': '甲',
  };

  /// 计算命宫
  ///
  /// [nianGan] 出生年份天干 (甲/乙/丙/丁/戊/己/庚/辛/壬/癸)
  /// [lunarMonth] 出生农历月份 (1-12，正月=1，腊月=12)
  /// [birthTimeZhi] 出生时辰地支 (子/丑/寅/卯/辰/巳/午/未/申/酉/戌/亥)
  /// 返回: 完整命宫干支字符串，如 "丙寅"
  static String calculateMingGong(String nianGan, int lunarMonth, String birthTimeZhi) {
    // ========== 步骤1：计算命宫地支 ==========
    // 从子位起正月，逆时针数到出生月份
    int shengyueSteps = lunarMonth - 1;
    int shengyueIndex = (ziIndex - shengyueSteps) % zhiCount;
    if (shengyueIndex < 0) shengyueIndex += zhiCount;

    // 以生月落宫位起生时，顺时针数到卯位
    int currentIndex = shengyueIndex;
    while (zhiList[currentIndex] != '卯') {
      currentIndex = (currentIndex + 1) % zhiCount;
    }
    String mingGongZhi = zhiList[currentIndex];

    // ========== 步骤2：五虎遁计算命宫天干 ==========
    // 查五虎遁得正月(寅)起始天干
    String zhengyueGan = wuhuDun[nianGan] ?? '甲';

    // 找正月天干索引
    int ganIndex = ganList.indexOf(zhengyueGan);
    if (ganIndex == -1) ganIndex = 0;

    // 从寅位起，顺时针顺数到命宫地支，取对应天干
    int zhiSteps = (currentIndex - yinIndex + zhiCount) % zhiCount;
    int mingGongGanIndex = (ganIndex + zhiSteps) % ganCount;
    String mingGongGan = ganList[mingGongGanIndex];

    return mingGongGan + mingGongZhi;
  }

  /// 根据 DateTime 计算命宫
  ///
  /// [birthTime] 出生时间
  /// 返回: 完整命宫干支字符串，如果计算失败返回 null
  static String? calculateMingGongFromDateTime(DateTime birthTime) {
    try {
      final solar = Solar.fromYmdHms(
        birthTime.year,
        birthTime.month,
        birthTime.day,
        birthTime.hour,
        birthTime.minute,
        birthTime.second,
      );
      final lunar = solar.getLunar();
      final eightChar = lunar.getEightChar();

      // 获取年干
      String nianGan = eightChar.getYearGan();
      // 获取农历月份
      int lunarMonth = lunar.getMonth();
      // 获取时辰地支
      String timeZhi = eightChar.getTimeZhi();

      return calculateMingGong(nianGan, lunarMonth, timeZhi);
    } catch (e) {
      return null;
    }
  }

  /// 获取八字信息
  ///
  /// [birthTime] 出生时间
  /// 返回: 包含年柱、月柱、日柱、时柱的 Map
  static Map<String, Map<String, String>> getBaZi(DateTime birthTime) {
    final solar = Solar.fromYmdHms(
      birthTime.year,
      birthTime.month,
      birthTime.day,
      birthTime.hour,
      birthTime.minute,
      birthTime.second,
    );
    final lunar = solar.getLunar();
    final eightChar = lunar.getEightChar();

    return {
      'year': {
        'gan': eightChar.getYearGan(),
        'zhi': eightChar.getYearZhi(),
      },
      'month': {
        'gan': eightChar.getMonthGan(),
        'zhi': eightChar.getMonthZhi(),
      },
      'day': {
        'gan': eightChar.getDayGan(),
        'zhi': eightChar.getDayZhi(),
      },
      'hour': {
        'gan': eightChar.getTimeGan(),
        'zhi': eightChar.getTimeZhi(),
      },
    };
  }

  /// 从时间自动推理年命组
  ///
  /// [birthTime] 出生时间
  /// 返回: 年命列表（格式：List<Map<String, String>>），包含年柱、日柱、命宫
  static List<Map<String, String>> getNianMingsFromTime(DateTime birthTime) {
    final bazi = getBaZi(birthTime);
    final mingGong = calculateMingGongFromDateTime(birthTime);

    List<Map<String, String>> nianMings = [];

    // 年柱
    nianMings.add({
      'gan': bazi['year']!['gan']!,
      'zhi': bazi['year']!['zhi']!,
      'source': '年柱',
    });

    // 日柱
    nianMings.add({
      'gan': bazi['day']!['gan']!,
      'zhi': bazi['day']!['zhi']!,
      'source': '日柱',
    });

    // 命宫
    if (mingGong != null && mingGong.length == 2) {
      nianMings.add({
        'gan': mingGong[0],
        'zhi': mingGong[1],
        'source': '命宫',
      });
    }

    return nianMings;
  }

  /// 获取命宫详细信息（包含推算过程）
  static Map<String, dynamic> getMingGongDetail(DateTime birthTime) {
    final bazi = getBaZi(birthTime);
    final nianGan = bazi['year']!['gan']!;

    final solar = Solar.fromYmdHms(
      birthTime.year,
      birthTime.month,
      birthTime.day,
      birthTime.hour,
      birthTime.minute,
      birthTime.second,
    );
    final lunar = solar.getLunar();

    final lunarMonth = lunar.getMonth();
    final timeZhi = bazi['hour']!['zhi']!;

    // ========== 步骤1：计算命宫地支 ==========
    int shengyueSteps = lunarMonth - 1;
    int shengyueIndex = (ziIndex - shengyueSteps) % zhiCount;
    if (shengyueIndex < 0) shengyueIndex += zhiCount;
    String shengyueZhi = zhiList[shengyueIndex];

    int currentIndex = shengyueIndex;
    while (zhiList[currentIndex] != '卯') {
      currentIndex = (currentIndex + 1) % zhiCount;
    }
    String mingGongZhi = zhiList[currentIndex];

    // ========== 步骤2：五虎遁计算命宫天干 ==========
    String zhengyueGan = wuhuDun[nianGan] ?? '甲';
    int ganIndex = ganList.indexOf(zhengyueGan);
    if (ganIndex == -1) ganIndex = 0;
    int zhiSteps = (currentIndex - yinIndex + zhiCount) % zhiCount;
    int mingGongGanIndex = (ganIndex + zhiSteps) % ganCount;
    String mingGongGan = ganList[mingGongGanIndex];

    return {
      'nianGan': nianGan,
      'lunarMonth': lunarMonth,
      'timeZhi': timeZhi,
      'shengyueZhi': shengyueZhi,
      'zhengyueGan': zhengyueGan,
      'mingGongZhi': mingGongZhi,
      'mingGongGan': mingGongGan,
      'mingGong': mingGongGan + mingGongZhi,
      'nianZhu': '${bazi['year']!['gan']}${bazi['year']!['zhi']}',
      'yueZhu': '${bazi['month']!['gan']}${bazi['month']!['zhi']}',
      'riZhu': '${bazi['day']!['gan']}${bazi['day']!['zhi']}',
      'shiZhu': '${bazi['hour']!['gan']}${bazi['hour']!['zhi']}',
    };
  }
}
