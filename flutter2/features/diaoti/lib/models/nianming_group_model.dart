import 'dart:convert';

/// 年命组数据模型
///
/// 用于存储和管理年命组（多个年命的集合），支持JSON序列化

class NianMingGroup {
  String name;
  List<Map<String, String>> nianMings;
  bool isTimeBased;
  String? birthClockTimeIso;
  String? birthTrueSolarTimeIso;
  String? birthProvince;
  String? birthCity;
  double? birthLongitude;
  double? birthLatitude;

  NianMingGroup({
    required this.name,
    required this.nianMings,
    this.isTimeBased = false,
    this.birthClockTimeIso,
    this.birthTrueSolarTimeIso,
    this.birthProvince,
    this.birthCity,
    this.birthLongitude,
    this.birthLatitude,
  });

  factory NianMingGroup.fromJson(Map<String, dynamic> json) {
    final nianMingsFromJson = json['nianMings'] as List;
    final nianMingsList = nianMingsFromJson
        .map((item) => Map<String, String>.from(item as Map))
        .toList();

    return NianMingGroup(
      name: json['name'] as String,
      nianMings: nianMingsList,
      isTimeBased: json['isTimeBased'] as bool? ?? false,
      birthClockTimeIso: json['birthClockTimeIso'] as String?,
      birthTrueSolarTimeIso: json['birthTrueSolarTimeIso'] as String?,
      birthProvince: json['birthProvince'] as String?,
      birthCity: json['birthCity'] as String?,
      birthLongitude: (json['birthLongitude'] as num?)?.toDouble(),
      birthLatitude: (json['birthLatitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'nianMings': nianMings,
      'isTimeBased': isTimeBased,
      'birthClockTimeIso': birthClockTimeIso,
      'birthTrueSolarTimeIso': birthTrueSolarTimeIso,
      'birthProvince': birthProvince,
      'birthCity': birthCity,
      'birthLongitude': birthLongitude,
      'birthLatitude': birthLatitude,
    };
  }

  static List<NianMingGroup> fromJsonList(String jsonStr) {
    final jsonList = json.decode(jsonStr) as List;
    return jsonList
        .map((item) => NianMingGroup.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  static String toJsonList(List<NianMingGroup> groups) {
    final jsonList = groups.map((group) => group.toJson()).toList();
    return json.encode(jsonList);
  }

  NianMingGroup copyWith({
    String? name,
    List<Map<String, String>>? nianMings,
    bool? isTimeBased,
    String? birthClockTimeIso,
    String? birthTrueSolarTimeIso,
    String? birthProvince,
    String? birthCity,
    double? birthLongitude,
    double? birthLatitude,
  }) {
    return NianMingGroup(
      name: name ?? this.name,
      nianMings: nianMings ?? List.from(this.nianMings),
      isTimeBased: isTimeBased ?? this.isTimeBased,
      birthClockTimeIso: birthClockTimeIso ?? this.birthClockTimeIso,
      birthTrueSolarTimeIso: birthTrueSolarTimeIso ?? this.birthTrueSolarTimeIso,
      birthProvince: birthProvince ?? this.birthProvince,
      birthCity: birthCity ?? this.birthCity,
      birthLongitude: birthLongitude ?? this.birthLongitude,
      birthLatitude: birthLatitude ?? this.birthLatitude,
    );
  }

  @override
  String toString() {
    return 'NianMingGroup(name: $name, nianMings: ${nianMings.length})';
  }
}
