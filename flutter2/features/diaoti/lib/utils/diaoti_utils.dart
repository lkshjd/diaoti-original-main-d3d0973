/// 吊替计算工具类
/// 
/// 提供吊替相关的核心计算逻辑

import '../models/constants.dart';

class DiaotiUtils {
  DiaotiUtils._();

  /// 调替函数 - 根据起始干支和圈数生成甲子序列
  static List<String> diaoti(String ganzhi, bool yinyang, int num) {
    final ganzhiList = <String>[];
    final newNum = num * 9;

    if (!sixtyJia.contains(ganzhi)) {
      return [];
    }
    final ganzhiIndex = sixtyJia.indexOf(ganzhi);

    final totalNeeded = newNum + 1;
    if (ganzhiIndex + totalNeeded <= 60) {
      ganzhiList.addAll(sixtyJia.sublist(ganzhiIndex, ganzhiIndex + totalNeeded));
    } else {
      final firstPart = sixtyJia.sublist(ganzhiIndex, 60);
      final secondPart = sixtyJia.sublist(0, totalNeeded - firstPart.length);
      ganzhiList.addAll([...firstPart, ...secondPart]);
    }

    return ganzhiList;
  }

  /// 给传来的列表添加纳音
  static List<String> addNayin(List<String> inputList) {
    final resultList = <String>[];
    for (final item in inputList) {
      final ganzhiPure = item.split(' ').first;
      for (final entry in jiaZiNaYin.entries) {
        if (entry.key.contains(ganzhiPure)) {
          resultList.add('$item ${entry.value}');
          break;
        }
      }
    }
    return resultList;
  }

  /// 获取符合奇偶匹配的地支
  static List<String> getFilteredZhi(String selectedGan) {
    final ganType = ganOddEven[selectedGan]!;
    return zhi.where((z) => zhiOddEven[z] == ganType).toList();
  }

  /// 获取九宫格顺序
  static List<int> getOrderList(bool isYangDun) {
    // 标准洛书飞行路径 (紫白九星)
    return isYangDun
        ? [5, 9, 6, 7, 2, 8, 3, 4, 1]
        : [5, 1, 4, 3, 8, 2, 7, 6, 9];
  }

  /// 获取干支的纳音
  static String? getNayin(String ganzhi) {
    for (final entry in jiaZiNaYin.entries) {
      if (entry.key.contains(ganzhi)) {
        return entry.value;
      }
    }
    return null;
  }

  /// 验证干支是否有效
  static bool isValidGanzhi(String ganzhi) {
    return sixtyJia.contains(ganzhi);
  }

  /// 获取干支在六十甲子中的索引
  static int? getGanzhiIndex(String ganzhi) {
    final index = sixtyJia.indexOf(ganzhi);
    return index >= 0 ? index : null;
  }

  /// 生成九宫格数据
  static List<List<String>> generateGrid(
    String ganzhi,
    bool isYangDun,
    int num,
  ) {
    final diaotiList = diaoti(ganzhi, isYangDun, num);
    final nayinList = addNayin(diaotiList);
    final orderList = getOrderList(isYangDun);

    if (nayinList.isEmpty) {
      return List.generate(9, (_) => <String>[]);
    }

    final grid = List.generate(9, (_) => <String>[]);
    for (var i = 0; i < nayinList.length; i++) {
      final index = orderList[i % 9] - 1;
      grid[index].add(nayinList[i]);
    }

    return grid;
  }
}
