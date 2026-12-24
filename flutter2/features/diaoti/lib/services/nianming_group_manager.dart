/// 年命组状态管理器
/// 
/// 使用 ChangeNotifier 实现的年命组状态管理
/// 支持年命组的 CRUD 操作和持久化存储

import 'package:flutter/foundation.dart';
import '../models/nianming_group_model.dart';
import 'nianming_group_service.dart';

class NianMingGroupManager extends ChangeNotifier {
  static final NianMingGroupManager _instance =
      NianMingGroupManager._internal();

  factory NianMingGroupManager() => _instance;

  NianMingGroupManager._internal();

  List<NianMingGroup> _groups = [];
  List<NianMingGroup> get groups => _groups;

  bool get isEmpty => _groups.isEmpty;
  int get length => _groups.length;

  Future<void> loadGroups() async {
    _groups = await NianMingGroupService.getAllGroups();
    notifyListeners();
  }

  Future<bool> addGroup(NianMingGroup group) async {
    final result = await NianMingGroupService.addGroup(group);
    if (result) {
      await loadGroups();
    }
    return result;
  }

  Future<bool> updateGroup(int index, NianMingGroup group) async {
    final result = await NianMingGroupService.updateGroup(index, group);
    if (result) {
      await loadGroups();
    }
    return result;
  }

  Future<bool> deleteGroup(int index) async {
    final result = await NianMingGroupService.deleteGroup(index);
    if (result) {
      await loadGroups();
    }
    return result;
  }

  Future<bool> deleteGroups(List<int> indices) async {
    final result = await NianMingGroupService.deleteGroups(indices);
    if (result) {
      await loadGroups();
    }
    return result;
  }

  Future<bool> saveGroups(List<NianMingGroup> groups) async {
    final result = await NianMingGroupService.saveGroups(groups);
    if (result) {
      _groups = groups;
      notifyListeners();
    }
    return result;
  }

  NianMingGroup? getGroup(int index) {
    if (index >= 0 && index < _groups.length) {
      return _groups[index];
    }
    return null;
  }

  void clear() {
    _groups = [];
    notifyListeners();
  }
}
