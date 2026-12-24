/// 主页面状态管理 Cubit
library;

import 'package:flutter/material.dart';
import 'package:diaoti_flutter/models/nianming_group_model.dart';
import 'package:diaoti_flutter/services/nianming_group_manager.dart';
import 'package:diaoti_flutter/models/shen_json_model.dart';
import 'package:diaoti_flutter/services/yongshen_service.dart';
import 'package:diaoti_flutter/utils/diaoti_utils.dart';
import 'package:diaoti_flutter/models/constants.dart';

class MainPageState {
  final String selectedDun;
  final String selectedGan;
  final List<String> filteredZhi;
  final String selectedZhi;
  final int selectedZaNum;
  final List<Map<String, String>> nianMingList;
  final Map<String, List<Map<String, dynamic>>> highlightedGanZhi;
  final List<List<String>> gridData;
  final ShenJsonModel? yongShenModel;
  final List<NianMingGroup> nianMingGroups;
  final bool isLoading;
  final int currentIndex;

  const MainPageState({
    this.selectedDun = '阳遁',
    this.selectedGan = '甲',
    this.filteredZhi = const ['子', '丑', '寅', '卯', '辰', '巳'],
    this.selectedZhi = '子',
    this.selectedZaNum = 1,
    this.nianMingList = const [],
    this.highlightedGanZhi = const {},
    this.gridData = const [],
    this.yongShenModel,
    this.nianMingGroups = const [],
    this.isLoading = false,
    this.currentIndex = 0,
  });

  MainPageState copyWith({
    String? selectedDun,
    String? selectedGan,
    List<String>? filteredZhi,
    String? selectedZhi,
    int? selectedZaNum,
    List<Map<String, String>>? nianMingList,
    Map<String, List<Map<String, dynamic>>>? highlightedGanZhi,
    List<List<String>>? gridData,
    ShenJsonModel? yongShenModel,
    List<NianMingGroup>? nianMingGroups,
    bool? isLoading,
    int? currentIndex,
  }) {
    return MainPageState(
      selectedDun: selectedDun ?? this.selectedDun,
      selectedGan: selectedGan ?? this.selectedGan,
      filteredZhi: filteredZhi ?? this.filteredZhi,
      selectedZhi: selectedZhi ?? this.selectedZhi,
      selectedZaNum: selectedZaNum ?? this.selectedZaNum,
      nianMingList: nianMingList ?? this.nianMingList,
      highlightedGanZhi: highlightedGanZhi ?? this.highlightedGanZhi,
      gridData: gridData ?? this.gridData,
      yongShenModel: yongShenModel ?? this.yongShenModel,
      nianMingGroups: nianMingGroups ?? this.nianMingGroups,
      isLoading: isLoading ?? this.isLoading,
      currentIndex: currentIndex ?? this.currentIndex,
    );
  }
}
