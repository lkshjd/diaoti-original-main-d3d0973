/// 神煞查询帮助类
///
/// 提供年/月/日神煞的查询功能

import 'package:flutter/material.dart';
import 'package:suiyi_ui/suiyi_ui.dart';
import '../constants/diaoti_constants.dart';
import '../models/constants.dart';
import '../utils/shensha_data.dart';

/// 神煞查询帮助类
class ShenshaHelper {
  final String yearGanzhi;
  final String monthGanzhi;
  final String dayGanzhi;
  final int selectedMonth; // 公历月
  final int selectedLunarMonth; // 农历月（1-12，含闰月）

  const ShenshaHelper({
    required this.yearGanzhi,
    required this.monthGanzhi,
    required this.dayGanzhi,
    required this.selectedMonth,
    required this.selectedLunarMonth,
  });

  /// 获取年神煞
  List<String> getYearShensha(String clickedGanzhi, String yearDiaoTi) {
    final result = <String>[];
    final yearGan = yearGanzhi.isNotEmpty ? yearGanzhi[0] : '甲';
    final yearZhi = yearGanzhi.isNotEmpty ? yearGanzhi[1] : '子';
    final zhi = clickedGanzhi.length > 1 ? clickedGanzhi[1] : '';
    final clickedGong = zhiToGong[zhi] ?? -1;
    final diaoGan = yearDiaoTi.isNotEmpty ? yearDiaoTi[0] : '';
    final diaoZhi = yearDiaoTi.length > 1 ? yearDiaoTi[1] : '';

    // 年神从岁干起者
    _addIfMatch(result, _checkSuiGanQi(yearGan, diaoGan, diaoZhi));

    // 年神从岁干取纳甲卦变者
    _addIfMatch(result, _checkSuiGanGuaBian(yearGan, clickedGong));

    // 年神随岁方顺行者
    _addIfMatch(result, _checkSuiFangShunXing(yearZhi, clickedGong));

    // 年神随岁支顺行者
    _addIfMatch(result, _checkSuiZhiShunXing(yearZhi, diaoZhi));

    // 年神随岁支退行者
    _addIfMatch(result, _checkSuiZhiTuiXing(yearZhi, diaoZhi));

    // 年神从岁支三合者
    _addIfMatch(result, _checkSuiZhiSanhe(yearGan, yearZhi, diaoGan, diaoZhi));

    // 年神随岁支顺行一方者
    _addIfMatch(result, _checkSuiZhiShunXingYiFang(yearZhi, diaoZhi));

    // 术数类神煞
    _addIfMatch(result, _checkShuShuShensha(yearZhi, diaoZhi));

    return result.toSet().toList();
  }

  /// 根据洛书符号获取年神煞
  List<String> getYearShenshaBySymbol(String symbol, int gongIndex) {
    final result = <String>[];
    final yearGan = yearGanzhi.isNotEmpty ? yearGanzhi[0] : '甲';
    final yearZhi = yearGanzhi.isNotEmpty ? yearGanzhi[1] : '子';

    // 年神从岁干起者
    _addSymbolMatch(result, _checkSuiGanQiSymbol(yearGan, symbol));

    // 年神从岁干取纳甲卦变者
    _addSymbolMatch(result, _checkSuiGanGuaBianSymbol(yearGan, symbol));

    // 年神随岁方顺行者
    _addSymbolMatch(result, _checkSuiFangShunXingSymbol(yearZhi, symbol));

    // 年神随岁支顺行者
    _addSymbolMatch(result, _checkSuiZhiShunXingSymbol(yearZhi, symbol));

    // 年神随岁支退行者
    _addSymbolMatch(result, _checkSuiZhiTuiXingSymbol(yearZhi, symbol));

    // 年神从岁支三合者
    _addSymbolMatch(result, _checkSuiZhiSanheSymbol(yearGan, yearZhi, symbol));

    // 年神随岁支顺行一方者
    _addSymbolMatch(result, _checkSuiZhiShunXingYiFangSymbol(yearZhi, symbol));

    return result.toSet().toList();
  }

  /// 获取月神煞
  List<String> getMonthShensha(String clickedGanzhi, String monthDiaoTi) {
    final result = <String>[];
    final yearGan = yearGanzhi.isNotEmpty ? yearGanzhi[0] : '甲';
    final yearZhi = yearGanzhi.isNotEmpty ? yearGanzhi[1] : '子';
    final zhi = clickedGanzhi.length > 1 ? clickedGanzhi[1] : '';
    final clickedGong = zhiToGong[zhi] ?? -1;
    final diaoGan = monthDiaoTi.isNotEmpty ? monthDiaoTi[0] : '';
    final diaoZhi = monthDiaoTi.length > 1 ? monthDiaoTi[1] : '';
    final lunarMonthIdx = selectedLunarMonth - 1;

    // 月神从岁干起者
    _addIfMatch(result, _checkYueSuiGan(yearGan, lunarMonthIdx, clickedGong));

    // 月神从岁支起者
    _addIfMatch(
      result,
      _checkYueSuiZhi(yearZhi, lunarMonthIdx, clickedGong, diaoZhi),
    );

    // 月神取月建三合者
    _addIfMatch(result, _checkYueJianSanhe(lunarMonthIdx, diaoGan, diaoZhi));

    // 月神随四序者
    _addIfMatch(result, _checkYueSiXu(lunarMonthIdx, diaoGan, diaoZhi));

    // 月神随月建顺行者
    _addIfMatch(result, _checkYueJianShunXing(lunarMonthIdx, diaoZhi));

    // 月神随月将逆行者
    _addIfMatch(result, _checkYueJiangNiXing(lunarMonthIdx, diaoGan, diaoZhi));

    // 月游火
    _addIfMatch(result, _checkYueYouHuo(yearZhi, lunarMonthIdx, clickedGong));

    // 丙丁独火: 月柱吊替后天干为丙或丁
    if (monthDiaoTi.isNotEmpty &&
        (monthDiaoTi[0] == '丙' || monthDiaoTi[0] == '丁')) {
      result.add('丙丁独火');
    }

    return result.toSet().toList();
  }

  /// 获取日神煞
  List<String> getDayShensha(String clickedGanzhi, String dayDiaoTi) {
    final result = <String>[];
    final dayGan = dayGanzhi.isNotEmpty ? dayGanzhi[0] : '甲';
    final dayZhi = dayGanzhi.isNotEmpty ? dayGanzhi[1] : '子';
    final diaoGan = dayDiaoTi.isNotEmpty ? dayDiaoTi[0] : '';
    final diaoZhi = dayDiaoTi.length > 1 ? dayDiaoTi[1] : '';

    final zhiIdx = riZhiIndex[dayZhi] ?? 0;
    final ganIdx = riGanIndex[dayGan] ?? 0;

    // 按日支查询的神煞
    for (final entry in riShenshaByZhi.entries) {
      final value = entry.value[zhiIdx];
      if (diaoZhi == value) {
        result.add(entry.key);
      }
    }

    // 按日干查询的神煞(表2)
    for (final entry in riShenshaByGan2.entries) {
      final value = entry.value[ganIdx];
      if (diaoZhi == value) {
        result.add(entry.key);
      }
    }

    // 按日干查询的神煞(表3)
    for (final entry in riShenshaByGan3.entries) {
      final value = entry.value[ganIdx];
      for (int i = 0; i < value.length; i += 2) {
        if (i + 2 <= value.length) {
          final substr = value.substring(i, i + 2);
          if (ssShiErZhi.contains(substr) && diaoZhi == substr) {
            result.add(entry.key);
            break;
          }
        }
      }
    }

    return result.toSet().toList();
  }

  // ==================== 私有辅助方法 ====================

  List<String> _checkSuiGanQi(String yearGan, String diaoGan, String diaoZhi) {
    final result = <String>[];

    final suiDe = nianShenshaSuiGanQi['岁德']![yearGan]!;
    if (suiDe == diaoGan) result.add('岁德');

    final suiDeHe = nianShenshaSuiGanQi['岁德合']![yearGan]!;
    if (suiDeHe == diaoGan) result.add('岁德合');

    final suiLu = nianShenshaSuiGanQi['岁禄']![yearGan]!;
    if (suiLu == diaoZhi) result.add('岁禄');

    final yangGui = nianShenshaSuiGanQi['阳贵']![yearGan]!;
    if (yangGui == diaoZhi) result.add('阳贵');

    final yinGui = nianShenshaSuiGanQi['阴贵']![yearGan]!;
    if (yinGui == diaoZhi) result.add('阴贵');

    final jinShen = nianShenshaSuiGanQi['金神']![yearGan]!;
    final jinShenParts = jinShen.split('\n');
    for (final part in jinShenParts) {
      final chars = part.trim();
      for (final char in chars.split('')) {
        if (diaoZhi == char) {
          result.add('金神');
          break;
        }
      }
    }

    return result;
  }

  List<String> _checkSuiGanGuaBian(String yearGan, int clickedGong) {
    final result = <String>[];

    final poBaiWuGui = nianShenshaSuiGanGuaBian['破败五鬼']![yearGan]!;
    final poBaiWuGuiGong = guaToGong[poBaiWuGui] ?? -1;
    if (poBaiWuGuiGong == clickedGong) result.add('破败五鬼');

    final yinFuTaiSui = nianShenshaSuiGanGuaBian['阴府太岁']![yearGan]!;
    final yinFuParts = yinFuTaiSui.split('\n');
    for (final part in yinFuParts) {
      final gua = part.trim();
      if (gua.isNotEmpty) {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) {
          result.add('阴府太岁');
          break;
        }
      }
    }

    final fuKong = nianShenshaSuiGanGuaBian['浮天空亡']![yearGan]!;
    final fuKongParts = fuKong.split('\n');
    for (final part in fuKongParts) {
      final gua = part.trim();
      if (gua.isNotEmpty) {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) {
          result.add('浮天空亡');
          break;
        }
      }
    }

    return result;
  }

  List<String> _checkSuiFangShunXing(String yearZhi, int clickedGong) {
    final result = <String>[];
    for (final entry in nianShenshaSuiFangShunXing.entries) {
      final value = entry.value[yearZhi]!;
      final guaGong = guaToGong[value] ?? -1;
      if (guaGong == clickedGong) {
        result.add(entry.key);
      }
    }
    return result;
  }

  List<String> _checkSuiZhiShunXing(String yearZhi, String diaoZhi) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiShunXing.entries) {
      final value = entry.value[yearZhi]!;
      if (diaoZhi == value) {
        result.add(entry.key);
      }
    }
    return result;
  }

  List<String> _checkSuiZhiTuiXing(String yearZhi, String diaoZhi) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiTuiXing.entries) {
      final value = entry.value[yearZhi]!;
      if (diaoZhi == value) {
        result.add(entry.key);
      }
    }
    return result;
  }

  List<String> _checkSuiZhiSanhe(
    String yearGan,
    String yearZhi,
    String diaoGan,
    String diaoZhi,
  ) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiSanhe.entries) {
      final value = entry.value[yearZhi]!;
      if (entry.key == '伏兵' || entry.key == '大祸') {
        if (diaoGan == value) {
          result.add(entry.key);
        }
      } else {
        if (diaoZhi == value) {
          result.add(entry.key);
        }
      }
    }
    return result;
  }

  List<String> _checkSuiZhiShunXingYiFang(String yearZhi, String diaoZhi) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiShunXingYifang.entries) {
      final value = entry.value[yearZhi]!;
      if (diaoZhi == value) {
        result.add(entry.key);
      }
    }
    return result;
  }

  List<String> _checkShuShuShensha(String yearZhi, String diaoZhi) {
    final result = <String>[];
    final nianZhiIdx = riZhiIndex[yearZhi] ?? 0;

    final jiangXing = ['子', '酉', '午', '卯'][nianZhiIdx % 4];
    if (diaoZhi == jiangXing) result.add('将星');

    final yiMa = ['寅', '亥', '申', '巳'][nianZhiIdx % 4];
    if (diaoZhi == yiMa) result.add('驿马');

    final huaGai = ['戌', '丑', '戌', '未'][nianZhiIdx % 4];
    if (diaoZhi == huaGai) result.add('华盖');

    final taoHua = ['酉', '午', '卯', '子'][nianZhiIdx % 4];
    if (diaoZhi == taoHua) result.add('桃花');

    final hongLuan = [
      '卯',
      '寅',
      '丑',
      '子',
      '亥',
      '戌',
      '酉',
      '申',
      '未',
      '午',
      '巳',
      '辰',
    ][nianZhiIdx];
    if (diaoZhi == hongLuan) result.add('红鸾');

    final tianXi = [
      '酉',
      '申',
      '未',
      '午',
      '巳',
      '辰',
      '卯',
      '寅',
      '丑',
      '子',
      '辰',
      '巳',
    ][nianZhiIdx];
    if (diaoZhi == tianXi) result.add('天喜');

    final guChen = [
      '寅',
      '寅',
      '巳',
      '巳',
      '巳',
      '申',
      '申',
      '申',
      '亥',
      '亥',
      '亥',
      '寅',
    ][nianZhiIdx];
    if (diaoZhi == guChen) result.add('孤辰');

    final guaSu = [
      '戌',
      '戌',
      '丑',
      '丑',
      '丑',
      '辰',
      '辰',
      '辰',
      '未',
      '未',
      '未',
      '戌',
    ][nianZhiIdx];
    if (diaoZhi == guaSu) result.add('寡宿');

    return result;
  }

  // Symbol-based checking methods (simplified)
  List<String> _checkSuiGanQiSymbol(String yearGan, String symbol) {
    final result = <String>[];

    final suiDe = nianShenshaSuiGanQi['岁德']![yearGan]!;
    if (suiDe == symbol) result.add('岁德($symbol)');

    final suiDeHe = nianShenshaSuiGanQi['岁德合']![yearGan]!;
    if (suiDeHe == symbol) result.add('岁德合($symbol)');

    final suiLu = nianShenshaSuiGanQi['岁禄']![yearGan]!;
    if (suiLu == symbol) result.add('岁禄($symbol)');

    final yangGui = nianShenshaSuiGanQi['阳贵']![yearGan]!;
    if (yangGui == symbol) result.add('阳贵($symbol)');

    final yinGui = nianShenshaSuiGanQi['阴贵']![yearGan]!;
    if (yinGui == symbol) result.add('阴贵($symbol)');

    final jinShen = nianShenshaSuiGanQi['金神']![yearGan]!;
    final jinShenParts = jinShen.split('\n');
    for (final part in jinShenParts) {
      final chars = part.trim();
      if (chars.contains(symbol)) {
        result.add('金神($symbol)');
        break;
      }
    }

    return result;
  }

  List<String> _checkSuiGanGuaBianSymbol(String yearGan, String symbol) {
    final result = <String>[];

    final poBaiWuGui = nianShenshaSuiGanGuaBian['破败五鬼']![yearGan]!;
    if (poBaiWuGui == symbol) result.add('破败五鬼($symbol)');

    final yinFuTaiSui = nianShenshaSuiGanGuaBian['阴府太岁']![yearGan]!;
    final yinFuParts = yinFuTaiSui.split('\n');
    for (final part in yinFuParts) {
      final gua = part.trim();
      if (gua == symbol) {
        result.add('阴府太岁($symbol)');
        break;
      }
    }

    final fuKong = nianShenshaSuiGanGuaBian['浮天空亡']![yearGan]!;
    final fuKongParts = fuKong.split('\n');
    for (final part in fuKongParts) {
      final gua = part.trim();
      if (gua == symbol) {
        result.add('浮天空亡($symbol)');
        break;
      }
    }

    return result;
  }

  List<String> _checkSuiFangShunXingSymbol(String yearZhi, String symbol) {
    final result = <String>[];
    for (final entry in nianShenshaSuiFangShunXing.entries) {
      final value = entry.value[yearZhi]!;
      if (value == symbol) {
        result.add('${entry.key}($symbol)');
      }
    }
    return result;
  }

  List<String> _checkSuiZhiShunXingSymbol(String yearZhi, String symbol) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiShunXing.entries) {
      final value = entry.value[yearZhi]!;
      if (value == symbol) {
        result.add('${entry.key}($symbol)');
      }
    }
    return result;
  }

  List<String> _checkSuiZhiTuiXingSymbol(String yearZhi, String symbol) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiTuiXing.entries) {
      final value = entry.value[yearZhi]!;
      if (value == symbol) {
        result.add('${entry.key}($symbol)');
      }
    }
    return result;
  }

  List<String> _checkSuiZhiSanheSymbol(
    String yearGan,
    String yearZhi,
    String symbol,
  ) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiSanhe.entries) {
      final value = entry.value[yearZhi]!;
      if (entry.key == '伏兵' || entry.key == '大祸') {
        if (yearGan == symbol) {
          result.add('${entry.key}($symbol)');
        }
      } else {
        if (value == symbol) {
          result.add('${entry.key}($symbol)');
        }
      }
    }
    return result;
  }

  List<String> _checkSuiZhiShunXingYiFangSymbol(String yearZhi, String symbol) {
    final result = <String>[];
    for (final entry in nianShenshaSuiZhiShunXingYifang.entries) {
      final value = entry.value[yearZhi]!;
      if (value == symbol) {
        result.add('${entry.key}($symbol)');
      }
    }
    return result;
  }

  // Month shensha checking methods
  List<String> _checkYueSuiGan(
    String yearGan,
    int lunarMonthIdx,
    int clickedGong,
  ) {
    final result = <String>[];

    if (yueYangGuiRen.containsKey(yearGan)) {
      final gua = yueYangGuiRen[yearGan]![lunarMonthIdx];
      if (gua != '中' && gua.isNotEmpty) {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) result.add('阳贵');
      }
    }

    if (yueYinGuiRen.containsKey(yearGan)) {
      final gua = yueYinGuiRen[yearGan]![lunarMonthIdx];
      if (gua != '中' && gua.isNotEmpty) {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) result.add('阴贵');
      }
    }

    if (yueFeiTianLu.containsKey(yearGan)) {
      final gua = yueFeiTianLu[yearGan]![lunarMonthIdx];
      if (gua != '中' && gua.isNotEmpty) {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) result.add('飞天禄');
      }
    }

    return result;
  }

  List<String> _checkYueSuiZhi(
    String yearZhi,
    int lunarMonthIdx,
    int clickedGong,
    String diaoZhi,
  ) {
    final result = <String>[];
    final sanheKey = getYearSanhe(yearZhi);

    if (sanheKey != null && yueFeiTianMa.containsKey(sanheKey)) {
      final gua = yueFeiTianMa[sanheKey]![lunarMonthIdx];
      if (gua != '中' && gua.isNotEmpty) {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) result.add('飞天马');
      }
    }

    // 天官符
    if (sanheKey != null && yueTianGuanFu.containsKey(sanheKey)) {
      final values = yueTianGuanFu[sanheKey]![lunarMonthIdx];
      final parts = values.split('\n');
      bool found = false;
      for (final part in parts) {
        final char = part.trim();
        if (char.isEmpty) continue;
        if (ssBaGua.contains(char)) {
          final guaGong = guaToGong[char] ?? -1;
          if (guaGong == clickedGong) {
            found = true;
            break;
          }
        }
      }
      if (!found) {
        for (final part in parts) {
          final char = part.trim();
          if (char.isEmpty) continue;
          if (ssShiErZhi.contains(char)) {
            final zhiGong = zhiToGong[char] ?? -1;
            if (zhiGong == clickedGong) {
              found = true;
              break;
            }
          }
        }
      }
      if (found) result.add('天官符');
    }

    // 地官符
    if (yueDiGuanFu.containsKey(yearZhi)) {
      final values = yueDiGuanFu[yearZhi]![lunarMonthIdx];
      final parts = values.split('\n');
      for (final part in parts) {
        final char = part.trim();
        if (char.isEmpty) continue;
        if (ssShiErZhi.contains(char)) {
          final zhiGong = zhiToGong[char] ?? -1;
          if (zhiGong == clickedGong) {
            result.add('地官符');
            break;
          }
        }
      }
    }

    // 飞大煞
    if (sanheKey != null && yueFeiDaSha.containsKey(sanheKey)) {
      final values = yueFeiDaSha[sanheKey]![lunarMonthIdx];
      final parts = values.split('\n');
      for (final part in parts) {
        final char = part.trim();
        if (char.isEmpty) continue;
        if (ssBaGua.contains(char)) {
          final guaGong = guaToGong[char] ?? -1;
          if (guaGong == clickedGong) {
            result.add('飞大煞');
            break;
          }
        }
      }
    }

    // 小月建
    final isYang = isYangYear(yearZhi);
    final xiaoYueJianKey = isYang ? '阳' : '阴';
    if (yueXiaoYueJian.containsKey(xiaoYueJianKey)) {
      final values = yueXiaoYueJian[xiaoYueJianKey]![lunarMonthIdx];
      final parts = values.split('\n');
      for (final part in parts) {
        final char = part.trim();
        if (char.isEmpty) continue;
        if (ssBaGua.contains(char)) {
          final guaGong = guaToGong[char] ?? -1;
          if (guaGong == clickedGong) {
            result.add('小月建');
            break;
          }
        }
      }
    }

    // 大月建
    final yueZhiCategory = getYearZhiCategory(yearZhi);
    if (yueZhiCategory != null && yueDaYueJian.containsKey(yueZhiCategory)) {
      final values = yueDaYueJian[yueZhiCategory]![lunarMonthIdx];
      final parts = values.split('\n');
      for (final part in parts) {
        final char = part.trim();
        if (char.isEmpty) continue;
        if (ssBaGua.contains(char)) {
          final guaGong = guaToGong[char] ?? -1;
          if (guaGong == clickedGong) {
            result.add('大月建');
            break;
          }
        }
      }
    }

    return result;
  }

  List<String> _checkYueJianSanhe(
    int lunarMonthIdx,
    String diaoGan,
    String diaoZhi,
  ) {
    final result = <String>[];

    // 月德
    final yueDe = yueTianDe['月德']![lunarMonthIdx];
    if (yueDe.isNotEmpty && diaoGan == yueDe) result.add('月德');

    // 天德
    final tianDe = yueTianDe['天德']![lunarMonthIdx];
    final tianDeIsBranch = '子丑寅卯辰巳午未申酉戌亥'.contains(tianDe);
    if (tianDe.isNotEmpty && (tianDeIsBranch ? diaoZhi : diaoGan) == tianDe) {
      result.add('天德');
    }

    // 天德合
    final tianDeHe = yueTianDe['天德合']![lunarMonthIdx];
    if (tianDeHe.isNotEmpty && diaoGan == tianDeHe) result.add('天德合');

    // 月德合
    final yueDeHe = yueTianDe['月德合']![lunarMonthIdx];
    if (yueDeHe.isNotEmpty && diaoGan == yueDeHe) result.add('月德合');

    // 月空
    final yueKong = yueTianDe['月空']![lunarMonthIdx];
    if (yueKong.isNotEmpty && diaoGan == yueKong) result.add('月空');

    // 月建
    final yueJianZhi = yueJianSanhe['月建']![lunarMonthIdx];
    if (diaoZhi == yueJianZhi) result.add('月建');

    // 月将
    final yueJiangZhi = yueJianSanhe['月将']![lunarMonthIdx];
    if (diaoZhi == yueJiangZhi) result.add('月将');

    // 月建三合神煞
    for (final entry in yueJianSanhe.entries) {
      if (entry.key == '月建' || entry.key == '月将') continue;
      final value = entry.value[lunarMonthIdx];
      if (value.isNotEmpty) {
        for (int i = 0; i < value.length; i += 2) {
          if (i + 2 <= value.length) {
            final zhi = value.substring(i, i + 2);
            if (diaoZhi == zhi) {
              result.add(entry.key);
              break;
            }
          }
        }
      }
    }

    return result;
  }

  List<String> _checkYueSiXu(
    int lunarMonthIdx,
    String diaoGan,
    String diaoZhi,
  ) {
    final result = <String>[];
    final seasonIdx = (lunarMonthIdx ~/ 3);

    for (final entry in yueSiXu.entries) {
      final value = entry.value[seasonIdx];
      if (value.isNotEmpty) {
        for (int i = 0; i < value.length; i += 2) {
          if (i + 2 <= value.length) {
            final substr = value.substring(i, i + 2);
            if (ssShiGan.contains(substr[0])) {
              if (diaoGan == substr[0]) {
                result.add(entry.key);
                break;
              }
            } else if (ssShiErZhi.contains(substr)) {
              if (diaoZhi == substr) {
                result.add(entry.key);
                break;
              }
            }
          }
        }
      }
    }

    return result;
  }

  List<String> _checkYueJianShunXing(int lunarMonthIdx, String diaoZhi) {
    final result = <String>[];
    for (final entry in yueJianShunXing.entries) {
      final value = entry.value[lunarMonthIdx];
      if (value.isNotEmpty && diaoZhi == value) {
        result.add(entry.key);
      }
    }
    return result;
  }

  List<String> _checkYueJiangNiXing(
    int lunarMonthIdx,
    String diaoGan,
    String diaoZhi,
  ) {
    final result = <String>[];
    for (final entry in yueJiangNiXing.entries) {
      final value = entry.value[lunarMonthIdx];
      if (value.isNotEmpty) {
        for (int i = 0; i < value.length; i += 2) {
          if (i + 2 <= value.length) {
            final substr = value.substring(i, i + 2);
            if (diaoGan == substr || diaoZhi == substr) {
              result.add(entry.key);
              break;
            }
          }
        }
      }
    }
    return result;
  }

  List<String> _checkYueYouHuo(
    String yearZhi,
    int lunarMonthIdx,
    int clickedGong,
  ) {
    final result = <String>[];

    String? yueYouKey;
    if (['子', '丑'].contains(yearZhi)) {
      yueYouKey = '子丑';
    } else if (['卯', '辰'].contains(yearZhi)) {
      yueYouKey = '卯辰';
    } else if (['酉', '戌'].contains(yearZhi)) {
      yueYouKey = '酉戌';
    } else if (yueYouHuo.containsKey(yearZhi)) {
      yueYouKey = yearZhi;
    }

    if (yueYouKey != null && yueYouHuo.containsKey(yueYouKey)) {
      final gua = yueYouHuo[yueYouKey]![lunarMonthIdx];
      if (gua.isNotEmpty && gua != '中') {
        final guaGong = guaToGong[gua] ?? -1;
        if (guaGong == clickedGong) {
          result.add('月游火');
        }
      }
    }

    return result;
  }

  String? _getBingDingKey(String gan) {
    if (['甲', '己'].contains(gan)) return '甲';
    if (['乙', '庚'].contains(gan)) return '乙';
    if (['丙', '辛'].contains(gan)) return '丙';
    if (['丁', '壬'].contains(gan)) return '丁';
    if (['戊', '癸'].contains(gan)) return '戊';
    return null;
  }

  void _addIfMatch(List<String> result, List<String> matches) {
    result.addAll(matches);
  }

  void _addSymbolMatch(List<String> result, List<String> matches) {
    result.addAll(matches);
  }
}

/// 获取神煞颜色
Color getShenshaColor(
  String type, [
  SuiyiPalette palette = SuiyiPalette.light,
]) {
  switch (type) {
    case '年':
      return ShenshaColors.yearOf(palette);
    case '月':
      return ShenshaColors.monthOf(palette);
    case '日':
      return ShenshaColors.dayOf(palette);
    default:
      return ShenshaColors.defaultOf(palette);
  }
}
