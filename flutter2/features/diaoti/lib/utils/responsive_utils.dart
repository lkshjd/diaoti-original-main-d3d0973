import 'package:flutter/material.dart';

/// 全局响应式参数管理类
class ResponsiveParams {
  // 屏幕尺寸
  final double screenWidth;
  final double screenHeight;
  final bool isSmallScreen;
  final bool isLargeScreen;

  // 布局参数
  final double sidePadding;
  final double cardPadding;
  final double contentMaxWidth;

  // 字体大小
  final double titleFontSize;
  final double bodyFontSize;
  final double smallFontSize;
  final double buttonFontSize;

  ResponsiveParams({required this.screenWidth, required this.screenHeight})
    : isSmallScreen = screenWidth < 400,
      isLargeScreen = screenWidth > 600,
      // 计算布局参数
      sidePadding = screenWidth > 600 ? 24 : 16,
      cardPadding = screenWidth > 600 ? 20 : 16,
      contentMaxWidth = screenWidth > 800 ? 800 : screenWidth,
      // 字体大小
      titleFontSize = (screenWidth / 25).clamp(18.0, 24.0),
      bodyFontSize = (screenWidth / 30).clamp(14.0, 18.0),
      smallFontSize = (screenWidth / 35).clamp(12.0, 16.0),
      buttonFontSize = (screenWidth / 28).clamp(14.0, 18.0);

  /// 从 BuildContext 获取响应式参数
  static ResponsiveParams of(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return ResponsiveParams(screenWidth: size.width, screenHeight: size.height);
  }

  /// 从 Constraints 获取响应式参数
  static ResponsiveParams fromConstraints(BoxConstraints constraints) {
    return ResponsiveParams(
      screenWidth: constraints.maxWidth,
      screenHeight: constraints.maxHeight,
    );
  }
}
