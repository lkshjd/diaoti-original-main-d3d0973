// 星神卡片组件
// 可复用的星神信息展示卡片，支持按年命分组的星神展示
// 设计风格与吊替页面一致

import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class XingshenCard extends StatelessWidget {
  /// 星神匹配结果
  final String ganzhi;
  final List<String> xingShenList;
  final List<String> nianMingList;

  const XingshenCard({
    super.key,
    required this.ganzhi,
    required this.xingShenList,
    required this.nianMingList,
  });

  /// 按年命分组的星神
  Map<String, List<String>> get groupedByNianMing {
    final result = <String, List<String>>{};
    for (int i = 0; i < nianMingList.length; i++) {
      final nm = nianMingList[i];
      result.putIfAbsent(nm, () => []).add(xingShenList[i]);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    if (xingShenList.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline, size: 48.sp, color: palette.faded),
            SizedBox(height: 8.h),
            Text(
              '未找到对应的星神信息',
              style: TextStyle(fontSize: 14.sp, color: palette.quiet),
            ),
          ],
        ),
      );
    }

    final grouped = groupedByNianMing;
    final nianMingKeys = grouped.keys.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 干支标题
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 12.w),
          decoration: BoxDecoration(
            color: palette.gold.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: palette.gold.withValues(alpha: 0.4)),
          ),
          child: Text(
            '干支: $ganzhi',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: palette.ochre,
            ),
          ),
        ),
        SizedBox(height: 12.h),
        // 年命Tab指示器
        if (nianMingKeys.length > 1) _buildNianMingTabs(palette, nianMingKeys),
        SizedBox(height: 8.h),
        // 星神内容
        Expanded(
          child: nianMingKeys.length == 1
              ? _buildXingshenContent(
                  context,
                  palette,
                  nianMingKeys[0],
                  grouped[nianMingKeys[0]]!,
                )
              : _buildPageViewContent(context, palette, grouped),
        ),
      ],
    );
  }

  /// 构建年命Tab指示器
  Widget _buildNianMingTabs(SuiyiPalette palette, List<String> nianMingList) {
    return Container(
      height: 32.h,
      decoration: BoxDecoration(
        color: palette.wash,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Row(
        children: List.generate(nianMingList.length, (index) {
          return Expanded(
            child: Center(
              child: Text(
                '${nianMingList[index]}年命',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// 构建单个年命的星神内容
  Widget _buildXingshenContent(
    BuildContext context,
    SuiyiPalette palette,
    String nianMing,
    List<String> xingShenList,
  ) {
    final badgeText = Theme.of(context).brightness == Brightness.dark
        ? palette.paper
        : palette.panel;
    return Card(
      elevation: 2,
      margin: EdgeInsets.symmetric(vertical: 4.h),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 10.w),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.gold, palette.ochre],
                ),
                borderRadius: BorderRadius.circular(4.r),
              ),
              child: Text(
                '$nianMing年命',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: badgeText,
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Expanded(
              child: SingleChildScrollView(
                child: Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: xingShenList
                      .map((xs) => _buildXingshenChip(palette, xs))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建PageView内容（多页滑动）
  Widget _buildPageViewContent(
    BuildContext context,
    SuiyiPalette palette,
    Map<String, List<String>> grouped,
  ) {
    final keys = grouped.keys.toList();
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            itemCount: keys.length,
            itemBuilder: (context, index) {
              return _buildXingshenContent(
                context,
                palette,
                keys[index],
                grouped[keys[index]]!,
              );
            },
          ),
        ),
        SizedBox(height: 8.h),
        _buildPageIndicator(palette, keys.length),
      ],
    );
  }

  /// 构建页面指示器
  Widget _buildPageIndicator(SuiyiPalette palette, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (index) {
        return Container(
          width: 8.w,
          height: 8.h,
          margin: EdgeInsets.symmetric(horizontal: 4.w),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.faded,
          ),
        );
      }),
    );
  }

  /// 构建单个星神标签
  Widget _buildXingshenChip(SuiyiPalette palette, String xingShen) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 12.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [palette.wash, palette.cinnabarWash],
        ),
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: palette.rule),
      ),
      child: Text(
        xingShen,
        style: TextStyle(
          fontSize: 14.sp,
          fontWeight: FontWeight.w600,
          color: palette.ochre,
        ),
      ),
    );
  }
}
