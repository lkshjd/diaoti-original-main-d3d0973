/// 神煞对话框组件
library;

/// 神煞对话框组件
/// 支持神煞和星神两个标签页

import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/diaoti_constants.dart';
import 'xingshen_card.dart';

class ShenshaDialog {
  ShenshaDialog._();

  static void show(
    BuildContext context, {
    required String ganzhi,
    required String type,
    required String title,
    required List<String> shensha,
    List<String>? xingShenList,
    List<String>? nianMingList,
  }) {
    showDialog(
      context: context,
      builder: (context) => _ShenshaDialogContent(
        ganzhi: ganzhi,
        type: type,
        title: title,
        shensha: shensha,
        xingShenList: xingShenList,
        nianMingList: nianMingList,
      ),
    );
  }
}

class _ShenshaDialogContent extends StatelessWidget {
  final String ganzhi;
  final String type;
  final String title;
  final List<String> shensha;
  final List<String>? xingShenList;
  final List<String>? nianMingList;

  const _ShenshaDialogContent({
    required this.ganzhi,
    required this.type,
    required this.title,
    required this.shensha,
    this.xingShenList,
    this.nianMingList,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    final hasXingshen = xingShenList != null && xingShenList!.isNotEmpty;

    if (!hasXingshen) {
      return _buildSimpleDialog(context, palette);
    }

    final accent = _getShenshaColor(palette, type);
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.auto_awesome, color: palette.gold, size: 20),
          SizedBox(width: 8.w),
          Text(title),
        ],
      ),
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.85,
        height: MediaQuery.of(context).size.height * 0.55,
        child: DefaultTabController(
          length: 2,
          initialIndex: 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabBar(
                tabs: const [
                  Tab(text: '神煞信息'),
                  Tab(text: '星神信息'),
                ],
                labelColor: accent,
                unselectedLabelColor: palette.quiet,
                indicatorColor: accent,
              ),
              SizedBox(height: 12.h),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildShenshaTab(palette),
                    XingshenCard(
                      ganzhi: ganzhi,
                      xingShenList: xingShenList!,
                      nianMingList: nianMingList!,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(ButtonLabels.close),
        ),
      ],
    );
  }

  Widget _buildSimpleDialog(BuildContext context, SuiyiPalette palette) {
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: MediaQuery.of(context).size.width * 0.8,
        height: MediaQuery.of(context).size.height * 0.4,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '干支: $ganzhi',
                style: const TextStyle(
                  fontSize: FontSizes.large,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: Spacing.small),
              if (shensha.isEmpty)
                const Text(PlaceholderText.noXingshen)
              else
                Wrap(
                  spacing: Spacing.small,
                  runSpacing: Spacing.small,
                  children: shensha
                      .map((s) => _buildShenshaChip(palette, s, type))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(ButtonLabels.close),
        ),
      ],
    );
  }

  Widget _buildShenshaTab(SuiyiPalette palette) {
    final accent = _getShenshaColor(palette, type);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 12.w),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Text(
              '干支: $ganzhi',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.bold,
                color: accent,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          if (shensha.isEmpty)
            Center(
              child: Column(
                children: [
                  SizedBox(height: 20.h),
                  Icon(Icons.info_outline, size: 48.sp, color: palette.faded),
                  SizedBox(height: 8.h),
                  Text(
                    '无神煞信息',
                    style: TextStyle(fontSize: 14.sp, color: palette.quiet),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8.w,
              runSpacing: 8.h,
              children: shensha
                  .map((s) => _buildShenshaChip(palette, s, type))
                  .toList(),
            ),
        ],
      ),
    );
  }

  static Widget _buildShenshaChip(
    SuiyiPalette palette,
    String shensha,
    String type,
  ) {
    final color = _getShenshaColor(palette, type);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Spacing.small,
        vertical: Spacing.small / 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(Radii.small),
        border: Border.all(color: color),
      ),
      child: Text(
        shensha,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  static Color _getShenshaColor(SuiyiPalette palette, String type) {
    switch (type) {
      case ShenshaText.year:
        return ShenshaColors.yearOf(palette);
      case ShenshaText.month:
        return ShenshaColors.monthOf(palette);
      case ShenshaText.day:
        return ShenshaColors.dayOf(palette);
      default:
        return ShenshaColors.defaultOf(palette);
    }
  }
}
