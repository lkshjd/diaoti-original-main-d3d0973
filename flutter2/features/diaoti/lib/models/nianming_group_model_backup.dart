// 年命组数据模型备份
class NianMingGroup {
  String name; // 年命组名称
  List<Map<String, String>> nianMings; // 年命列表

  NianMingGroup({required this.name, required this.nianMings});

  // 从JSON解析
  factory NianMingGroup.fromJson(Map<String, dynamic> json) {
    var nianMingsFromJson = json['nianMings'] as List;
    List<Map<String, String>> nianMingsList = nianMingsFromJson
        .map((item) => Map<String, String>.from(item as Map))
        .toList();

    return NianMingGroup(
      name: json['name'] as String,
      nianMings: nianMingsList,
    );
  }

  // 转换为JSON
  Map<String, dynamic> toJson() {
    return {'name': name, 'nianMings': nianMings};
  }
}
