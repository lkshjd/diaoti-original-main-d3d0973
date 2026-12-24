import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:diaoti_flutter/models/nianming_group_model.dart';
import 'package:diaoti_flutter/services/nianming_group_manager.dart';
import 'package:diaoti_flutter/constants/diaoti_constants.dart';
import 'package:diaoti_flutter/pages/nianming_group_manager_page.dart';

/// 年命组选择器回调
/// [group] 选中的年命组
/// [nianMings] 年命组中的年命列表（格式：['甲子', '乙丑', ...]）
typedef OnNianMingGroupSelected = void Function(NianMingGroup group, List<String> nianMings);

/// 可复用的年命组选择器 Widget
/// 
/// 提供年命组选择、年命组管理功能
class NianMingGroupSelector extends StatefulWidget {
  /// 初始选中的年命组名称
  final String? initialGroupName;
  
  /// 选中年命组时的回调
  final OnNianMingGroupSelected? onGroupSelected;
  
  /// 选中年命时的回调
  final ValueChanged<String>? onNianMingSelected;
  
  /// 是否显示年命组管理按钮（设置图标）
  final bool showManageButton;
  
  /// 是否显示年命选择器（当需要选择一个具体的年命时启用）
  final bool showNianMingSelector;

  const NianMingGroupSelector({
    super.key,
    this.initialGroupName,
    this.onGroupSelected,
    this.onNianMingSelected,
    this.showManageButton = true,
    this.showNianMingSelector = false,
  });

  @override
  State<NianMingGroupSelector> createState() => NianMingGroupSelectorState();
}

class NianMingGroupSelectorState extends State<NianMingGroupSelector> {
  final NianMingGroupManager _manager = NianMingGroupManager();
  List<NianMingGroup> _groups = [];
  NianMingGroup? _selectedGroup;
  String? _selectedNianMing;
  List<String> _selectedGroupNianMings = [];

  @override
  void initState() {
    super.initState();
    _loadGroups();
    _manager.addListener(_onGroupsChanged);
  }

  @override
  void dispose() {
    _manager.removeListener(_onGroupsChanged);
    super.dispose();
  }

  void _loadGroups() async {
    await _manager.loadGroups();
    setState(() {
      _groups = _manager.groups;
      if (_groups.isEmpty) {
        _selectedGroup = null;
        _selectedGroupNianMings = [];
        _selectedNianMing = null;
        return;
      }
      // 如果有初始选中的组，应用它
      if (widget.initialGroupName != null) {
        final group = _groups.firstWhere(
          (g) => g.name == widget.initialGroupName,
          orElse: () => _groups.first,
        );
        _applyGroup(group);
      } else {
        _applyGroup(_groups.first);
      }
    });
  }

  void _onGroupsChanged() {
    setState(() {
      _groups = _manager.groups;
      // 如果当前选中的组已被删除，重置选择
      if (_selectedGroup != null && !_groups.contains(_selectedGroup)) {
        _selectedGroup = _groups.isNotEmpty ? _groups.first : null;
        if (_selectedGroup != null) {
          _applyGroup(_selectedGroup!);
        } else {
          _selectedGroupNianMings = [];
          _selectedNianMing = null;
        }
      }
    });
  }

  void _applyGroup(NianMingGroup group) {
    List<String> nianMings = group.nianMings
        .map((n) => '${n['gan']}${n['zhi']}')
        .toList();
    setState(() {
      _selectedGroup = group;
      _selectedGroupNianMings = nianMings;
      _selectedNianMing = nianMings.isNotEmpty ? nianMings.first : null;
    });
    widget.onGroupSelected?.call(group, nianMings);
    if (_selectedNianMing != null) {
      widget.onNianMingSelected?.call(_selectedNianMing!);
    }
  }

  void _selectNianMing(String nianMing) {
    setState(() {
      _selectedNianMing = nianMing;
    });
    widget.onNianMingSelected?.call(nianMing);
  }

  /// 显示年命组管理器弹窗
  void showManager() {
    _showNianMingGroupManagerDialog();
  }

  @override
  Widget build(BuildContext context) {
    if (_groups.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Text(
              PlaceholderText.noGroupSelected,
              style: TextStyle(color: SuiyiPalette.of(context).quiet, fontSize: FontSizes.medium.sp),
            ),
          ),
          if (widget.showManageButton)
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: showManager,
              tooltip: '年命组管理',
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 年命组选择行
        Row(
          children: [
            Expanded(
              child: _buildGroupChips(),
            ),
            if (widget.showManageButton)
              IconButton(
                icon: const Icon(Icons.settings),
                onPressed: showManager,
                tooltip: '年命组管理',
              ),
          ],
        ),
        // 年命选择行（可选）
        if (widget.showNianMingSelector && _selectedGroupNianMings.isNotEmpty) ...[
          SizedBox(height: 8.h),
          _buildNianMingChips(),
        ],
      ],
    );
  }

  Widget _buildGroupChips() {
    return SizedBox(
      height: 36.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _groups.length,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final group = _groups[index];
          return FilterChip(
            label: Text(group.name),
            selected: _selectedGroup?.name == group.name,
            onSelected: (selected) {
              if (selected) _applyGroup(group);
            },
          );
        },
      ),
    );
  }

  Widget _buildNianMingChips() {
    return SizedBox(
      height: 36.h,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: _selectedGroupNianMings.length,
        separatorBuilder: (_, __) => SizedBox(width: 8.w),
        itemBuilder: (context, index) {
          final nianMing = _selectedGroupNianMings[index];
          return ChoiceChip(
            label: Text(nianMing),
            selected: _selectedNianMing == nianMing,
            onSelected: (selected) {
              if (selected) _selectNianMing(nianMing);
            },
          );
        },
      ),
    );
  }

  // ==================== 年命组管理弹窗相关代码 ====================

  void _showNianMingGroupManagerDialog() {
    NianMingGroupManagerPage.showAsDialog(
      context,
      manager: _manager,
      onGroupSelected: (group) {
        _applyGroup(group);
      },
    );
  }
}

// =============================================================================
// 公共年命组选择器工具类（可被所有页面复用）
// =============================================================================

/// 公共年命组选择器弹窗工具类
///
/// 提供统一的底部弹窗方式打开年命组选择器
/// 使用示例：
///   NianMingGroupSheet.show(
///     context,
///     hintText: '选择年命组以自动填入八字信息',
///     onGroupSelected: (group, nianMings) { ... },
///   );
class NianMingGroupSheet {
  /// 显示年命组选择器弹窗
  ///
  /// [context] BuildContext
  /// [title] 弹窗标题，默认"年命组选择"
  /// [hintText] 提示文本
  /// [sheetHeight] 弹窗高度比例，默认0.5
  /// [onGroupSelected] 选中年命组回调
  static void show(
    BuildContext context, {
    String title = '年命组选择',
    String? hintText,
    double sheetHeight = 0.5,
    OnNianMingGroupSelected? onGroupSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => NianMingGroupSheetContent(
        hintText: hintText,
        onGroupSelected: onGroupSelected,
      ),
    );
  }
}

/// 公共年命组选择器内容组件
///
/// 可直接嵌入任何页面或弹窗中使用
/// 特性：显示年命组列表 + 年命列表 + 管理按钮
class NianMingGroupSheetContent extends StatefulWidget {
  /// 顶部提示文本
  final String? hintText;

  /// 选中年命组时的回调
  final OnNianMingGroupSelected? onGroupSelected;

  const NianMingGroupSheetContent({
    super.key,
    this.hintText,
    this.onGroupSelected,
  });

  @override
  State<NianMingGroupSheetContent> createState() => _NianMingGroupSheetContentState();
}

class _NianMingGroupSheetContentState extends State<NianMingGroupSheetContent> {
  final GlobalKey<NianMingGroupSelectorState> _selectorKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.5,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('关闭', style: TextStyle(fontSize: 16)),
                  ),
                  Text(
                    '年命组选择',
                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 60.w),
                ],
              ),
            ),
            Divider(height: 1),
            Expanded(
              child: Padding(
                padding: EdgeInsets.all(16.w),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.hintText != null)
                      Padding(
                        padding: EdgeInsets.only(bottom: 12.h),
                        child: Text(
                          widget.hintText!,
                          style: TextStyle(color: SuiyiPalette.of(context).quiet, fontSize: FontSizes.medium.sp),
                        ),
                      ),
                    Expanded(
                      child: NianMingGroupSelector(
                        key: _selectorKey,
                        showNianMingSelector: true,
                        showManageButton: true,
                        onGroupSelected: (group, nianMings) {
                          widget.onGroupSelected?.call(group, nianMings);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
