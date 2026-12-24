/// 时间选择器组件
library;

/// 时间选择器组件
/// 提供年、月、日、时的滚动选择

import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../constants/diaoti_constants.dart';

class TimeSelector extends StatelessWidget {
  final int selectedYear;
  final int selectedMonth;
  final int selectedDay;
  final int selectedHour;
  final ValueChanged<int> onYearChanged;
  final ValueChanged<int> onMonthChanged;
  final ValueChanged<int> onDayChanged;
  final ValueChanged<int> onHourChanged;

  const TimeSelector({
    super.key,
    required this.selectedYear,
    required this.selectedMonth,
    required this.selectedDay,
    required this.selectedHour,
    required this.onYearChanged,
    required this.onMonthChanged,
    required this.onDayChanged,
    required this.onHourChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildPicker(
          context,
          label: InputLabels.year,
          value: selectedYear.toString(),
          onTap: () => _showPicker(context, PickerType.year),
        ),
        SizedBox(width: 8.w),
        _buildPicker(
          context,
          label: InputLabels.month,
          value: selectedMonth.toString().padLeft(2, '0'),
          onTap: () => _showPicker(context, PickerType.month),
        ),
        SizedBox(width: 8.w),
        _buildPicker(
          context,
          label: InputLabels.day,
          value: selectedDay.toString().padLeft(2, '0'),
          onTap: () => _showPicker(context, PickerType.day),
        ),
        SizedBox(width: 8.w),
        _buildPicker(
          context,
          label: InputLabels.hour,
          value: selectedHour.toString().padLeft(2, '0'),
          onTap: () => _showPicker(context, PickerType.hour),
        ),
      ],
    );
  }

  Widget _buildPicker(
    BuildContext context, {
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final palette = SuiyiPalette.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.medium),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 8.w),
          decoration: BoxDecoration(
            border: Border.all(color: palette.rule),
            borderRadius: BorderRadius.circular(Radii.medium),
            color: palette.wash,
          ),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: FontSizes.small,
                  color: palette.quiet,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                value,
                style: TextStyle(
                  fontSize: FontSizes.large,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPicker(BuildContext context, PickerType type) {
    final items = _getItems(type);
    final currentIndex = _getCurrentIndex(type);

    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return SizedBox(
          height: 300,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(ButtonLabels.cancel),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _onSelected(context, type, currentIndex);
                    },
                    child: const Text(ButtonLabels.confirm),
                  ),
                ],
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final isSelected = index == currentIndex;
                    return ListTile(
                      title: Text(
                        items[index],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Theme.of(context).primaryColor : null,
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _onSelected(context, type, index);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<String> _getItems(PickerType type) {
    switch (type) {
      case PickerType.year:
        return List.generate(Ranges.yearRange, (i) => '${i + 1}');
      case PickerType.month:
        return List.generate(Ranges.monthRange, (i) => '${i + 1}'.padLeft(2, '0'));
      case PickerType.day:
        return List.generate(Ranges.dayRange, (i) => '${i + 1}'.padLeft(2, '0'));
      case PickerType.hour:
        return List.generate(Ranges.hourRange, (i) => '$i'.padLeft(2, '0'));
    }
  }

  int _getCurrentIndex(PickerType type) {
    switch (type) {
      case PickerType.year:
        return selectedYear - 1;
      case PickerType.month:
        return selectedMonth - 1;
      case PickerType.day:
        return selectedDay - 1;
      case PickerType.hour:
        return selectedHour;
    }
  }

  void _onSelected(BuildContext context, PickerType type, int index) {
    switch (type) {
      case PickerType.year:
        onYearChanged(index + 1);
        break;
      case PickerType.month:
        onMonthChanged(index + 1);
        break;
      case PickerType.day:
        onDayChanged(index + 1);
        break;
      case PickerType.hour:
        onHourChanged(index);
        break;
    }
  }
}

enum PickerType { year, month, day, hour }
