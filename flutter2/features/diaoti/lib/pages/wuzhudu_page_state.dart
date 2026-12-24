library;

/// 五主度页面状态管理
///
/// 管理五主度页面的所有状态

import 'package:flutter/material.dart';
import 'package:diaoti_flutter/services/wuzhudu_service.dart';
import 'package:diaoti_flutter/widgets/mansions_chart_painter.dart';
import 'package:diaoti_flutter/utils/star_mansions_calc.dart';

/// 五主度页面状态
class WuzhuduPageState {
  // ============================================================================
  // 时间选择状态
  // ============================================================================
  final int year;
  final int month;
  final int day;
  final int hour;
  final int minute;
  final int second;

  // ============================================================================
  // 计算结果状态
  // ============================================================================
  final String resultText;
  final bool isCalculating;
  final bool isLoadingMapping;
  final Map<String, dynamic>? mapping;
  final String? error;

  // ============================================================================
  // 二十八宿数据
  // ============================================================================
  final List<MansionResult>? mansionsData;

  // ============================================================================
  // 五主度标注
  // ============================================================================
  final List<WuZhuDuMarker> markers;

  // ============================================================================
  // 构造函数
  // ============================================================================

  const WuzhuduPageState({
    this.year = 0,
    this.month = 0,
    this.day = 0,
    this.hour = 0,
    this.minute = 0,
    this.second = 0,
    this.resultText = '',
    this.isCalculating = false,
    this.isLoadingMapping = true,
    this.mapping,
    this.error,
    this.mansionsData,
    this.markers = const [],
  });

  /// 创建默认状态（当前时间）
  factory WuzhuduPageState.initial() {
    final now = DateTime.now();
    return WuzhuduPageState(
      year: now.year,
      month: now.month,
      day: now.day,
      hour: now.hour,
      minute: now.minute,
      second: now.second,
    );
  }

  // ============================================================================
  // 复制方法
  // ============================================================================

  WuzhuduPageState copyWith({
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
    String? resultText,
    bool? isCalculating,
    bool? isLoadingMapping,
    Map<String, dynamic>? mapping,
    String? error,
    List<MansionResult>? mansionsData,
    List<WuZhuDuMarker>? markers,
  }) {
    return WuzhuduPageState(
      year: year ?? this.year,
      month: month ?? this.month,
      day: day ?? this.day,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      second: second ?? this.second,
      resultText: resultText ?? this.resultText,
      isCalculating: isCalculating ?? this.isCalculating,
      isLoadingMapping: isLoadingMapping ?? this.isLoadingMapping,
      mapping: mapping ?? this.mapping,
      error: error,
      mansionsData: mansionsData ?? this.mansionsData,
      markers: markers ?? this.markers,
    );
  }

  // ============================================================================
  // 便捷方法
  // ============================================================================

  /// 获取格式化的时间字符串
  String get formattedTime {
    return '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')} ${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}:${second.toString().padLeft(2, '0')}';
  }

  /// 获取DateTime对象
  DateTime get dateTime {
    return DateTime(year, month, day, hour, minute, second);
  }

  /// 是否可以计算
  bool get canCalculate => !isCalculating && !isLoadingMapping && mapping != null;

  /// 是否有计算结果
  bool get hasResult => resultText.isNotEmpty && mansionsData != null;
}

/// 五主度页面状态管理器
///
/// 提供状态管理和业务逻辑分离
class WuzhuduPageStateManager {
  WuzhuduPageState _state;

  WuzhuduPageStateManager() : _state = WuzhuduPageState.initial();

  /// 获取当前状态
  WuzhuduPageState get state => _state;

  /// 更新状态
  void update(WuzhuduPageState newState) {
    _state = newState;
  }

  // ============================================================================
  // 时间更新
  // ============================================================================

  /// 设置时间
  void setTime({
    int? year,
    int? month,
    int? day,
    int? hour,
    int? minute,
    int? second,
  }) {
    _state = _state.copyWith(
      year: year,
      month: month,
      day: day,
      hour: hour,
      minute: minute,
      second: second,
    );
  }

  // ============================================================================
  // 映射加载
  // ============================================================================

  /// 设置映射数据加载完成
  void setMappingLoaded(Map<String, dynamic> mapping) {
    _state = _state.copyWith(
      mapping: mapping,
      isLoadingMapping: false,
    );
  }

  /// 设置映射加载错误，使用默认映射
  void setMappingError() {
    _state = _state.copyWith(
      mapping: {
        '斗指': kDefaultDouZhiMapping,
        '日躔': kDefaultRiChanMapping,
      },
      isLoadingMapping: false,
    );
  }

  // ============================================================================
  // 计算
  // ============================================================================

  /// 开始计算
  void startCalculating() {
    _state = _state.copyWith(
      isCalculating: true,
      resultText: '正在计算...',
      error: null,
    );
  }

  /// 计算完成
  void calculationComplete(WuzhuduResult result) {
    // 将服务层的marker数据转换为widget层的marker数据
    final markers = result.markers.map((m) => WuZhuDuMarker(
      label: m.label,
      degree: m.degree,
      color: Color(m.colorValue),
    )).toList();

    _state = _state.copyWith(
      isCalculating: false,
      resultText: result.resultText,
      mansionsData: result.mansions,
      markers: markers,
      error: null,
    );
  }

  /// 计算错误
  void calculationError(String error, String stackTrace) {
    _state = _state.copyWith(
      isCalculating: false,
      resultText: '计算错误: $error\n$stackTrace',
      error: error,
      mansionsData: null,
      markers: [],
    );
  }

  // ============================================================================
  // 重置
  // ============================================================================

  /// 重置为当前时间
  void resetToNow() {
    final now = DateTime.now();
    _state = WuzhuduPageState(
      year: now.year,
      month: now.month,
      day: now.day,
      hour: now.hour,
      minute: now.minute,
      second: now.second,
    );
  }
}
