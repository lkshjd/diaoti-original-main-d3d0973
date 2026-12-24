/// 年命组数据服务
/// 
/// 提供年命组数据的持久化存储操作

import 'package:shared_preferences/shared_preferences.dart';
import '../models/nianming_group_model.dart';
import '../constants/diaoti_constants.dart';

class NianMingGroupService {
  static const String _key = StorageKeys.nianmingGroups;

  static Future<List<NianMingGroup>> getAllGroups() async {
    final prefs = await SharedPreferences.getInstance();
    final groupsJson = prefs.getString(_key);
    if (groupsJson != null) {
      return NianMingGroup.fromJsonList(groupsJson);
    }
    return [];
  }

  static Future<bool> saveGroups(List<NianMingGroup> groups) async {
    final prefs = await SharedPreferences.getInstance();
    final groupsJson = NianMingGroup.toJsonList(groups);
    return prefs.setString(_key, groupsJson);
  }

  static Future<bool> addGroup(NianMingGroup group) async {
    final groups = await getAllGroups();
    groups.add(group);
    return saveGroups(groups);
  }

  static Future<bool> updateGroup(int index, NianMingGroup group) async {
    final groups = await getAllGroups();
    if (index >= 0 && index < groups.length) {
      groups[index] = group;
      return saveGroups(groups);
    }
    return false;
  }

  static Future<bool> deleteGroup(int index) async {
    final groups = await getAllGroups();
    if (index >= 0 && index < groups.length) {
      groups.removeAt(index);
      return saveGroups(groups);
    }
    return false;
  }

  static Future<bool> deleteGroups(List<int> indices) async {
    final groups = await getAllGroups();
    final sortedIndices = List<int>.from(indices)..sort((a, b) => b.compareTo(a));
    var success = true;

    for (final index in sortedIndices) {
      if (index >= 0 && index < groups.length) {
        groups.removeAt(index);
      } else {
        success = false;
      }
    }

    if (success) {
      return saveGroups(groups);
    }
    return false;
  }
}
