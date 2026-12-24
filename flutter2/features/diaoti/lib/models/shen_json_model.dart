/// 用神JSON数据模型
library;

/// 用神数据模型
class ShenJsonModel {
  Map<String, YongShen> yongShenMap;

  ShenJsonModel({required this.yongShenMap});

  factory ShenJsonModel.fromJson(Map<String, dynamic> json) {
    final yongShenMap = <String, YongShen>{};
    json.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        yongShenMap[key] = YongShen.fromJson(value);
      }
    });
    return ShenJsonModel(yongShenMap: yongShenMap);
  }
}

/// 用神类
class YongShen {
  Map<String, dynamic>? baseConfig;
  Map<String, GanZhiCollection> ganZhiCollections;

  YongShen({
    this.baseConfig,
    required this.ganZhiCollections,
  });

  factory YongShen.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? baseConfig;
    final ganZhiCollections = <String, GanZhiCollection>{};

    json.forEach((key, value) {
      if (key == '基础配置' && value is Map<String, dynamic>) {
        baseConfig = value;
      } else if (key == '干支集合' && value is Map<String, dynamic>) {
        value.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            ganZhiCollections[k] = GanZhiCollection.fromJson(v);
          }
        });
      }
    });

    return YongShen(
      baseConfig: baseConfig,
      ganZhiCollections: ganZhiCollections,
    );
  }
}

/// 干支集合类
class GanZhiCollection {
  List<String> xingShen;

  GanZhiCollection({required this.xingShen});

  factory GanZhiCollection.fromJson(Map<String, dynamic> json) {
    List<String> xingShen = [];
    json.forEach((key, value) {
      if (key == '星神' && value is List) {
        xingShen = List<String>.from(value);
      }
    });
    return GanZhiCollection(xingShen: xingShen);
  }
}
