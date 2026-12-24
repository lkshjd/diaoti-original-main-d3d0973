/// 天星择日设置对话框
library pick_dialog;

import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/chart_mode.dart';

class PickDialog extends StatefulWidget {
  const PickDialog({super.key});
  @override
  State<PickDialog> createState() => _PickDialogState();
}

class _PickDialogState extends State<PickDialog> {
  late bool trueNorth_;
  late bool pickSidereal;
  late bool pickHouse;
  late bool pickAdjust;
  late int degreeMode;
  late int houseSystem;
  late int siderealSystem;

  @override
  void initState() {
    super.initState();
    trueNorth_ = ChartModeState.trueNorth;
    pickSidereal = ChartModeState.pickSiderealMode;
    pickHouse = ChartModeState.pickHouseMode;
    pickAdjust = ChartModeState.pickAdjustMode;
    degreeMode = ChartModeState.degreeMode.value;
    houseSystem = ChartModeState.houseSystemIndex;
    siderealSystem = ChartModeState.siderealSystemIndex;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('天星择日设置'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('盘式'),
            _switch('二十八宿今宿制 (恒星黄道)', pickSidereal, (v) {
              setState(() => pickSidereal = v);
              ChartModeState.pickSiderealMode = v;
            }),
            _switch('十二宫位', pickHouse, (v) {
              setState(() => pickHouse = v);
              ChartModeState.pickHouseMode = v;
            }),
            _switch('古法修正', pickAdjust, (v) {
              setState(() => pickAdjust = v);
              ChartModeState.pickAdjustMode = v;
            }),
            const SizedBox(height: 12),
            _section('度数显示'),
            Row(children: [
              _radio('二十四山', degreeMode == 0, () {
                setState(() => degreeMode = 0);
                ChartModeState.degreeMode = DegreeMode.mountain;
              }),
              const SizedBox(width: 16),
              _radio('黄道度数', degreeMode == 1, () {
                setState(() => degreeMode = 1);
                ChartModeState.degreeMode = DegreeMode.zodiac;
              }),
            ]),
            const SizedBox(height: 12),
            _section('子正方向'),
            Row(children: [
              _radio('磁北 (子正磁北)', !trueNorth_, () {
                setState(() => trueNorth_ = false);
                ChartModeState.trueNorth = false;
              }),
              const SizedBox(width: 16),
              _radio('真北 (地理北极)', trueNorth_, () {
                setState(() => trueNorth_ = true);
                ChartModeState.trueNorth = true;
              }),
            ]),
            const SizedBox(height: 12),
            _section('宫位系统'),
            DropdownButtonFormField<int>(
              initialValue: houseSystem,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                for (int i = 0; i < houseSystems.length; i++)
                  DropdownMenuItem(value: i, child: Text('${houseSystems[i]} ${houseSystemNames[i]}')),
              ],
              onChanged: (v) {
                setState(() => houseSystem = v ?? 3);
                ChartModeState.houseSystemIndex = v ?? 3;
              },
            ),
            const SizedBox(height: 12),
            _section('二十八宿恒星系统'),
            DropdownButtonFormField<int>(
              initialValue: siderealSystem,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                for (int i = 0; i < siderealSystems.length; i++)
                  DropdownMenuItem(value: i, child: Text(siderealSystems[i], style: const TextStyle(fontSize: 12))),
              ],
              onChanged: (v) {
                setState(() => siderealSystem = v ?? 1);
                ChartModeState.siderealSystemIndex = v ?? 1;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        ElevatedButton(
          onPressed: () {
            ChartModeState.chartMode = ChartMainMode.pick;
            Navigator.pop(context);
          },
          child: const Text('确定 (择日模式)'),
        ),
      ],
    );
  }

  Widget _section(String t) => Builder(
    builder: (context) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        t,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    ),
  );

  Widget _switch(String label, bool val, ValueChanged<bool> cb) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [Text(label, style: const TextStyle(fontSize: 13)), Switch(value: val, onChanged: cb)],
  );

  Widget _radio(String label, bool sel, VoidCallback cb) => GestureDetector(
    onTap: cb,
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Radio<bool>(value: true, groupValue: sel, onChanged: (_) => cb()),
      Text(label, style: const TextStyle(fontSize: 13)),
    ]),
  );
}