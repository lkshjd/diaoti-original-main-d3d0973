/// 天星数据服务
///
/// 提供天星JSON数据的加载功能

import 'dart:convert';
import 'package:flutter/services.dart';
import '../constants/diaoti_constants.dart';

class TianXingService {
  /// 加载天星数据（返回Map，以title如"甲子化曜"为key）
  static Future<Map<String, dynamic>> loadTianXingData() async {
    try {
      final jsonString = await rootBundle.loadString(AssetPaths.tianxingYongshen);
      final List<dynamic> decoded = json.decode(jsonString) as List<dynamic>;
      // 转换为Map，key为title（如"甲子化曜"）
      final result = <String, dynamic>{};
      for (final item in decoded) {
        if (item is Map<String, dynamic> && item.containsKey('title')) {
          result[item['title'] as String] = item;
        }
      }
      return result;
    } catch (e) {
      throw Exception('Failed to load tianxing data: $e');
    }
  }
}
