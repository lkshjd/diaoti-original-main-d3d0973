import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class YongShenDataService {
  static Future<Map<String, dynamic>> loadYongShenData() async {
    try {
      // 读取资产目录中的JSON文件
      final jsonString = await rootBundle.loadString('assets/六十用神.json');
      final jsonData = json.decode(jsonString);
      return jsonData;
    } catch (e) {
      // 如果读取失败，返回空Map
      print('读取用神数据失败: $e');
      return {};
    }
  }

  // 根据年命获取对应的干支集合
  static Future<List<String>> getGanzhiListForNianMing(
    String nianMing,
    Map<String, dynamic> yongShenData,
  ) async {
    try {
      // 构造用神键名
      final yongShenKey = '${nianMing}用神';

      // 检查数据是否存在
      if (!yongShenData.containsKey(yongShenKey)) {
        print('未找到年命 $nianMing 对应的用神数据');
        return ['甲子', '乙丑', '丙寅', '丁卯', '戊辰']; // 默认返回
      }

      // 获取干支集合
      final ganzhiCollection = yongShenData[yongShenKey]['干支集合'];

      if (ganzhiCollection == null) {
        print('年命 $nianMing 的用神数据中未找到干支集合');
        return ['甲子', '乙丑', '丙寅', '丁卯', '戊辰']; // 默认返回
      }

      // 将Map的键转换为List
      final ganzhiList = ganzhiCollection.keys.toList().cast<String>();
      return ganzhiList;
    } catch (e) {
      print('获取年命 $nianMing 的干支集合失败: $e');
      return ['甲子', '乙丑', '丙寅', '丁卯', '戊辰']; // 默认返回
    }
  }

  // 根据干支获取对应的星神列表
  static Future<Map<String, List<String>>> getXingShenMapForGanzhiList(
    List<String> ganzhiList,
    String nianMing,
    Map<String, dynamic> yongShenData,
  ) async {
    try {
      final xingShenMap = <String, List<String>>{};

      // 构造用神键名
      final yongShenKey = '${nianMing}用神';

      // 检查数据是否存在
      if (!yongShenData.containsKey(yongShenKey)) {
        print('未找到年命 $nianMing 对应的用神数据');
        return xingShenMap;
      }

      // 获取干支集合
      final ganzhiCollection = yongShenData[yongShenKey]['干支集合'];

      if (ganzhiCollection == null) {
        print('年命 $nianMing 的用神数据中未找到干支集合');
        return xingShenMap;
      }

      // 遍历干支列表，获取每个干支对应的星神
      for (final ganzhi in ganzhiList) {
        if (ganzhiCollection.containsKey(ganzhi)) {
          final xingShenData = ganzhiCollection[ganzhi]['星神'];
          if (xingShenData != null && xingShenData is List) {
            xingShenMap[ganzhi] = xingShenData.cast<String>();
          }
        }
      }

      return xingShenMap;
    } catch (e) {
      print('获取干支列表的星神数据失败: $e');
      return <String, List<String>>{};
    }
  }
}
