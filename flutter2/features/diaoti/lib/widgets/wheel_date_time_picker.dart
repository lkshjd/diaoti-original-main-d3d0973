import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

typedef OnDateTimeConfirmed =
    void Function(int year, int month, int day, int hour, int minute, int second);

class UnifiedDateTimeField extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final EdgeInsetsGeometry? padding;
  final bool compact;

  const UnifiedDateTimeField({
    super.key,
    required this.text,
    required this.onTap,
    this.padding,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    final inner = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(compact ? 6.r : 8.r),
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 40.h : 0),
        padding: padding ??
            EdgeInsets.symmetric(
              vertical: compact ? 4.h : 12.h,
              horizontal: compact ? 10.w : 16.w,
            ),
        decoration: BoxDecoration(
          border: Border.all(color: palette.rule),
          borderRadius: BorderRadius.circular(compact ? 6.r : 8.r),
          color: palette.wash,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.access_time, color: palette.quiet, size: compact ? 14.sp : 24.sp),
            SizedBox(width: compact ? 4.w : 10.w),
            Expanded(
              child: Text(
                text,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: compact ? 11.sp : 16.sp, fontWeight: FontWeight.w500),
              ),
            ),
            SizedBox(width: compact ? 4.w : 10.w),
            Icon(Icons.arrow_drop_down, color: palette.quiet, size: compact ? 14.sp : 24.sp),
          ],
        ),
      ),
    );
    return compact ? SizedBox(height: 42.h, child: inner) : inner;
  }
}

class UnifiedDatePickerField extends StatelessWidget {
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final DateTime firstDate;
  final DateTime lastDate;

  UnifiedDatePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    DateTime? firstDate,
    DateTime? lastDate,
  })  : firstDate = firstDate ?? DateTime(1900),
        lastDate = lastDate ?? DateTime(2100);

  @override
  Widget build(BuildContext context) {
    return UnifiedDateTimeField(
      text:
          '$label：${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}',
      compact: true,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: value,
          firstDate: firstDate,
          lastDate: lastDate,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

class UnifiedWheelDateField extends StatelessWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool compact;

  const UnifiedWheelDateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.compact = true,
  });

  @override
  Widget build(BuildContext context) {
    return UnifiedDateTimeField(
      compact: compact,
      text:
          '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}',
      onTap: () => WheelDateTimePicker.show(
        context,
        initialYear: value.year,
        initialMonth: value.month,
        initialDay: value.day,
        initialHour: 0,
        initialMinute: 0,
        initialSecond: 0,
        title: '选择日期',
        onConfirm: (year, month, day, hour, minute, second) {
          onChanged(DateTime(year, month, day));
        },
      ),
    );
  }
}

class WheelDateTimePicker extends StatefulWidget {
  final int initialYear;
  final int initialMonth;
  final int initialDay;
  final int initialHour;
  final int initialMinute;
  final int initialSecond;
  final OnDateTimeConfirmed onConfirm;
  final String title;

  const WheelDateTimePicker({
    super.key,
    required this.initialYear,
    required this.initialMonth,
    required this.initialDay,
    required this.initialHour,
    required this.initialMinute,
    required this.initialSecond,
    required this.onConfirm,
    this.title = '选择时间',
  });

  static void show(
    BuildContext context, {
    required int initialYear,
    required int initialMonth,
    required int initialDay,
    required int initialHour,
    required int initialMinute,
    required int initialSecond,
    required OnDateTimeConfirmed onConfirm,
    String title = '选择时间',
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => WheelDateTimePicker(
        initialYear: initialYear,
        initialMonth: initialMonth,
        initialDay: initialDay,
        initialHour: initialHour,
        initialMinute: initialMinute,
        initialSecond: initialSecond,
        onConfirm: onConfirm,
        title: title,
      ),
    );
  }

  @override
  State<WheelDateTimePicker> createState() => _WheelDateTimePickerState();
}

class _WheelDateTimePickerState extends State<WheelDateTimePicker> {
  late int _year;
  late int _month;
  late int _day;
  late int _hour;
  late int _minute;
  late int _second;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
    _month = widget.initialMonth;
    _day = widget.initialDay;
    _hour = widget.initialHour;
    _minute = widget.initialMinute;
    _second = widget.initialSecond;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: 320.h,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () {
                      widget.onConfirm(
                        _year,
                        _month,
                        _day,
                        _hour,
                        _minute,
                        _second,
                      );
                      Navigator.pop(context);
                    },
                    child: const Text('确定'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                children: [
                  _buildPickerColumn(
                    flex: 2,
                    label: '年',
                    itemCount: 4000,
                    initialItem: _year - 1,
                    textBuilder: (i) => '${i + 1}',
                    onChanged: (i) => setState(() => _year = i + 1),
                  ),
                  _buildPickerColumn(
                    label: '月',
                    itemCount: 12,
                    initialItem: _month - 1,
                    textBuilder: (i) => '${i + 1}'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _month = i + 1),
                  ),
                  _buildPickerColumn(
                    label: '日',
                    itemCount: 31,
                    initialItem: _day - 1,
                    textBuilder: (i) => '${i + 1}'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _day = i + 1),
                  ),
                  _buildPickerColumn(
                    label: '时',
                    itemCount: 24,
                    initialItem: _hour,
                    textBuilder: (i) => '$i'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _hour = i),
                  ),
                  _buildPickerColumn(
                    label: '分',
                    itemCount: 60,
                    initialItem: _minute,
                    textBuilder: (i) => '$i'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _minute = i),
                  ),
                  _buildPickerColumn(
                    label: '秒',
                    itemCount: 60,
                    initialItem: _second,
                    textBuilder: (i) => '$i'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _second = i),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerColumn({
    int flex = 1,
    required String label,
    required int itemCount,
    required int initialItem,
    required String Function(int) textBuilder,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      flex: flex,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(top: 4.h, bottom: 2.h),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                color: SuiyiPalette.of(context).quiet,
              ),
            ),
          ),
          Expanded(
            child: SuiyiWheel(child:CupertinoPicker(
              scrollController: FixedExtentScrollController(initialItem: initialItem),
              itemExtent: 36.h,
              diameterRatio: 1.2,
              squeeze: 1.0,
              onSelectedItemChanged: onChanged,
              children: List.generate(
                itemCount,
                (i) => Center(
                  child: Text(textBuilder(i), style: TextStyle(fontSize: 16.sp)),
                ),
              ),
            )),
          ),
        ],
      ),
    );
  }
}

class SimpleWheelDateTimePicker extends StatefulWidget {
  final int initialYear;
  final int initialMonth;
  final int initialDay;
  final int initialHour;
  final int initialMinute;
  final void Function(int year, int month, int day, int hour, int minute) onConfirm;
  final String title;

  const SimpleWheelDateTimePicker({
    super.key,
    required this.initialYear,
    required this.initialMonth,
    required this.initialDay,
    required this.initialHour,
    required this.initialMinute,
    required this.onConfirm,
    this.title = '选择时间',
  });

  static void show(
    BuildContext context, {
    required int initialYear,
    required int initialMonth,
    required int initialDay,
    required int initialHour,
    required int initialMinute,
    required void Function(int year, int month, int day, int hour, int minute)
        onConfirm,
    String title = '选择时间',
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SimpleWheelDateTimePicker(
        initialYear: initialYear,
        initialMonth: initialMonth,
        initialDay: initialDay,
        initialHour: initialHour,
        initialMinute: initialMinute,
        onConfirm: onConfirm,
        title: title,
      ),
    );
  }

  @override
  State<SimpleWheelDateTimePicker> createState() => _SimpleWheelDateTimePickerState();
}

class _SimpleWheelDateTimePickerState extends State<SimpleWheelDateTimePicker> {
  late int _year;
  late int _month;
  late int _day;
  late int _hour;
  late int _minute;

  @override
  void initState() {
    super.initState();
    _year = widget.initialYear;
    _month = widget.initialMonth;
    _day = widget.initialDay;
    _hour = widget.initialHour;
    _minute = widget.initialMinute;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: 280.h,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  TextButton(
                    onPressed: () {
                      widget.onConfirm(_year, _month, _day, _hour, _minute);
                      Navigator.pop(context);
                    },
                    child: const Text('确定'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: Row(
                children: [
                  _buildPickerColumn(
                    flex: 2,
                    label: '年',
                    itemCount: 4000,
                    initialItem: _year - 1,
                    textBuilder: (i) => '${i + 1}',
                    onChanged: (i) => setState(() => _year = i + 1),
                  ),
                  _buildPickerColumn(
                    label: '月',
                    itemCount: 12,
                    initialItem: _month - 1,
                    textBuilder: (i) => '${i + 1}'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _month = i + 1),
                  ),
                  _buildPickerColumn(
                    label: '日',
                    itemCount: 31,
                    initialItem: _day - 1,
                    textBuilder: (i) => '${i + 1}'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _day = i + 1),
                  ),
                  _buildPickerColumn(
                    label: '时',
                    itemCount: 24,
                    initialItem: _hour,
                    textBuilder: (i) => '$i'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _hour = i),
                  ),
                  _buildPickerColumn(
                    label: '分',
                    itemCount: 60,
                    initialItem: _minute,
                    textBuilder: (i) => '$i'.padLeft(2, '0'),
                    onChanged: (i) => setState(() => _minute = i),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPickerColumn({
    int flex = 1,
    required String label,
    required int itemCount,
    required int initialItem,
    required String Function(int) textBuilder,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      flex: flex,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(top: 4.h, bottom: 2.h),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                color: SuiyiPalette.of(context).quiet,
              ),
            ),
          ),
          Expanded(
            child: SuiyiWheel(child:CupertinoPicker(
              scrollController: FixedExtentScrollController(initialItem: initialItem),
              itemExtent: 36.h,
              diameterRatio: 1.2,
              squeeze: 1.0,
              onSelectedItemChanged: onChanged,
              children: List.generate(
                itemCount,
                (i) => Center(
                  child: Text(textBuilder(i), style: TextStyle(fontSize: 16.sp)),
                ),
              ),
            )),
          ),
        ],
      ),
    );
  }
}
