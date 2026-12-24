/// 用神数据服务
/// 
/// 提供用神JSON数据的加载和查询功能

import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/shen_json_model.dart';
import '../constants/diaoti_constants.dart';

class YongShenService {
  static Future<ShenJsonModel> loadYongShenData() async {
    try {
      final jsonString = await rootBundle.loadString(AssetPaths.yongshen60);
      final jsonMap = json.decode(jsonString) as Map<String, dynamic>;
      return ShenJsonModel.fromJson(jsonMap);
    } catch (e) {
      throw Exception('Failed to load yongshen data: $e');
    }
  }

  static List<String>? getXingShenByNianMing(
    ShenJsonModel model,
    String nianMingGan,
    String nianMingZhi,
    String ganzhiToCheck,
  ) {
    final yongShenKey = '$nianMingGan$nianMingZhi用神';

    if (model.yongShenMap.containsKey(yongShenKey)) {
      final yongShen = model.yongShenMap[yongShenKey]!;

      if (yongShen.ganZhiCollections.containsKey(ganzhiToCheck)) {
        return yongShen.ganZhiCollections[ganzhiToCheck]!.xingShen;
      }
    }

    return null;
  }
}
