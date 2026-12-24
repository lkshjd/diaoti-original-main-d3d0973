/// 九宫格组件
/// 
/// 用于展示年/月/日干支和洛书符号的九宫格

import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/diaoti_constants.dart';
import '../models/shen_json_model.dart';
import '../utils/xingshen_display_utils.dart';

class NineGrid extends StatelessWidget {
  final List<Map<String, String>> gridData;
  final Map<String, List<Map<String, dynamic>>> highlightedGanZhi;
  final Function(String ganzhi, String type, String title) onGanzhiTap;
  final Function(String symbol, int gongIndex, String type, String title) onSymbolTap;
  /// 年命列表，用于星神匹配
  final List<Map<String, String>> nianMingList;
  /// 用神模型，用于星神匹配
  final ShenJsonModel? yongShenModel;

  const NineGrid({
    super.key,
    required this.gridData,
    required this.highlightedGanZhi,
    required this.onGanzhiTap,
    required this.onSymbolTap,
    this.nianMingList = const [],
    this.yongShenModel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: colors.outline),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: NineGridConstants.crossAxisCount,
          ),
          itemCount: NineGridConstants.count,
          itemBuilder: (context, index) => _buildCell(context, index),
        ),
      ),
    );
  }

  Widget _buildCell(BuildContext context, int index) {
    final colors = Theme.of(context).colorScheme;
    final palette = SuiyiPalette.of(context);
    final data = gridData.isNotEmpty && index < gridData.length ? gridData[index] : <String, String>{};
    final yearGanzhi = data['yearGanzhi'] ?? '';
    final monthGanzhi = data['monthGanzhi'] ?? '';
    final dayGanzhi = data['dayGanzhi'] ?? '';

    final isYearHighlighted = highlightedGanZhi.containsKey(yearGanzhi);
    final isMonthHighlighted = highlightedGanZhi.containsKey(monthGanzhi);
    final isDayHighlighted = highlightedGanZhi.containsKey(dayGanzhi);

    // 获取各层星神匹配结果
    final yearXingshen = _getXingshenMatch(yearGanzhi);
    final monthXingshen = _getXingshenMatch(monthGanzhi);
    final dayXingshen = _getXingshenMatch(dayGanzhi);

    // 判断是否有星神
    final hasYearXingshen = yearXingshen.isNotEmpty;
    final hasMonthXingshen = monthXingshen.isNotEmpty;
    final hasDayXingshen = dayXingshen.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: colors.outlineVariant),
        color: colors.surfaceContainerLowest,
      ),
      child: Column(
        children: [
          Expanded(
            child: Column(
              children: [
                _buildGanzhiCell(
                  context,
                  yearGanzhi,
                  isYearHighlighted,
                  hasYearXingshen,
                  ShenshaColors.yearOf(palette),
                  ShenshaText.year,
                  ShenshaText.yearShensha,
                ),
                _buildGanzhiCell(
                  context,
                  monthGanzhi,
                  isMonthHighlighted,
                  hasMonthXingshen,
                  ShenshaColors.monthOf(palette),
                  ShenshaText.month,
                  ShenshaText.monthShensha,
                ),
                _buildGanzhiCell(
                  context,
                  dayGanzhi,
                  isDayHighlighted,
                  hasDayXingshen,
                  ShenshaColors.dayOf(palette),
                  ShenshaText.day,
                  ShenshaText.dayShensha,
                ),
              ],
            ),
          ),
          _buildSymbolRow(context, index),
        ],
      ),
    );
  }

  /// 获取星神匹配结果
  XingshenMatchResult _getXingshenMatch(String ganzhi) {
    if (ganzhi.isEmpty || yongShenModel == null) {
      return XingshenMatchResult(xingShenList: [], nianMingList: []);
    }
    return XingshenDisplayUtils.matchXingshen(
      nianMingList,
      yongShenModel,
      ganzhi,
    );
  }


  Widget _buildSymbolRow(BuildContext context, int gongIndex) {
    final colors = Theme.of(context).colorScheme;
    final symbols = gongIndex < luoshuGongSymbols.length ? luoshuGongSymbols[gongIndex] : ['', '', ''];

    return Container(
      height: 24.h,
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(
          top: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          for (int i = 0; i < 3; i++)
            Expanded(
              child: GestureDetector(
                onTap: symbols[i].isNotEmpty
                    ? () => onSymbolTap(symbols[i], gongIndex, ShenshaText.year, ShenshaText.yearShenshaSymbol)
                    : null,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border(
                      right: i < 2
                          ? BorderSide(color: colors.outlineVariant, width: 0.5)
                          : BorderSide.none,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      symbols[i],
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: colors.secondary,
                        fontWeight: symbols[i].isNotEmpty ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildGanzhiCell(
    BuildContext context,
    String ganzhi,
    bool isHighlighted,
    bool hasXingshen,
    Color baseColor,
    String type,
    String title,
  ) {
    final palette = SuiyiPalette.of(context);
    final colors = Theme.of(context).colorScheme;
    if (ganzhi.isEmpty) {
      return Expanded(
        child: Container(color: baseColor.withValues(alpha: 0.1)),
      );
    }

    return Expanded(
      child: GestureDetector(
        onTap: () => onGanzhiTap(ganzhi, type, title),
        child: Container(
          decoration: BoxDecoration(
            color: isHighlighted
                ? palette.cinnabarWash
                : baseColor.withValues(alpha: 0.22),
            border: Border(
              bottom: BorderSide(color: palette.rule, width: 0.5),
            ),
          ),
          child: Center(
            child: Text(
              ganzhi,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                color: isHighlighted || hasXingshen
                    ? palette.adverse
                    : colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 神煞文本常量
class ShenshaText {
  ShenshaText._();

  static const String year = '年';
  static const String month = '月';
  static const String day = '日';
  static const String yearShensha = '年神煞';
  static const String monthShensha = '月神煞';
  static const String dayShensha = '日神煞';
  static const String yearShenshaSymbol = '年神煞(符号)';
}

/// 洛书宫符号（九宫格排列）
/// GridView.builder 按行渲染（位置0-8从左上到右下）
/// 洛书口诀：中5起，9-6-7-2-8-3-4-1（顺时针/逆时针排列）
/// 位置对应宫位：位置0=4宫(巽), 位置1=9宫(离), 位置2=2宫(坤),
///              位置3=3宫(震), 位置4=5宫(中), 位置5=7宫(兑),
///              位置6=8宫(艮), 位置7=1宫(坎), 位置8=6宫(乾)
const List<List<String>> luoshuGongSymbols = [
  ['辰', '巽', '巳'],    // 位置0: 4宫（巽）- 辰、巽、巳
  ['丙', '午', '丁'],    // 位置1: 9宫（离）- 丙、午、丁
  ['未', '坤', '申'],    // 位置2: 2宫（坤）- 未、坤、申
  ['甲', '卯', '乙'],    // 位置3: 3宫（震）- 甲、卯、乙
  ['', '中', ''],        // 位置4: 5宫（中）
  ['庚', '酉', '辛'],    // 位置5: 7宫（兑）- 庚、酉、辛
  ['丑', '艮', '寅'],    // 位置6: 8宫（艮）- 丑、艮、寅
  ['壬', '子', '癸'],    // 位置7: 1宫（坎）- 壬、子、癸
  ['戌', '乾', '亥'],    // 位置8: 6宫（乾）- 戌、乾、亥
];
