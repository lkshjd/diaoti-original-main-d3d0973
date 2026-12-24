import 'package:suiyi_ui/suiyi_ui.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:diaoti_flutter/models/constants.dart';
import 'package:diaoti_flutter/utils/diaoti_utils.dart';
import 'package:diaoti_flutter/services/yongshen_data_service.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:diaoti_flutter/widgets/nianming_group_selector.dart';

/// 逆推页面查询模式
enum _QueryMode {
  byGanzhi,       // 根据干支
  byCategory,     // 根据星神分类
  reverseLookup,  // 干支反查年命
}

class ReverseCalculationPage extends StatefulWidget {
  const ReverseCalculationPage({super.key});

  @override
  State<ReverseCalculationPage> createState() => _ReverseCalculationPageState();
}

class _ReverseCalculationPageState extends State<ReverseCalculationPage> {
  int _selectedPosition = 1;
  String _selectedGan = gan.first;
  String _selectedZhi = zhi.first;
  List<String> _filteredZhi = zhi
      .where((z) => zhiOddEven[z] == ganOddEven[gan.first])
      .toList();
  String _selectedGanzhi = '';
  List<String> _availableGanzhi = [];
  Map<String, List<String>> _ganzhiToXingShen = {};
  Map<String, dynamic> _yongShenData = {};
  String _result = '请选择九宫格位置、年命和星神后点击计算';

  // ---- 模式切换（三模式） ----
  _QueryMode _queryMode = _QueryMode.byGanzhi;

  // ---- 星神分类相关 ----
  Map<String, dynamic> _xingShenCategoryData = {};
  List<String> _categoryNames = [];
  String _selectedCategory = '';
  List<Map<String, String>> _categoryStars = [];
  List<Map<String, dynamic>> _categoryMatchResults = [];

  // ---- 干支反查年命相关 ----
  String _reverseLookupGan = gan.first;
  String _reverseLookupZhi = zhi.first;
  List<String> _reverseLookupFilteredZhi = zhi
      .where((z) => zhiOddEven[z] == ganOddEven[gan.first])
      .toList();
  List<Map<String, dynamic>> _reverseLookupResults = [];

  @override
  void initState() {
    super.initState();
    _loadYongShenData();
    _loadXingShenCategoryData();
  }

  void _loadYongShenData() async {
    final data = await YongShenDataService.loadYongShenData();
    setState(() {
      _yongShenData = data;
      _updateXingShenList('$_selectedGan$_selectedZhi');
    });
  }

  void _loadXingShenCategoryData() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/星神分类.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      setState(() {
        _xingShenCategoryData = data;
        _categoryNames = data.keys.where((k) => k != '备注').toList();
        if (_categoryNames.isNotEmpty) {
          _selectedCategory = _categoryNames.first;
          _updateCategoryStars();
        }
      });
    } catch (e) {
      print('加载星神分类数据失败: $e');
    }
  }

  void _updateCategoryStars() {
    if (_selectedCategory.isEmpty ||
        !_xingShenCategoryData.containsKey(_selectedCategory)) {
      _categoryStars = [];
      _categoryMatchResults = [];
      return;
    }
    final catData = _xingShenCategoryData[_selectedCategory];
    final starList = catData['星神'] as List<dynamic>? ?? [];
    _categoryStars = starList
        .map(
          (s) => {
            '名称': s['名称']?.toString() ?? '',
            '释义': s['释义']?.toString() ?? '',
          },
        )
        .toList();
    _matchCategoryStarsToGanzhi();
  }

  void _matchCategoryStarsToGanzhi() {
    _categoryMatchResults = [];
    for (final star in _categoryStars) {
      final starName = star['名称'] ?? '';
      final aliases = starName.split('/').map((s) => s.trim()).toList();
      final matchedGanzhi = <String>[];
      _ganzhiToXingShen.forEach((ganzhi, xingShenList) {
        for (final alias in aliases) {
          if (xingShenList.any(
            (xs) => xs.contains(alias) || alias.contains(xs),
          )) {
            if (!matchedGanzhi.contains(ganzhi)) {
              matchedGanzhi.add(ganzhi);
            }
          }
        }
      });
      _categoryMatchResults.add({
        '名称': starName,
        '释义': star['释义'] ?? '',
        '干支': matchedGanzhi,
      });
    }
  }

  // 干支反查年命：遍历所有年命，找到包含所选干支的条目
  void _performReverseLookup() {
    final results = <Map<String, dynamic>>[];
    final targetGanzhi = _reverseLookupGan + _reverseLookupZhi;

    _yongShenData.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        final ganzhiCollection = value['干支集合'];
        if (ganzhiCollection != null && ganzhiCollection is Map) {
          if (ganzhiCollection.containsKey(targetGanzhi)) {
            final xingShenData = ganzhiCollection[targetGanzhi]['星神'];
            List<String> xingShenList = [];
            if (xingShenData != null && xingShenData is List) {
              xingShenList = xingShenData.cast<String>();
            }
            final nianMing = key.replaceAll('用神', '');
            results.add({
              '年命': nianMing,
              '星神': xingShenList,
            });
          }
        }
      }
    });

    setState(() {
      _reverseLookupResults = results;
      _result = results.isEmpty
          ? '未找到包含「$targetGanzhi」的年命'
          : '共找到 ${results.length} 个包含「$targetGanzhi」的年命';
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('逆推'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => NianMingGroupSheet.show(
              context,
              hintText: '选择年命组以进行逆推计算',
              onGroupSelected: (group, nianMings) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('已选择年命组: ${group.name}，包含 ${nianMings.length} 个年命'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
            tooltip: '年命组',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '逆推功能说明：',
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10.h),
            Text(
              '根据九宫格位置、年命和星神，逆推出阴遁和阳遁时中宫的干支。',
              style: TextStyle(fontSize: 16.sp),
            ),
            SizedBox(height: 20.h),
            // 模式切换（三模式）
            Row(
              children: [
                Text(
                  '模式：',
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: SegmentedButton<_QueryMode>(
                    segments: const [
                      ButtonSegment(value: _QueryMode.byGanzhi, label: Text('根据干支')),
                      ButtonSegment(value: _QueryMode.byCategory, label: Text('星神分类')),
                      ButtonSegment(value: _QueryMode.reverseLookup, label: Text('干支反查')),
                    ],
                    selected: {_queryMode},
                    onSelectionChanged: (sel) {
                      setState(() {
                        _queryMode = sel.first;
                        _result = '请选择后点击计算';
                        if (_queryMode == _QueryMode.reverseLookup) {
                          _performReverseLookup();
                        }
                      });
                    },
                    style: ButtonStyle(
                      textStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12.sp)),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 20.h),
            // ===== 模式A：根据干支 =====
            if (_queryMode == _QueryMode.byGanzhi) ...[
              Text('1. 选择九宫格位置：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              _buildNineGridSelector(),
              SizedBox(height: 20.h),
              Text('2. 选择年命：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              _buildNianMingGanSelector(),
              SizedBox(height: 10.h),
              _buildNianMingZhiSelector(),
              SizedBox(height: 20.h),
              Text('3. 选择星神：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              _buildXingShenSelector(),
              SizedBox(height: 30.h),
              Center(
                child: ElevatedButton(
                  onPressed: _selectedGanzhi.isEmpty ? null : _performReverseCalculation,
                  child: const Text('执行逆推计算'),
                ),
              ),
            ],
            // ===== 模式B：根据星神分类 =====
            if (_queryMode == _QueryMode.byCategory) ...[
              Text('1. 选择年命：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              _buildNianMingGanSelector(),
              SizedBox(height: 10.h),
              _buildNianMingZhiSelector(),
              SizedBox(height: 20.h),
              Text('2. 选择星神分类：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              _buildCategorySelector(),
              SizedBox(height: 16.h),
              _buildCategoryMatchResults(),
            ],
            // ===== 模式C：干支反查年命 =====
            if (_queryMode == _QueryMode.reverseLookup) ...[
              Text('选择干支，查找所有包含此干支（作为星神）的年命：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              _buildReverseLookupGanSelector(),
              SizedBox(height: 10.h),
              _buildReverseLookupZhiSelector(),
              SizedBox(height: 16.h),
              _buildReverseLookupResults(),
            ],

            // 结果显示区域（模式A专用）
            if (_queryMode == _QueryMode.byGanzhi) ...[
              SizedBox(height: 20.h),
              Text('逆推结果：',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 10.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  border: Border.all(color: palette.rule),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(_result, textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16.sp)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNineGridSelector() {
    return Center(
      child: ConstrainedBox(
        key: const ValueKey('reverse-nine-grid'),
        constraints: BoxConstraints(maxWidth: 280.w),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 4.w,
            mainAxisSpacing: 4.h,
          ),
          itemCount: 9,
          itemBuilder: (context, index) {
            int position = index + 1;
            final colors = Theme.of(context).colorScheme;
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _selectedPosition == position
                    ? colors.primary
                    : null,
                foregroundColor: _selectedPosition == position
                    ? colors.onPrimary
                    : null,
              ),
              onPressed: () {
                setState(() { _selectedPosition = position; });
              },
              child: Text(position.toString()),
            );
          },
        ),
      ),
    );
  }

  Widget _buildNianMingGanSelector() {
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(
        labelText: '年命十干',
        border: OutlineInputBorder(),
      ),
      items: gan.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedGan = value;
            _filteredZhi = zhi.where((z) => zhiOddEven[z] == ganOddEven[value]).toList();
            _selectedZhi = _filteredZhi.first;
            _updateXingShenList('$_selectedGan$_selectedZhi');
          });
        }
      },
      isExpanded: true,
      value: _selectedGan,
    );
  }

  Widget _buildNianMingZhiSelector() {
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(
        labelText: '年命十二支',
        border: OutlineInputBorder(),
      ),
      items: _filteredZhi.map((z) => DropdownMenuItem(value: z, child: Text(z))).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _selectedZhi = value;
            _updateXingShenList('$_selectedGan$_selectedZhi');
          });
        }
      },
      isExpanded: true,
      value: _selectedZhi,
    );
  }

  void _updateXingShenList(String nianMing) {
    try {
      setState(() {
        final yongShenKey = '$nianMing用神';
        if (!_yongShenData.containsKey(yongShenKey)) {
          _availableGanzhi = ['甲子', '乙丑', '丙寅', '丁卯', '戊辰'];
          _ganzhiToXingShen = {
            '甲子': ['岁德', '金匮', '将星'],
            '乙丑': ['文曲', '科甲', '太阳'],
            '丙寅': ['天禄', '天贵', '福星'],
            '丁卯': ['红鸾', '天嗣', '文魁'],
            '戊辰': ['催官', '金與禄', '天德合'],
          };
          _selectedGanzhi = _availableGanzhi.isNotEmpty ? _availableGanzhi.first : '';
          return;
        }
        final yongShenData = _yongShenData[yongShenKey];
        final ganzhiCollection = yongShenData['干支集合'];
        if (ganzhiCollection == null) {
          _availableGanzhi = ['甲子', '乙丑', '丙寅', '丁卯', '戊辰'];
          _ganzhiToXingShen = {
            '甲子': ['岁德', '金匮', '将星'],
            '乙丑': ['文曲', '科甲', '太阳'],
            '丙寅': ['天禄', '天贵', '福星'],
            '丁卯': ['红鸾', '天嗣', '文魁'],
            '戊辰': ['催官', '金與禄', '天德合'],
          };
          _selectedGanzhi = _availableGanzhi.isNotEmpty ? _availableGanzhi.first : '';
          return;
        }
        _availableGanzhi = ganzhiCollection.keys.toList().cast<String>();
        _ganzhiToXingShen = {};
        _availableGanzhi.forEach((ganzhi) {
          if (ganzhiCollection.containsKey(ganzhi)) {
            final xingShenData = ganzhiCollection[ganzhi]['星神'];
            if (xingShenData != null && xingShenData is List) {
              _ganzhiToXingShen[ganzhi] = xingShenData.cast<String>();
            }
          }
        });
        if (!_availableGanzhi.contains(_selectedGanzhi)) {
          _selectedGanzhi = _availableGanzhi.isNotEmpty ? _availableGanzhi.first : '';
        }
        if (_queryMode == _QueryMode.byCategory) _updateCategoryStars();
      });
    } catch (e) {
      setState(() {
        _availableGanzhi = ['甲子', '乙丑', '丙寅', '丁卯', '戊辰'];
        _ganzhiToXingShen = {
          '甲子': ['岁德', '金匮', '将星'],
          '乙丑': ['文曲', '科甲', '太阳'],
          '丙寅': ['天禄', '天贵', '福星'],
          '丁卯': ['红鸾', '天嗣', '文魁'],
          '戊辰': ['催官', '金與禄', '天德合'],
        };
        _selectedGanzhi = _availableGanzhi.isNotEmpty ? _availableGanzhi.first : '';
      });
    }
  }

  Widget _buildXingShenSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: '干支', border: OutlineInputBorder()),
          items: _availableGanzhi.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: (value) {
            if (value != null) setState(() { _selectedGanzhi = value; });
          },
          isExpanded: true,
          value: _selectedGanzhi.isEmpty ? null : _selectedGanzhi,
          hint: const Text('请选择干支'),
        ),
        SizedBox(height: 10.h),
        if (_selectedGanzhi.isNotEmpty && _ganzhiToXingShen.containsKey(_selectedGanzhi)) ...[
          Text('该干支对应的星神：',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
          SizedBox(height: 5.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 4.h,
            children: _ganzhiToXingShen[_selectedGanzhi]!
                .map((xingShen) => Chip(
                      label: Text(xingShen),
                      backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildCategorySelector() {
    if (_categoryNames.isEmpty) return const Text('正在加载星神分类数据...');
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(labelText: '星神分类', border: OutlineInputBorder()),
      items: _categoryNames.map((name) {
        final catData = _xingShenCategoryData[name];
        final desc = catData is Map ? (catData['说明'] ?? '') : '';
        return DropdownMenuItem(value: name, child: Text('$name ($desc)'));
      }).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() { _selectedCategory = value; _updateCategoryStars(); });
        }
      },
      isExpanded: true,
      value: _selectedCategory.isEmpty ? null : _selectedCategory,
      hint: const Text('请选择分类'),
    );
  }

  Widget _buildCategoryMatchResults() {
    if (_categoryMatchResults.isEmpty) return const SizedBox.shrink();
    final palette = SuiyiPalette.of(context);
    final nianMing = '$_selectedGan$_selectedZhi';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('「$_selectedCategory」在 $nianMing 命中的对应干支：',
          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 10.h),
        ..._categoryMatchResults.map((item) {
          final starName = item['名称'] as String;
          final desc = item['释义'] as String;
          final matchedGanzhi = item['干支'] as List<String>;
          final hasMatch = matchedGanzhi.isNotEmpty;
          return Container(
            margin: EdgeInsets.only(bottom: 8.h),
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: hasMatch ? palette.favorable.withOpacity(0.08) : palette.quiet.withOpacity(0.06),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: hasMatch ? palette.favorable.withOpacity(0.35) : palette.quiet.withOpacity(0.22)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(hasMatch ? Icons.check_circle : Icons.remove_circle_outline,
                      color: hasMatch ? palette.favorable : palette.quiet, size: 18.sp),
                    SizedBox(width: 6.w),
                    Expanded(child: Text(starName, style: TextStyle(fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                      color: hasMatch ? palette.favorable : palette.quiet))),
                  ],
                ),
                Padding(padding: EdgeInsets.only(left: 24.w, top: 2.h),
                  child: Text(desc, style: TextStyle(fontSize: 12.sp, color: palette.quiet))),
                if (hasMatch) ...[
                  SizedBox(height: 6.h),
                  Padding(padding: EdgeInsets.only(left: 24.w),
                    child: Wrap(spacing: 6.w, runSpacing: 4.h,
                      children: matchedGanzhi.map((gz) => ActionChip(
                        label: Text(gz, style: TextStyle(fontSize: 13.sp)),
                        backgroundColor: palette.favorable.withOpacity(0.15),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          setState(() { _selectedGanzhi = gz; });
                          _performReverseCalculation();
                        },
                      )).toList(),
                    ),
                  ),
                ] else
                  Padding(padding: EdgeInsets.only(left: 24.w, top: 4.h),
                    child: Text('此年命无此星神', style: TextStyle(fontSize: 12.sp,
                      color: palette.quiet, fontStyle: FontStyle.italic))),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildReverseLookupGanSelector() {
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(labelText: '干支反查-天干', border: OutlineInputBorder()),
      items: gan.map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() {
            _reverseLookupGan = value;
            _reverseLookupFilteredZhi = zhi
                .where((z) => zhiOddEven[z] == ganOddEven[value])
                .toList();
            _reverseLookupZhi = _reverseLookupFilteredZhi.first;
          });
          _performReverseLookup();
        }
      },
      isExpanded: true,
      value: _reverseLookupGan,
    );
  }

  Widget _buildReverseLookupZhiSelector() {
    return DropdownButtonFormField<String>(
      decoration: const InputDecoration(labelText: '干支反查-地支', border: OutlineInputBorder()),
      items: _reverseLookupFilteredZhi
          .map((z) => DropdownMenuItem(value: z, child: Text(z)))
          .toList(),
      onChanged: (value) {
        if (value != null) {
          setState(() { _reverseLookupZhi = value; });
          _performReverseLookup();
        }
      },
      isExpanded: true,
      value: _reverseLookupZhi,
    );
  }

  Widget _buildReverseLookupResults() {
    if (_yongShenData.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final palette = SuiyiPalette.of(context);
    if (_reverseLookupResults.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 20.h),
        child: Center(
          child: Text('未找到包含「$_reverseLookupGan$_reverseLookupZhi」的年命',
            style: TextStyle(fontSize: 16.sp, color: palette.quiet)),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('反查结果（共${_reverseLookupResults.length}个年命）：',
          style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
        SizedBox(height: 10.h),
        ..._reverseLookupResults.map((item) {
          final nianMing = item['年命'] as String;
          final xingShenList = item['星神'] as List<String>;
          return Container(
            margin: EdgeInsets.only(bottom: 8.h),
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: palette.inkWater.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(color: palette.inkWater.withOpacity(0.32)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.person_outline, size: 20, color: palette.inkWater),
                    SizedBox(width: 8.w),
                    Text('年命：$nianMing',
                      style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold,
                        color: palette.inkWater)),
                  ],
                ),
                SizedBox(height: 8.h),
                Text('「$_reverseLookupGan$_reverseLookupZhi」为此年命的：',
                  style: TextStyle(fontSize: 13.sp, color: palette.quiet)),
                SizedBox(height: 4.h),
                Wrap(
                  spacing: 6.w, runSpacing: 4.h,
                  children: xingShenList.map((xingShen) => Chip(
                    label: Text(xingShen, style: TextStyle(fontSize: 12.sp)),
                    backgroundColor: palette.inkWater.withOpacity(0.12),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                  )).toList(),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  void _performReverseCalculation() {
    try {
      String result = _reverseCalculate();
      setState(() { _result = result; });
    } catch (e) {
      setState(() { _result = '计算出错: ${e.toString()}'; });
    }
  }

  String _reverseCalculate() {
    String nianMingGan = _selectedGan;
    String nianMingZhi = _selectedZhi;
    List<int> yangDunOrder = DiaotiUtils.getOrderList(true);
    List<int> yinDunOrder = DiaotiUtils.getOrderList(false);
    String foundGanzhi = _selectedGanzhi;
    String yangDunCenter = _calculateCenterGanzhi(foundGanzhi, yangDunOrder, _selectedPosition);
    String yinDunCenter = _calculateCenterGanzhi(foundGanzhi, yinDunOrder, _selectedPosition);
    List<String> xingShenList = _ganzhiToXingShen[_selectedGanzhi] ?? [];
    String xingShenText = xingShenList.join('、');
    return '阳遁时中宫干支：$yangDunCenter\n阴遁时中宫干支：$yinDunCenter\n\n年命：$nianMingGan$nianMingZhi\n选择的干支：$foundGanzhi\n对应的星神：$xingShenText';
  }

  String _calculateCenterGanzhi(String startGanzhi, List<int> order, int position) {
    int startIndex = sixtyJia.indexOf(startGanzhi);
    if (startIndex == -1) return '未知';
    int positionIndex = order.indexOf(position);
    if (positionIndex == -1) return '未知';
    int centerIndex = order.indexOf(5);
    if (centerIndex == -1) return '未知';
    int offset = centerIndex - positionIndex;
    int centerGanzhiIndex = (startIndex + offset) % 60;
    if (centerGanzhiIndex < 0) centerGanzhiIndex += 60;
    return sixtyJia[centerGanzhiIndex];
  }
}

