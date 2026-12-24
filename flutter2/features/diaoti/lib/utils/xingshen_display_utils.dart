/// 星神显示工具类
///
/// 封装星神匹配逻辑，供九宫格等组件复用
library;

import '../models/shen_json_model.dart';

/// 星神匹配结果（用于显示）
class XingshenMatchResult {
  /// 匹配的星神名称列表
  final List<String> xingShenList;
  /// 对应的年命列表（与星神一一对应）
  final List<String> nianMingList;
  /// 匹配数量
  int get count => xingShenList.length;
  bool get isEmpty => xingShenList.isEmpty;
  bool get isNotEmpty => xingShenList.isNotEmpty;

  XingshenMatchResult({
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
}

class XingshenDisplayUtils {
  XingshenDisplayUtils._();

  /// 匹配星神（与 DiaotiByTimePage 中 _updateHighlightedGanZhi 逻辑完全一致）
  ///
  /// [nianMingList] 年命列表，每个元素为 {gan: '甲', zhi: '子'}
  /// [yongShenModel] 用神模型
  /// [ganzhiToMatch] 要匹配的干支（如'甲子'）
  static XingshenMatchResult matchXingshen(
    List<Map<String, String>> nianMingList,
    ShenJsonModel? yongShenModel,
    String ganzhiToMatch,
  ) {
    if (nianMingList.isEmpty || ganzhiToMatch.isEmpty || yongShenModel == null) {
      return XingshenMatchResult(xingShenList: [], nianMingList: []);
    }

    final xingShenList = <String>[];
    final nianMingResultList = <String>[];

    for (int i = 0; i < nianMingList.length; i++) {
      final nianMing = nianMingList[i];
      final nianMingGanzhi = '${nianMing['gan']}${nianMing['zhi']}';
      final yongShenKey = '$nianMingGanzhi用神';

      if (yongShenModel.yongShenMap.containsKey(yongShenKey)) {
        final yongShen = yongShenModel.yongShenMap[yongShenKey]!;
        // 与 _updateHighlightedGanZhi 逻辑完全一致：遍历该年命用神的所有干支集合
        yongShen.ganZhiCollections.forEach((ganzhi, collection) {
          if (ganzhi == ganzhiToMatch) {
            for (final xingShen in collection.xingShen) {
              xingShenList.add(xingShen);
              nianMingResultList.add(nianMingGanzhi);
            }
          }
        });
      }
    }

    return XingshenMatchResult(
      xingShenList: xingShenList,
      nianMingList: nianMingResultList,
    );
  }
}
