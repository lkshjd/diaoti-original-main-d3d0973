import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:diaoti_flutter/models/nianming_group_model.dart';
import 'package:diaoti_flutter/models/constants.dart';
import 'package:diaoti_flutter/services/nianming_group_manager.dart';
import 'package:diaoti_flutter/constants/diaoti_constants.dart';
import 'package:diaoti_flutter/widgets/wheel_date_time_picker.dart';
import 'package:diaoti_flutter/utils/ming_gong_calc.dart';
import 'package:diaoti_flutter/utils/true_solar_time.dart';
import 'package:diaoti_flutter/moira/core/cities.dart';

/// 年命组管理页面
///
/// 提供统一的年命组管理界面，包括：
/// - 查看所有年命组
/// - 新建年命组（支持手动模式和时间输入模式）
/// - 编辑年命组
/// - 删除选中的年命组
///
/// [onGroupSelected] 可选回调，当用户点击某个年命组时会调用
class NianMingGroupManagerPage extends StatefulWidget {
  final NianMingGroupManager manager;
  final void Function(NianMingGroup group)? onGroupSelected;
  final bool openCreateTimeMode;

  const NianMingGroupManagerPage({
    super.key,
    required this.manager,
    this.onGroupSelected,
    this.openCreateTimeMode = false,
  });

  /// 显示年命组管理页面
  static Future<void> show(
    BuildContext context, {
    required NianMingGroupManager manager,
    void Function(NianMingGroup group)? onGroupSelected,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => NianMingGroupManagerPage(
          manager: manager,
          onGroupSelected: onGroupSelected,
        ),
      ),
    );
  }

  /// 显示年命组管理对话框（兼容旧代码）
  static Future<void> showAsDialog(
    BuildContext context, {
    required NianMingGroupManager manager,
    void Function(NianMingGroup group)? onGroupSelected,
    bool openCreateTimeMode = false,
  }) {
    return showDialog(
      context: context,
      builder: (dialogContext) {
        // 与列表卡片同一套圆角，保证整页外框与内部圆角矩形一致
        final outerRadius = BorderRadius.circular(Radii.large.r);
        return Dialog(
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 24.h),
          shape: RoundedRectangleBorder(borderRadius: outerRadius),
          clipBehavior: Clip.antiAlias,
          backgroundColor: Theme.of(dialogContext).colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 3,
          child: SizedBox(
            width: MediaQuery.of(dialogContext).size.width * 0.85,
            height: MediaQuery.of(dialogContext).size.height * 0.65,
            child: ClipRRect(
              borderRadius: outerRadius,
              child: NianMingGroupManagerPage(
                manager: manager,
                openCreateTimeMode: openCreateTimeMode,
                onGroupSelected: (group) {
                  onGroupSelected?.call(group);
                  Navigator.of(dialogContext).pop();
                },
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  State<NianMingGroupManagerPage> createState() => _NianMingGroupManagerPageState();
}

class _NianMingGroupManagerPageState extends State<NianMingGroupManagerPage> {
  late List<NianMingGroup> _groups;
  late List<bool> _selectedGroups;

  @override
  void initState() {
    super.initState();
    _groups = widget.manager.groups;
    _selectedGroups = List.generate(_groups.length, (_) => false);
    widget.manager.addListener(_onGroupsChanged);
    if (widget.openCreateTimeMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCreateDialog(forceTimeMode: true);
      });
    }
  }

  @override
  void dispose() {
    widget.manager.removeListener(_onGroupsChanged);
    super.dispose();
  }

  void _onGroupsChanged() {
    setState(() {
      _groups = widget.manager.groups;
      // 同步选中状态
      if (_selectedGroups.length != _groups.length) {
        _selectedGroups = List.generate(_groups.length, (i) => i < _selectedGroups.length ? _selectedGroups[i] : false);
      }
    });
  }

  void _selectAll() {
    setState(() {
      for (int i = 0; i < _selectedGroups.length; i++) {
        _selectedGroups[i] = true;
      }
    });
  }

  void _invertSelect() {
    setState(() {
      for (int i = 0; i < _selectedGroups.length; i++) {
        _selectedGroups[i] = !_selectedGroups[i];
      }
    });
  }

  Future<void> _deleteSelected() async {
    List<int> indicesToDelete = [];
    for (int i = 0; i < _selectedGroups.length; i++) {
      if (_selectedGroups[i]) indicesToDelete.add(i);
    }

    if (indicesToDelete.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除选中的 ${indicesToDelete.length} 个年命组吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(ButtonLabels.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('${ButtonLabels.confirm}删除'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (int i = indicesToDelete.length - 1; i >= 0; i--) {
        await widget.manager.deleteGroup(indicesToDelete[i]);
      }
      setState(() {
        _selectedGroups = List.generate(_groups.length, (_) => false);
      });
    }
  }

  void _showCreateDialog({bool forceTimeMode = false}) {
    _showGroupDialog(
      title: DialogText.newGroup,
      name: '',
      nianMings: [
        {
          'gan': gan.first,
          'zhi': zhi.first,
          'filteredZhi': _getFilteredZhi(gan.first).join(','),
        },
      ],
      index: null,
      forceTimeMode: forceTimeMode,
    );
  }

  void _showEditDialog(int index) {
    final group = _groups[index];
    _showGroupDialog(
      title: DialogText.editGroup,
      name: group.name,
      nianMings: group.nianMings.map((n) {
        final copy = Map<String, String>.from(n);
        if (!copy.containsKey('filteredZhi')) {
          copy['filteredZhi'] = _getFilteredZhi(copy['gan'] ?? '甲').join(',');
        }
        return copy;
      }).toList(),
      index: index,
    );
  }

  Future<void> _showGroupDialog({
    required String title,
    required String name,
    required List<Map<String, String>> nianMings,
    required int? index,
    bool forceTimeMode = false,
  }) async {
    final currentGroup = index == null ? null : _groups[index];
    await showDialog(
      context: context,
      builder: (ctx) => _NianMingGroupDialog(
        title: title,
        initialName: name,
        nianMings: nianMings,
        initialIsTimeMode: forceTimeMode || (currentGroup?.isTimeBased ?? false),
        initialBirthClockTimeIso: currentGroup?.birthClockTimeIso,
        initialBirthTrueSolarTimeIso: currentGroup?.birthTrueSolarTimeIso,
        initialBirthProvince: currentGroup?.birthProvince,
        initialBirthCity: currentGroup?.birthCity,
        initialBirthLongitude: currentGroup?.birthLongitude,
        initialBirthLatitude: currentGroup?.birthLatitude,
        allGroups: _groups,
        currentIndex: index,
        onSave: (
          newName,
          newNianMings, {
          required isTimeBased,
          birthClockTimeIso,
          birthTrueSolarTimeIso,
          birthProvince,
          birthCity,
          birthLongitude,
          birthLatitude,
        }) async {
          if (index == null) {
            await widget.manager.addGroup(
              NianMingGroup(
                name: newName,
                nianMings: List.from(newNianMings),
                isTimeBased: isTimeBased,
                birthClockTimeIso: birthClockTimeIso,
                birthTrueSolarTimeIso: birthTrueSolarTimeIso,
                birthProvince: birthProvince,
                birthCity: birthCity,
                birthLongitude: birthLongitude,
                birthLatitude: birthLatitude,
              ),
            );
          } else {
            await widget.manager.updateGroup(
              index,
              NianMingGroup(
                name: newName,
                nianMings: List.from(newNianMings),
                isTimeBased: isTimeBased,
                birthClockTimeIso: birthClockTimeIso,
                birthTrueSolarTimeIso: birthTrueSolarTimeIso,
                birthProvince: birthProvince,
                birthCity: birthCity,
                birthLongitude: birthLongitude,
                birthLatitude: birthLatitude,
              ),
            );
          }
          return true;
        },
      ),
    );
  }

  List<String> _getFilteredZhi(String gan) {
    final gp = ganOddEven[gan];
    return gp == null ? zhi : zhi.where((z) => zhiOddEven[z] == gp).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(PageTitles.nianmingGroupManager),
        actions: [
          if (_groups.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _selectedGroups.any((s) => s) ? _deleteSelected : null,
              tooltip: ButtonLabels.deleteGroup,
            ),
        ],
      ),
      body: Column(
        children: [
          // 操作按钮行（圆角矩形）
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _showCreateDialog,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text(ButtonLabels.createGroup),
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.large.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 全选/反选按钮（圆角矩形）
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _selectAll,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.medium.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                    ),
                    child: const Text(ButtonLabels.selectAll),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _invertSelect,
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(Radii.medium.r),
                      ),
                      padding: EdgeInsets.symmetric(vertical: 10.h),
                    ),
                    child: const Text(ButtonLabels.invertSelect),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          // 年命组列表标题
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: const Row(
              children: [
                Text('已有年命组:', style: TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          SizedBox(height: 5.h),
          // 年命组列表
          Expanded(
            child: _groups.isEmpty
                ? Center(child: Text(PlaceholderText.noGroup))
                : ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    itemCount: _groups.length,
                    cacheExtent: 100,
                    itemBuilder: (context, index) {
                      return Container(
                        margin: EdgeInsets.only(bottom: 8.h),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(Radii.large.r),
                          border: Border.all(
                            color: Theme.of(context).dividerColor.withOpacity(0.35),
                            width: 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              if (widget.onGroupSelected != null) {
                                widget.onGroupSelected!(_groups[index]);
                              }
                            },
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24.w,
                                    height: 24.h,
                                    child: Checkbox(
                                      value: _selectedGroups[index],
                                      onChanged: (value) {
                                        setState(() => _selectedGroups[index] = value ?? false);
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _groups[index].name,
                                          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w500),
                                        ),
                                        Text(
                                          '${_groups[index].nianMings.length}个年命',
                                          style: TextStyle(
                                            fontSize: 12.sp,
                                            color: SuiyiPalette.of(context).quiet,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.edit_outlined, size: 20.r),
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.all(8.w),
                                    constraints: BoxConstraints(),
                                    onPressed: () => _showEditDialog(index),
                                    tooltip: DialogText.editGroup,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// 年命组编辑对话框
class _NianMingGroupDialog extends StatefulWidget {
  final String title;
  final String initialName;
  final List<Map<String, String>> nianMings;
  final Future<bool> Function(
    String name,
    List<Map<String, String>> nianMings, {
    required bool isTimeBased,
    String? birthClockTimeIso,
    String? birthTrueSolarTimeIso,
    String? birthProvince,
    String? birthCity,
    double? birthLongitude,
    double? birthLatitude,
  }) onSave;
  final List<NianMingGroup>? allGroups;
  final int? currentIndex;
  final bool initialIsTimeMode;
  final String? initialBirthClockTimeIso;
  final String? initialBirthTrueSolarTimeIso;
  final String? initialBirthProvince;
  final String? initialBirthCity;
  final double? initialBirthLongitude;
  final double? initialBirthLatitude;

  const _NianMingGroupDialog({
    required this.title,
    required this.initialName,
    required this.nianMings,
    required this.onSave,
    this.allGroups,
    this.currentIndex,
    this.initialIsTimeMode = false,
    this.initialBirthClockTimeIso,
    this.initialBirthTrueSolarTimeIso,
    this.initialBirthProvince,
    this.initialBirthCity,
    this.initialBirthLongitude,
    this.initialBirthLatitude,
  });

  @override
  State<_NianMingGroupDialog> createState() => _NianMingGroupDialogState();
}

class _NianMingGroupDialogState extends State<_NianMingGroupDialog> {
  late TextEditingController _nameController;
  String? _nameError;
  late List<Map<String, String>> _autoNianMings;
  Map<String, dynamic>? _baziInfo;
  int _birthYear = 2000;
  int _birthMonth = 1;
  int _birthDay = 1;
  int _birthHour = 0;
  int _birthMinute = 0;
  bool _isTimeMode = false;
  String _birthProvince = '直辖市';
  String _birthCity = '北京';
  double _birthLongitude = 116.40;
  double _birthLatitude = 39.90;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _autoNianMings = List.from(widget.nianMings);
    _isTimeMode = widget.initialIsTimeMode;
    if (widget.initialBirthClockTimeIso != null) {
      final dt = DateTime.tryParse(widget.initialBirthClockTimeIso!);
      if (dt != null) {
        _birthYear = dt.year;
        _birthMonth = dt.month;
        _birthDay = dt.day;
        _birthHour = dt.hour;
        _birthMinute = dt.minute;
      }
    }
    _birthProvince = widget.initialBirthProvince ?? _birthProvince;
    _birthCity = widget.initialBirthCity ?? _birthCity;
    _birthLongitude = widget.initialBirthLongitude ?? _birthLongitude;
    _birthLatitude = widget.initialBirthLatitude ?? _birthLatitude;
    if (_isTimeMode) {
      _updateBaziFromTime();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _updateBaziFromTime() {
    try {
      final birthClockTime = DateTime(_birthYear, _birthMonth, _birthDay, _birthHour, _birthMinute);
      final birthTrueSolarTime = toTrueSolarTime(birthClockTime, _birthLongitude);
      final bazi = MingGongCalc.getBaZi(birthTrueSolarTime);
      final mingGongDetail = MingGongCalc.getMingGongDetail(birthTrueSolarTime);

      setState(() {
        _baziInfo = {
          'birthClockTime': birthClockTime,
          'birthTrueSolarTime': birthTrueSolarTime,
          'nianZhu': bazi['year']!['gan']! + bazi['year']!['zhi']!,
          'yueZhu': bazi['month']!['gan']! + bazi['month']!['zhi']!,
          'riZhu': bazi['day']!['gan']! + bazi['day']!['zhi']!,
          'shiZhu': bazi['hour']!['gan']! + bazi['hour']!['zhi']!,
          'nianGan': mingGongDetail['nianGan'],
          'mingGong': mingGongDetail['mingGong'],
          'mingGongGan': mingGongDetail['mingGongGan'],
          'mingGongZhi': mingGongDetail['mingGongZhi'],
          'lunarMonth': mingGongDetail['lunarMonth'],
          'shengyueZhi': mingGongDetail['shengyueZhi'],
          'zhengyueGan': mingGongDetail['zhengyueGan'],
          'birthProvince': _birthProvince,
          'birthCity': _birthCity,
          'birthLongitude': _birthLongitude,
          'birthLatitude': _birthLatitude,
        };
        _autoNianMings = MingGongCalc.getNianMingsFromTime(birthTrueSolarTime);
      });
    } catch (e) {
      setState(() {
        _baziInfo = null;
        _autoNianMings = [];
      });
    }
  }

  void _showTimePicker() {
    SimpleWheelDateTimePicker.show(
      context,
      initialYear: _birthYear,
      initialMonth: _birthMonth,
      initialDay: _birthDay,
      initialHour: _birthHour,
      initialMinute: _birthMinute,
      title: '选择出生时间',
      onConfirm: (year, month, day, hour, minute) {
        setState(() {
          _birthYear = year;
          _birthMonth = month;
          _birthDay = day;
          _birthHour = hour;
          _birthMinute = minute;
        });
        _updateBaziFromTime();
      },
    );
  }

  List<String> _cityList() => allCities.where((c) => c.province == _birthProvince).map((c) => c.city).toList();

  void _updateBirthLocation() {
    final e = allCities.cast<CityEntry?>().firstWhere(
      (c) => c!.province == _birthProvince && c.city == _birthCity,
      orElse: () => null,
    );
    if (e != null) {
      _birthLongitude = e.lon;
      _birthLatitude = e.lat;
    }
  }

  String? _validateName(String name) {
    if (name.trim().isEmpty) return TooltipText.enterGroupName;
    if (widget.allGroups != null) {
      for (int i = 0; i < widget.allGroups!.length; i++) {
        if (widget.currentIndex != null && i == widget.currentIndex) continue;
        if (widget.allGroups![i].name == name.trim()) return TooltipText.nameAlreadyExists;
      }
    }
    return null;
  }

  List<String> _getFilteredZhi(String gan) {
    final gp = ganOddEven[gan];
    return gp == null ? zhi : zhi.where((z) => zhiOddEven[z] == gp).toList();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 0.8.sw,
        height: 0.7.sh,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 输入模式切换（仅新建时显示）
            if (widget.currentIndex == null) ...[
              _buildModeSelector(),
              SizedBox(height: 8.h),
            ],
            // 年命组名称
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: InputLabels.groupName,
                errorText: _nameError,
              ),
              textInputAction: TextInputAction.next,
              onChanged: (value) {
                if (_nameError != null) setState(() => _nameError = null);
              },
            ),
            SizedBox(height: 10.h),
            // 根据模式显示不同内容
            Expanded(
              child: _isTimeMode ? _buildTimeModeContent() : _buildManualModeContent(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(ButtonLabels.cancel),
        ),
        TextButton(
          onPressed: () async {
            String? error = _validateName(_nameController.text);
            if (error != null) {
              setState(() => _nameError = error);
              return;
            }
            final nianMingsToSave = _isTimeMode ? _autoNianMings : widget.nianMings;
            if (nianMingsToSave.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text(TooltipText.enterAtLeastOne)),
              );
              return;
            }
            bool hasInvalidNianMing = nianMingsToSave.any((n) =>
                n['gan'] == null || n['zhi'] == null || n['gan']!.trim().isEmpty || n['zhi']!.trim().isEmpty);
            if (hasInvalidNianMing) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text(TooltipText.invalidNianming)),
              );
              return;
            }
            bool shouldClose = await widget.onSave(
              _nameController.text,
              nianMingsToSave,
              isTimeBased: _isTimeMode,
              birthClockTimeIso: _isTimeMode && _baziInfo?['birthClockTime'] is DateTime
                  ? (_baziInfo!['birthClockTime'] as DateTime).toIso8601String()
                  : null,
              birthTrueSolarTimeIso: _isTimeMode && _baziInfo?['birthTrueSolarTime'] is DateTime
                  ? (_baziInfo!['birthTrueSolarTime'] as DateTime).toIso8601String()
                  : null,
              birthProvince: _isTimeMode ? _birthProvince : null,
              birthCity: _isTimeMode ? _birthCity : null,
              birthLongitude: _isTimeMode ? _birthLongitude : null,
              birthLatitude: _isTimeMode ? _birthLatitude : null,
            );
            if (shouldClose && context.mounted) Navigator.of(context).pop();
          },
          child: const Text(ButtonLabels.save),
        ),
      ],
    );
  }

  Widget _buildModeSelector() {
    return Row(
      children: [
        Expanded(
          child: _buildModeChip(
            label: NianMingGroupInputConstants.manualMode,
            isSelected: !_isTimeMode,
            onTap: () => setState(() => _isTimeMode = false),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _buildModeChip(
            label: NianMingGroupInputConstants.timeMode,
            isSelected: _isTimeMode,
            onTap: () => setState(() {
              _isTimeMode = true;
              _updateBaziFromTime();
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildModeChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;
    final palette = SuiyiPalette.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 12.w),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : palette.wash,
          borderRadius: BorderRadius.circular(8.w),
          border: Border.all(
            color: isSelected ? colors.primary : palette.rule,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isSelected ? colors.onPrimary : colors.onSurface,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildTimeModeContent() {
    final palette = SuiyiPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _birthProvince,
                decoration: const InputDecoration(labelText: '出生省份'),
                items: allCities.map((c) => c.province).toSet().map((p) =>
                  DropdownMenuItem<String>(value: p, child: Text(p))
                ).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _birthProvince = v;
                    final cities = _cityList();
                    _birthCity = cities.isNotEmpty ? cities.first : '北京';
                    _updateBirthLocation();
                  });
                  _updateBaziFromTime();
                },
              ),
            ),
            SizedBox(width: 8.w),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _cityList().contains(_birthCity) ? _birthCity : (_cityList().isNotEmpty ? _cityList().first : null),
                decoration: const InputDecoration(labelText: '出生城市'),
                items: _cityList().map((c) =>
                  DropdownMenuItem<String>(value: c, child: Text(c))
                ).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setState(() {
                    _birthCity = v;
                    _updateBirthLocation();
                  });
                  _updateBaziFromTime();
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        // 时间选择器
        UnifiedDateTimeField(
          text:
              '$_birthYear-${_birthMonth.toString().padLeft(2, '0')}-${_birthDay.toString().padLeft(2, '0')} ${_birthHour.toString().padLeft(2, '0')}:${_birthMinute.toString().padLeft(2, '0')}',
          onTap: _showTimePicker,
        ),
        SizedBox(height: 12.h),
        // 四柱八字预览
        if (_baziInfo != null) ...[
          Text(
            NianMingGroupInputConstants.baziPreview,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp),
          ),
          SizedBox(height: 8.h),
        Expanded(
          child: Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: palette.skyWash,
              borderRadius: BorderRadius.circular(8.w),
              border: Border.all(color: palette.rule),
            ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBaziRow(palette, '年柱', _baziInfo!['nianZhu'], palette.inkWater),
                    SizedBox(height: 6.h),
                    _buildBaziRow(palette, '月柱', _baziInfo!['yueZhu'], palette.ochre),
                    SizedBox(height: 6.h),
                    _buildBaziRow(palette, '日柱', _baziInfo!['riZhu'], palette.favorable),
                    SizedBox(height: 6.h),
                    _buildBaziRow(palette, '时柱', _baziInfo!['shiZhu'], palette.plum),
                    Divider(height: 16.h),
                    Text(
                      '钟表时间: ${(_baziInfo!['birthClockTime'] as DateTime).year}-${(_baziInfo!['birthClockTime'] as DateTime).month.toString().padLeft(2, '0')}-${(_baziInfo!['birthClockTime'] as DateTime).day.toString().padLeft(2, '0')} ${(_baziInfo!['birthClockTime'] as DateTime).hour.toString().padLeft(2, '0')}:${(_baziInfo!['birthClockTime'] as DateTime).minute.toString().padLeft(2, '0')}',
                      style: TextStyle(fontSize: 11.sp, color: palette.quiet),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '真太阳时: ${(_baziInfo!['birthTrueSolarTime'] as DateTime).year}-${(_baziInfo!['birthTrueSolarTime'] as DateTime).month.toString().padLeft(2, '0')}-${(_baziInfo!['birthTrueSolarTime'] as DateTime).day.toString().padLeft(2, '0')} ${(_baziInfo!['birthTrueSolarTime'] as DateTime).hour.toString().padLeft(2, '0')}:${(_baziInfo!['birthTrueSolarTime'] as DateTime).minute.toString().padLeft(2, '0')}',
                      style: TextStyle(fontSize: 11.sp, color: palette.jade, fontWeight: FontWeight.w600),
                    ),
                    Divider(height: 16.h),
                    Text(
                      '--- 命宫推算（五虎遁）---',
                      style: TextStyle(fontWeight: FontWeight.bold, color: palette.jade, fontSize: 12.sp),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '年干: ${_baziInfo!['nianGan']} → 正月天干: ${_baziInfo!['zhengyueGan']} (五虎遁)',
                      style: TextStyle(fontSize: 11.sp, color: palette.quiet),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '农历月: ${_baziInfo!['lunarMonth']}月 → 生月落宫: ${_baziInfo!['shengyueZhi']}',
                      style: TextStyle(fontSize: 11.sp, color: palette.quiet),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '命宫天干: ${_baziInfo!['mingGongGan']}  命宫地支: ${_baziInfo!['mingGongZhi']}',
                      style: TextStyle(fontSize: 11.sp, color: palette.quiet),
                    ),
                    SizedBox(height: 4.h),
                    Container(
                      padding: EdgeInsets.symmetric(vertical: 6.h, horizontal: 12.w),
                      decoration: BoxDecoration(
                        color: palette.jadeWash,
                        borderRadius: BorderRadius.circular(4.w),
                      ),
                      child: Text(
                        '完整命宫: ${_baziInfo!['mingGong']}',
                        style: TextStyle(fontWeight: FontWeight.bold, color: palette.jade, fontSize: 16.sp),
                      ),
                    ),
                    Divider(height: 16.h),
                    Text(
                      '--- 将自动生成以下年命 ---',
                      style: TextStyle(fontWeight: FontWeight.bold, color: palette.adverse, fontSize: 12.sp),
                    ),
                    SizedBox(height: 8.h),
                    _buildAutoNianMingList(palette),
                  ],
                ),
              ),
            ),
          ),
        ] else ...[
          Expanded(
            child: Center(
              child: Text(
                '请选择出生时间',
                style: TextStyle(color: palette.quiet, fontSize: 14.sp),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBaziRow(
    SuiyiPalette palette,
    String label,
    String value,
    Color color,
  ) {
    return Row(
      children: [
        SizedBox(
          width: 60.w,
          child: Text(label, style: TextStyle(color: palette.quiet, fontSize: 12.sp)),
        ),
        Container(
          padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 12.w),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4.w),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14.sp)),
        ),
      ],
    );
  }

  Widget _buildAutoNianMingList(SuiyiPalette palette) {
    return Column(
      children: _autoNianMings.map((n) {
        String source = n['source'] ?? '';
        String nianMing = '${n['gan']}${n['zhi']}';
        return Padding(
          padding: EdgeInsets.symmetric(vertical: 2.h),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(vertical: 4.h, horizontal: 8.w),
                decoration: BoxDecoration(color: palette.cinnabarWash, borderRadius: BorderRadius.circular(4.w)),
                child: Text(source, style: TextStyle(fontSize: 11.sp, color: palette.adverse)),
              ),
              SizedBox(width: 8.w),
              Text(nianMing, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.sp, color: palette.ink)),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildManualModeContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          InputLabels.nianmingList,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp),
        ),
        SizedBox(height: 5.h),
        Expanded(child: _buildNianMingEditor()),
      ],
    );
  }

  Widget _buildNianMingEditor() {
    for (var nianming in widget.nianMings) {
      if (!nianming.containsKey('filteredZhi')) {
        String currentGan = nianming['gan'] ?? '甲';
        nianming['filteredZhi'] = _getFilteredZhi(currentGan).join(',');
      }
      if (nianming['gan'] == null || nianming['zhi'] == null) {
        nianming['gan'] = gan.first;
        nianming['zhi'] = _getFilteredZhi(gan.first).first;
      }
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: widget.nianMings.length,
            cacheExtent: 100,
            itemBuilder: (context, index) {
              List<String> filteredZhi = widget.nianMings[index]['filteredZhi']?.split(',') ??
                  _getFilteredZhi(widget.nianMings[index]['gan']!);
              String currentZhi = widget.nianMings[index]['zhi']!;
              if (!filteredZhi.contains(currentZhi)) {
                currentZhi = filteredZhi.first;
                widget.nianMings[index]['zhi'] = currentZhi;
              }

              return Card(
                margin: EdgeInsets.only(bottom: 8.h),
                child: Padding(
                  padding: EdgeInsets.all(8.w),
                  child: Row(
                    children: [
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: widget.nianMings[index]['gan'],
                            isExpanded: true,
                            items: gan.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                List<String> newFilteredZhi = _getFilteredZhi(value);
                                String newZhiValue = widget.nianMings[index]['zhi']!;
                                if (!newFilteredZhi.contains(newZhiValue)) newZhiValue = newFilteredZhi.first;
                                setState(() {
                                  widget.nianMings[index]['gan'] = value;
                                  widget.nianMings[index]['filteredZhi'] = newFilteredZhi.join(',');
                                  widget.nianMings[index]['zhi'] = newZhiValue;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: currentZhi,
                            isExpanded: true,
                            items: filteredZhi.map((z) => DropdownMenuItem(value: z, child: Text(z))).toList(),
                            onChanged: (value) {
                              if (value != null) setState(() => widget.nianMings[index]['zhi'] = value);
                            },
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      IconButton(
                        icon: Icon(
                          Icons.delete,
                          color: SuiyiPalette.of(context).adverse,
                        ),
                        onPressed: widget.nianMings.length > 1 ? () => setState(() => widget.nianMings.removeAt(index)) : null,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        ElevatedButton.icon(
          onPressed: () {
            final defaultGan = gan.first;
            final defaultFilteredZhi = _getFilteredZhi(defaultGan);
            setState(() {
              widget.nianMings.add({
                'gan': defaultGan,
                'zhi': defaultFilteredZhi.first,
                'filteredZhi': defaultFilteredZhi.join(','),
              });
            });
          },
          icon: const Icon(Icons.add),
          label: const Text(ButtonLabels.addNianming),
        ),
      ],
    );
  }
}
