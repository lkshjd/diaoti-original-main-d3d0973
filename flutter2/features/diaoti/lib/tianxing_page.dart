import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'services/tianxing_service.dart';
import 'constants/diaoti_constants.dart';
import 'widgets/nianming_group_selector.dart';

class TianXingPage extends StatefulWidget {
  const TianXingPage({super.key});

  @override
  State<TianXingPage> createState() => _TianXingPageState();
}

class _TianXingPageState extends State<TianXingPage> {
  List<String> _selectedGroupNianMings = [];
  String? _selectedGroupName;
  Map<String, dynamic>? _tianXingData;
  String? _selectedNianMing;
  Map<String, dynamic>? _currentTianXingInfo;
  Map<String, List<Map<String, dynamic>>>? _overlapTianXingInfo;

  @override
  void initState() {
    super.initState();
    _loadTianXingData();
  }

  void _loadTianXingData() async {
    try {
      final data = await TianXingService.loadTianXingData();
      if (!mounted) return;
      setState(() {
        _tianXingData = data;
        final nianMing = _selectedNianMing;
        _currentTianXingInfo = nianMing == null
            ? null
            : data['${nianMing}化曜'] as Map<String, dynamic>?;
      });
    } catch (e) {
      debugPrint('加载天星数据失败: $e');
    }
  }

  void _updateCurrentTianXingInfo() {
    if (_selectedNianMing != null && _tianXingData != null) {
      String key = '${_selectedNianMing}化曜';
      setState(() {
        if (_tianXingData!.containsKey(key)) {
          _currentTianXingInfo = _tianXingData![key];
        } else {
          _currentTianXingInfo = null;
        }
      });
    }
  }

  void _analyzeOverlaps() {
    if (_selectedGroupNianMings.length < 2) {
      _showSnackBar(PlaceholderText.noNianmingHint);
      setState(() {
        _overlapTianXingInfo = null;
      });
      return;
    }

    Map<String, List<Map<String, dynamic>>> allTianXing = {};
    for (String nianming in _selectedGroupNianMings) {
      String key = '${nianming}化曜';
      if (_tianXingData!.containsKey(key)) {
        Map<String, dynamic> data = _tianXingData![key]!;
        allTianXing[nianming] = _extractTianXingList(data);
      }
    }

    Map<String, List<Map<String, dynamic>>> overlapMap = {};
    for (int i = 0; i < _selectedGroupNianMings.length; i++) {
      for (int j = i + 1; j < _selectedGroupNianMings.length; j++) {
        String nianming1 = _selectedGroupNianMings[i];
        String nianming2 = _selectedGroupNianMings[j];
        List<Map<String, dynamic>> tianXing1 = allTianXing[nianming1] ?? [];
        List<Map<String, dynamic>> tianXing2 = allTianXing[nianming2] ?? [];

        List<Map<String, dynamic>> overlaps = [];
        for (var item1 in tianXing1) {
          for (var item2 in tianXing2) {
            if (item1['celestial_body'] == item2['celestial_body']) {
              List<dynamic> yaoStars1 = item1['yao_stars'].cast<dynamic>();
              List<dynamic> yaoStars2 = item2['yao_stars'].cast<dynamic>();
              List<String> commonStars = yaoStars1
                  .where((star) => yaoStars2.contains(star))
                  .map((e) => e.toString())
                  .toList();

              if (commonStars.isNotEmpty) {
                overlaps.add({
                  'celestial_body': item1['celestial_body'],
                  'common_stars': commonStars,
                  'nianming1': nianming1,
                  'nianming2': nianming2,
                  'status1': item1['status'],
                  'status2': item2['status'],
                });
              }
            }
          }
        }

        if (overlaps.isNotEmpty) {
          String pairKey = '$nianming1-$nianming2';
          overlapMap[pairKey] = overlaps;
        }
      }
    }

    if (overlapMap.isEmpty) {
      _showSnackBar(PlaceholderText.noOverlap);
    } else {
      int totalOverlaps = overlapMap.values.fold(
        0,
        (sum, list) => sum + list.length,
      );
      _showSnackBar('发现 ${overlapMap.length} 组年命之间有 $totalOverlaps 个重叠项');
      _showOverlapDialog(overlapMap);
    }
  }

  List<Map<String, dynamic>> _extractTianXingList(Map<String, dynamic> data) {
    List<dynamic>? mainStars = data['main_stars'];
    if (mainStars == null) return [];
    return mainStars.whereType<Map<String, dynamic>>().toList();
  }

  void _showOverlapDialog(Map<String, List<Map<String, dynamic>>> overlapMap) {
    showDialog(
      context: context,
      builder: (context) => OverlapAnalysisDialog(overlapMap: overlapMap),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(PageTitles.tianxing),
        centerTitle: true,
        actions: [
          if (_selectedGroupNianMings.length > 1)
            IconButton(
              icon: const Text(TooltipText.overlap),
              onPressed: _analyzeOverlaps,
            ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => NianMingGroupSheet.show(context),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(Spacing.mobile.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildNianMingGroupSection(),
            if (_selectedNianMing != null) ...[
              SizedBox(height: Spacing.large.h),
              _buildNianMingSection(),
              SizedBox(height: Spacing.large.h),
            ],
            Expanded(child: _buildTianXingInfo()),
          ],
        ),
      ),
    );
  }

  Widget _buildNianMingGroupSection() {
    return NianMingGroupSelector(
      initialGroupName: _selectedGroupName,
      showNianMingSelector: true,
      showManageButton: true,
      onGroupSelected: (group, nianMings) {
        setState(() {
          _selectedGroupNianMings = nianMings;
          _selectedGroupName = group.name;
          if (nianMings.isNotEmpty) {
            _selectedNianMing = nianMings.first;
            _updateCurrentTianXingInfo();
          } else {
            _selectedNianMing = null;
            _currentTianXingInfo = null;
          }
        });
      },
      onNianMingSelected: (nianMing) {
        setState(() {
          _selectedNianMing = nianMing;
          _updateCurrentTianXingInfo();
        });
      },
    );
  }

  Widget _buildNianMingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          TooltipText.selectNianming,
          style: TextStyle(
            fontSize: FontSizes.large,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: 10.h),
        SizedBox(
          height: 40.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _selectedGroupNianMings.length,
            separatorBuilder: (_, __) => SizedBox(width: 8.w),
            itemBuilder: (context, index) {
              final nianming = _selectedGroupNianMings[index];
              return ChoiceChip(
                label: Text(nianming),
                selected: _selectedNianMing == nianming,
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      _selectedNianMing = nianming;
                      _updateCurrentTianXingInfo();
                    });
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTianXingInfo() {
    if (_currentTianXingInfo == null) return const SizedBox();
    final palette = SuiyiPalette.of(context);

    List<dynamic>? mainStars = _currentTianXingInfo!['main_stars'];
    List<dynamic>? specialNotes = _currentTianXingInfo!['special_notes'];

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: palette.skyWash,
              border: Border.all(color: palette.inkWater),
              borderRadius: BorderRadius.circular(Radii.medium.r),
            ),
            child: Text(
              _currentTianXingInfo!['title'] ?? '',
              style: TextStyle(
                fontSize: FontSizes.title,
                fontWeight: FontWeight.bold,
                color: palette.inkWater,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(height: 15.h),
          if (mainStars != null && mainStars.isNotEmpty) ...[
            Text(
              TooltipText.mainStars,
              style: TextStyle(
                fontSize: FontSizes.large,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10.h),
            ...mainStars.map((starInfo) => _buildStarCard(palette, starInfo)),
          ],
          if (specialNotes != null && specialNotes.isNotEmpty) ...[
            SizedBox(height: 15.h),
            Text(
              TooltipText.specialNotes,
              style: TextStyle(
                fontSize: FontSizes.large,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10.h),
            ...specialNotes.map((note) => _buildNoteCard(palette, note)),
          ],
        ],
      ),
    );
  }

  Widget _buildStarCard(SuiyiPalette palette, Map<String, dynamic> starInfo) {
    String celestialBody = starInfo['celestial_body'] ?? '';
    List<dynamic> yaoStars = starInfo['yao_stars'] ?? [];
    String status = starInfo['status'] ?? '';
    String? note = starInfo['note'];

    return Card(
      margin: EdgeInsets.only(bottom: 10.h),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: palette.wash,
                    border: Border.all(color: palette.rule),
                    borderRadius: BorderRadius.circular(Radii.small),
                  ),
                  child: Text(
                    celestialBody,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                SizedBox(width: 10.w),
                if (status.isNotEmpty)
                  Text(status, style: TextStyle(color: palette.quiet)),
              ],
            ),
            if (yaoStars.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Text('曜星：', style: TextStyle(fontWeight: FontWeight.w500)),
              SizedBox(height: 4.h),
              Wrap(
                spacing: 6.w,
                children: yaoStars.map((yaoStar) {
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 6.w,
                      vertical: 2.h,
                    ),
                    decoration: BoxDecoration(
                      color: palette.jadeWash,
                      borderRadius: BorderRadius.circular(Radii.small),
                      border: Border.all(color: palette.favorable),
                    ),
                    child: Text(
                      yaoStar.toString(),
                      style: TextStyle(color: palette.favorable),
                    ),
                  );
                }).toList(),
              ),
            ],
            if (note != null && note.isNotEmpty) ...[
              SizedBox(height: 4.h),
              Text(
                note,
                style: TextStyle(
                  fontSize: FontSizes.small,
                  color: palette.ochre,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard(SuiyiPalette palette, Map<String, dynamic> note) {
    String key = note['key'] ?? '';
    String description = note['description'] ?? '';

    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      child: Padding(
        padding: EdgeInsets.all(10.w),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: palette.cinnabarWash,
                borderRadius: BorderRadius.circular(Radii.small),
                border: Border.all(color: palette.adverse),
              ),
              child: Text(
                key,
                style: TextStyle(
                  color: palette.adverse,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(child: Text(description)),
          ],
        ),
      ),
    );
  }
}

class OverlapAnalysisDialog extends StatelessWidget {
  final Map<String, List<Map<String, dynamic>>> overlapMap;

  const OverlapAnalysisDialog({super.key, required this.overlapMap});

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    return AlertDialog(
      title: const Text(DialogText.overlaping),
      content: SizedBox(
        width: 0.8.sw,
        height: 0.6.sh,
        child: SingleChildScrollView(
          child: overlapMap.isEmpty
              ? const Text(DialogText.noOverlaps)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: overlapMap.entries.map((entry) {
                    String nianming1 = entry.key.split('-')[0];
                    String nianming2 = entry.key.split('-')[1];
                    return Padding(
                      padding: EdgeInsets.only(bottom: 15.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${DialogText.nianmingCombo}: $nianming1 与 $nianming2',
                            style: TextStyle(
                              fontSize: FontSizes.large,
                              fontWeight: FontWeight.bold,
                              color: palette.adverse,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          ...entry.value.map(
                            (overlap) => Card(
                              color: palette.wash,
                              child: Padding(
                                padding: EdgeInsets.all(10.w),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '星体: ${overlap['celestial_body']}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 5.h),
                                    Text(
                                      '${DialogText.overlapStars}: ${overlap['common_stars'].join(', ')}',
                                      style: TextStyle(color: palette.adverse),
                                    ),
                                    SizedBox(height: 5.h),
                                    Text(
                                      '$nianming1: ${overlap['status1']}',
                                      style: TextStyle(
                                        fontSize: FontSizes.small,
                                        color: palette.quiet,
                                      ),
                                    ),
                                    Text(
                                      '$nianming2: ${overlap['status2']}',
                                      style: TextStyle(
                                        fontSize: FontSizes.small,
                                        color: palette.quiet,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(ButtonLabels.close),
        ),
      ],
    );
  }
}
