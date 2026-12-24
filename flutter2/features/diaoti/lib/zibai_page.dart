/// 紫白九星页面 - 年月日时紫白飞星吊替
library zibai_page;

import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lunar/lunar.dart';
import 'constants/diaoti_constants.dart';
import 'widgets/wheel_date_time_picker.dart';

class ZiBaiPage extends StatefulWidget {
  const ZiBaiPage({super.key});

  @override
  State<ZiBaiPage> createState() => _ZiBaiPageState();
}

class _ZiBaiPageState extends State<ZiBaiPage> {
  final DateTime _now = DateTime.now();
  late int _year, _month, _day, _hour, _minute;
  bool _computed = false;

  List<int> _yearGrid = List.filled(9, 0);
  List<int> _monthGrid = List.filled(9, 0);
  List<int> _dayGrid = List.filled(9, 0);
  List<int> _hourGrid = List.filled(9, 0);
  bool _dhIsShun = true;

  String _dateLabel = '';

  static final _years = List.generate(201, (i) => (1900 + i).toString());
  static final _months = List.generate(12, (i) => (i + 1).toString());

  /// 《阳宅大成》日紫白算法：以上元甲子日(1744-01-29)为一白，逆排九星
  static final _dayEpoch = DateTime(1744, 1, 29);
  static const _dayStarCycle = [1, 9, 8, 7, 6, 5, 4, 3, 2];

  /// 时紫白查表法：日支定行、时支定列
  static const _hourStarTable = [
    [1, 9, 8, 7, 6, 5, 4, 3, 2, 1, 9, 8], // 子卯午酉日
    [7, 6, 5, 4, 3, 2, 1, 9, 8, 7, 6, 5], // 丑辰未戌日
    [4, 3, 2, 1, 9, 8, 7, 6, 5, 4, 3, 2], // 寅巳申亥日
  ];
  static int _dayGroupIndex(String dayZhi) {
    if ('子卯午酉'.contains(dayZhi)) return 0;
    if ('丑辰未戌'.contains(dayZhi)) return 1;
    return 2; // 寅巳申亥
  }
  static final _hours = List.generate(24, (i) => i.toString());
  static final _minutes = List.generate(12, (i) => (i * 5).toString().padLeft(2, '0'));

  @override
  void initState() {
    super.initState();
    _year = _now.year;
    _month = _now.month;
    _day = _now.day;
    _hour = _now.hour;
    _minute = (_now.minute ~/ 5) * 5;
  }

  List<String> get _days {
    final maxDay = DateTime(_year, _month + 1, 0).day;
    return List.generate(maxDay, (i) => (i + 1).toString());
  }

  /// Fly a nine-star number from center palace through all 9 palaces.
  /// Returns a 9-element list indexed by display position (0-8, row-major).
  static List<int> _flyNineStar(int centerNum, bool isShun) {
    final order = isShun
        ? const [5, 9, 6, 7, 2, 8, 3, 4, 1]   // 顺行
        : const [5, 1, 4, 3, 8, 2, 7, 6, 9];  // 逆行
    final result = List.filled(9, 0);
    for (int i = 0; i < 9; i++) {
      int palace = order[i];
      int num = ((centerNum - 1 + i) % 9) + 1;
      // Palace N -> display[N-1] (same as diaoti page's row-major layout)
      result[palace - 1] = num;
    }
    return result;
  }

  /// Determine if the date is in 冬至→夏至 (shun) or 夏至→冬至 (ni).
  static bool _isShunPeriod(Lunar lunar, Solar solar) {
    final jieQi = lunar.getJieQiTable();
    final dongZhi = jieQi['冬至'] ?? jieQi['DONG_ZHI'];
    final xiaZhi = jieQi['夏至'];

    if (dongZhi == null || xiaZhi == null) return true;

    final dateYmd = solar.toYmd();
    final dzYmd = dongZhi.toYmd();
    final xzYmd = xiaZhi.toYmd();

    // 冬至 → 夏至: 顺行
    if (dateYmd.compareTo(dzYmd) >= 0 && dateYmd.compareTo(xzYmd) < 0) return true;
    // 夏至 → 冬至: 逆行
    return false;
  }

  void _compute() {
    final solar = Solar.fromYmdHms(_year, _month, _day, _hour, _minute, 0);
    final lunar = Lunar.fromSolar(solar);

    final yearStar = lunar.getYearNineStar();
    final monthStar = lunar.getMonthNineStar();

    int yNum = yearStar.getIndex() + 1;
    int mMNum = monthStar.getIndex() + 1;
    // 《阳宅大成》法：以1744-01-29上元甲子日为一白，逆排
    final delta = DateTime(_year, _month, _day).difference(_dayEpoch).inDays;
    int dNum = _dayStarCycle[delta % 9];
    // 时紫白查表法
    final dayZhi = lunar.getDayZhi();
    final timeZhiIndex = lunar.getTimeZhiIndex();
    int tNum = _hourStarTable[_dayGroupIndex(dayZhi)][timeZhiIndex];

    final isShun = _isShunPeriod(lunar, solar);

    setState(() {
      _yearGrid = _flyNineStar(yNum, true);
      _monthGrid = _flyNineStar(mMNum, true);
      _dayGrid = _flyNineStar(dNum, isShun);
      _hourGrid = _flyNineStar(tNum, isShun);
      _dhIsShun = isShun;


      final ymd = '${_year}-${_month.toString().padLeft(2, '0')}-${_day.toString().padLeft(2, '0')}';
      final hm = '${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}';
      _dateLabel = '$ymd $hm';
      _computed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('紫白九星'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInputPanel(),
              if (_computed) ...[
                SizedBox(height: 16.h),
                _buildInfoBar(SuiyiPalette.of(context)),
                SizedBox(height: 12.h),
                Builder(
                  builder: (context) {
                    final palette = SuiyiPalette.of(context);
                    return Column(
                      children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: _buildGridSection(palette, '年紫白', _yearGrid, '顺行', palette.ochre)),
                          SizedBox(width: 10.w),
                          Expanded(child: _buildGridSection(palette, '月紫白', _monthGrid, '顺行', palette.jade)),
                        ]),
                        SizedBox(height: 10.h),
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: _buildGridSection(palette, '日紫白', _dayGrid, _dhIsShun ? '顺行' : '逆行', palette.favorable)),
                          SizedBox(width: 10.w),
                          Expanded(child: _buildGridSection(palette, '时紫白', _hourGrid, _dhIsShun ? '顺行' : '逆行', palette.plum)),
                        ]),
                      ],
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputPanel() {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('选择时间', style: TextStyle(fontSize: FontSizes.title.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 10.h),
            UnifiedDateTimeField(
              text: '$_year-${_month.toString().padLeft(2, '0')}-${_day.toString().padLeft(2, '0')}  ${_hour.toString().padLeft(2, '0')}:${_minute.toString().padLeft(2, '0')}',
              onTap: () => SimpleWheelDateTimePicker.show(
                context,
                initialYear: _year,
                initialMonth: _month,
                initialDay: _day,
                initialHour: _hour,
                initialMinute: _minute,
                title: '选择时间',
                onConfirm: (year, month, day, hour, minute) {
                  setState(() {
                    _year = year;
                    _month = month;
                    _day = day;
                    _hour = hour;
                    _minute = minute;
                  });
                },
              ),
            ),
            SizedBox(height: 8.h),
            _buildComputeButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildComputeButton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 16.h),
        SizedBox(
          height: 36.h,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _compute,
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor: Theme.of(context).colorScheme.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
            ),
            child: Text('排盘', style: TextStyle(fontSize: 13.sp)),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoBar(SuiyiPalette palette) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: palette.wash,
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Text(_dateLabel, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500)),
    );
  }

  Widget _buildGridSection(SuiyiPalette palette, String title, List<int> grid, String direction, Color accent) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.medium.r),
        side: BorderSide(color: accent.withAlpha(50), width: 1.5),
      ),
      child: Padding(
        padding: EdgeInsets.all(8.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: accent.withAlpha(30),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text(title, style: TextStyle(
                  fontSize: FontSizes.title.sp, fontWeight: FontWeight.bold, color: accent,
                )),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: direction == '顺行' ? palette.ochre.withAlpha(25) : palette.inkWater.withAlpha(25),
                  borderRadius: BorderRadius.circular(4.r),
                ),
                child: Text(direction, style: TextStyle(
                  fontSize: 11.sp,
                  color: direction == '顺行' ? palette.ochre : palette.inkWater,
                  fontWeight: FontWeight.bold,
                )),
              ),
            ]),
            SizedBox(height: 10.h),
            _buildNineGrid(palette, grid),
          ],
        ),
      ),
    );
  }

  Widget _buildNineGrid(SuiyiPalette palette, List<int> grid) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: palette.rule),
          borderRadius: BorderRadius.circular(6.r),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(5.r),
          child: GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 0,
              mainAxisSpacing: 0,
            ),
            itemCount: 9,
            itemBuilder: (context, index) {
              final num = grid[index];
              final isCenter = index == 4;
              return Container(
                decoration: BoxDecoration(
                  color: isCenter ? palette.gold.withAlpha(35) : Colors.transparent,
                  border: Border.all(color: palette.rule.withAlpha(110)),
                ),
                child: Center(
                  child: Text("$num", style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: _starColor(palette, num),
                  )),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Color _starColor(SuiyiPalette palette, int num) => switch (num) {
    1 || 6 || 8 => palette.mutedInk, // 白
    2 => palette.ink, // 黑
    3 => palette.jade, // 碧
    4 => palette.favorable, // 绿
    5 => palette.gold, // 黄
    7 => palette.adverse, // 赤
    9 => palette.violet, // 紫
    _ => palette.ink,
  };
}

