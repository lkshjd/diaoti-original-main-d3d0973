import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';

// 自定义 StatefulWidget 用于单元格对话框
class CellDialogWidget extends StatefulWidget {
  static const contentKey = ValueKey<String>('ganzhi_dialog_content');

  final int cellIndex;
  final List<String> ganzhiList;
  final List<Map<String, dynamic>> ganzhiWithXingShen;
  final String? firstMatchedGanzhi;
  final Function(int, int, bool, int) rearrangeGrid;

  const CellDialogWidget({
    Key? key,
    required this.cellIndex,
    required this.ganzhiList,
    required this.ganzhiWithXingShen,
    required this.firstMatchedGanzhi,
    required this.rearrangeGrid,
  }) : super(key: key);

  @override
  CellDialogWidgetState createState() => CellDialogWidgetState();
}

class CellDialogWidgetState extends State<CellDialogWidget> {
  late bool _isYangDun;
  late int _zaNum;
  late int _selectedGanzhiIndex;

  @override
  void initState() {
    super.initState();
    _isYangDun = true; // 默认阳遁
    _zaNum = 1; // 默认匝数
    _selectedGanzhiIndex = 0; // 默认选择第一个干支

    // 如果有匹配到星神的干支，则默认选择第一个匹配的干支
    if (widget.firstMatchedGanzhi != null) {
      for (int i = 0; i < widget.ganzhiWithXingShen.length; i++) {
        if (widget.ganzhiWithXingShen[i]['pureGanzhi'] ==
            widget.firstMatchedGanzhi) {
          _selectedGanzhiIndex = i;
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final dialogWidth = (screenSize.width - 48).clamp(280.0, 720.0);
    final dialogHeight = (screenSize.height - 180).clamp(280.0, 620.0);

    // 如果有匹配到星神的干支，则显示两个标签页，否则只显示再次轮排标签页
    if (widget.ganzhiWithXingShen.isNotEmpty) {
      return AlertDialog(
        title: const Text('干支操作'),
        insetPadding: const EdgeInsets.all(24),
        content: SizedBox(
          key: CellDialogWidget.contentKey,
          width: dialogWidth,
          height: dialogHeight,
          child: _buildTabbedDialogContentWithXingShen(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('关闭'),
          ),
        ],
      );
    } else {
      // 没有匹配到星神的干支，只显示再次轮排卡片
      return AlertDialog(
        title: const Text('再次轮排'),
        insetPadding: const EdgeInsets.all(24),
        content: SizedBox(
          key: CellDialogWidget.contentKey,
          width: dialogWidth,
          height: dialogHeight,
          child: _buildDiaotiCard(),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
            },
            child: const Text('关闭'),
          ),
        ],
      );
    }
  }

  // 构建带星神信息的标签页对话框内容
  Widget _buildTabbedDialogContentWithXingShen() {
    return DefaultTabController(
      length: 2,
      initialIndex: 0, // 默认显示星神信息标签页
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 标签页头部
          const TabBar(
            tabs: [
              Tab(text: '星神信息'),
              Tab(text: '再次轮排'),
            ],
          ),
          const SizedBox(height: 8),
          // 标签页内容
          Expanded(
            child: TabBarView(
              children: [
                // 星神信息卡片
                _buildXingShenCardWithDropdown(),
                // 再次轮排卡片
                _buildDiaotiCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 构建带下拉框的星神信息卡片
  Widget _buildXingShenCardWithDropdown() {
    List<Map<String, dynamic>> ganzhiWithXingShen = widget.ganzhiWithXingShen;
    String defaultGanzhi = widget.firstMatchedGanzhi ?? '';

    // 初始化选中的干支
    String selectedGanzhi = defaultGanzhi;

    // 定义一个函数来获取选中干支的信息
    Map<String, dynamic>? getSelectedItem(String ganzhi) {
      for (var item in ganzhiWithXingShen) {
        if (item['pureGanzhi'] == ganzhi) {
          return item;
        }
      }
      return null;
    }

    // 获取当前选中项的数据
    Map<String, dynamic>? selectedItem = getSelectedItem(selectedGanzhi);
    List<Map<String, dynamic>>? selectedXingShenInfo = selectedItem != null
        ? selectedItem['xingShenInfo'] as List<Map<String, dynamic>>?
        : null;
    String? selectedGanzhiWithNayin = selectedItem != null
        ? selectedItem['ganzhi'] as String?
        : null;

    // 按年命分组星神信息
    Map<String, List<String>> xingShenByNianMing = {};
    if (selectedXingShenInfo != null) {
      for (var info in selectedXingShenInfo) {
        String nianMing = info['nianMing'] as String;
        String xingShen = info['xingShen'] as String;

        if (!xingShenByNianMing.containsKey(nianMing)) {
          xingShenByNianMing[nianMing] = [];
        }
        xingShenByNianMing[nianMing]!.add(xingShen);
      }
    }

    // 获取年命数组
    List<String> nianMingList = xingShenByNianMing.keys.toList();

    return StatefulBuilder(
      builder: (context, setState) {
        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 干支选择下拉框
              Text('选择干支', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedGanzhi,
                isExpanded: true,
                decoration: const InputDecoration(prefixIcon: Icon(Icons.list)),
                items: ganzhiWithXingShen.map((item) {
                  return DropdownMenuItem<String>(
                    value: item['pureGanzhi'],
                    child: Text(item['pureGanzhi']),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) {
                    // 重新获取选中项的数据
                    Map<String, dynamic>? newSelectedItem = getSelectedItem(
                      value,
                    );
                    List<Map<String, dynamic>>? newXingShenInfo =
                        newSelectedItem != null
                        ? newSelectedItem['xingShenInfo']
                              as List<Map<String, dynamic>>
                        : null;
                    String? newGanzhiWithNayin = newSelectedItem != null
                        ? newSelectedItem['ganzhi'] as String
                        : null;

                    // 重新按年命分组星神信息
                    Map<String, List<String>> newXingShenByNianMing = {};
                    if (newXingShenInfo != null) {
                      for (var info in newXingShenInfo) {
                        String nianMing = info['nianMing'] as String;
                        String xingShen = info['xingShen'] as String;

                        if (!newXingShenByNianMing.containsKey(nianMing)) {
                          newXingShenByNianMing[nianMing] = [];
                        }
                        newXingShenByNianMing[nianMing]!.add(xingShen);
                      }
                    }

                    // 更新年命数组
                    List<String> newNianMingList = newXingShenByNianMing.keys
                        .toList();

                    setState(() {
                      // 更新所有状态变量
                      selectedGanzhi = value;
                      selectedItem = newSelectedItem;
                      selectedXingShenInfo = newXingShenInfo;
                      selectedGanzhiWithNayin = newGanzhiWithNayin;
                      xingShenByNianMing.clear();
                      xingShenByNianMing.addAll(newXingShenByNianMing);
                      nianMingList = newNianMingList;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              // 显示选中干支的信息
              if (selectedGanzhiWithNayin != null) ...[
                Text(
                  '干支: $selectedGanzhiWithNayin',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
              ],
              // 显示年命分组的星神信息，使用左右滑动的方式
              if (nianMingList.isNotEmpty) ...[
                Text(
                  '星神列表（左右滑动查看不同年命）:',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                // 使用PageView实现左右滑动，并添加页面指示器
                Column(
                  children: [
                    // PageView部分
                    SizedBox(
                      height: 240,
                      child: PageView.builder(
                        itemCount: nianMingList.length,
                        itemBuilder: (context, index) {
                          String nianMing = nianMingList[index];
                          List<String> xingShenList =
                              xingShenByNianMing[nianMing]!;

                          return Card(
                            margin: const EdgeInsets.all(4),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // 显示年命标题
                                  Text(
                                    '$nianMing年命',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 10),
                                  // 显示该年命下的星神列表
                                  Expanded(
                                    child: ListView(
                                      children: xingShenList.map((xingShen) {
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 6,
                                          ),
                                          child: Text('• $xingShen'),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    // 页面指示器
                    if (nianMingList.length > 1) ...[
                      const SizedBox(height: 10),
                      // 简易页面指示器
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(nianMingList.length, (index) {
                          return Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          );
                        }),
                      ),
                    ],
                  ],
                ),
              ] else ...[
                Text(
                  '未找到对应的星神信息',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // 构建再次轮排卡片
  Widget _buildDiaotiCard() {
    return DiaotiCardWidget(
      cellIndex: widget.cellIndex,
      ganzhiList: widget.ganzhiList,
      initialYangDun: _isYangDun,
      initialZaNum: _zaNum,
      initialSelectedGanzhiIndex: _selectedGanzhiIndex,
      onRearrange: widget.rearrangeGrid,
    );
  }
}

// 自定义 StatefulWidget 用于再次轮排卡片
class DiaotiCardWidget extends StatefulWidget {
  final int cellIndex;
  final List<String> ganzhiList;
  final bool initialYangDun;
  final int initialZaNum;
  final int initialSelectedGanzhiIndex;
  final Function(int, int, bool, int) onRearrange;

  const DiaotiCardWidget({
    Key? key,
    required this.cellIndex,
    required this.ganzhiList,
    required this.initialYangDun,
    required this.initialZaNum,
    required this.initialSelectedGanzhiIndex,
    required this.onRearrange,
  }) : super(key: key);

  @override
  DiaotiCardWidgetState createState() => DiaotiCardWidgetState();
}

class DiaotiCardWidgetState extends State<DiaotiCardWidget> {
  late bool _isYangDun;
  late int _zaNum;
  late int _selectedGanzhiIndex;

  @override
  void initState() {
    super.initState();
    _isYangDun = widget.initialYangDun;
    _zaNum = widget.initialZaNum;
    _selectedGanzhiIndex = widget.initialSelectedGanzhiIndex;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 干支选择
          Text('选择干支', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          // 显示所有干支供选择
          if (widget.ganzhiList.length > 1) ...[
            // 多个干支时显示选择器
            Column(
              children: List.generate(widget.ganzhiList.length, (index) {
                return ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  title: Text(widget.ganzhiList[index]),
                  leading: Radio<int>(
                    value: index,
                    groupValue: _selectedGanzhiIndex,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedGanzhiIndex = value;
                        });
                      }
                    },
                  ),
                  onTap: () {
                    setState(() {
                      _selectedGanzhiIndex = index;
                    });
                  },
                  selected: _selectedGanzhiIndex == index,
                  selectedTileColor: Colors.transparent,
                );
              }),
            ),
          ] else ...[
            // 单个干支时直接显示
            ListTile(
              dense: true,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              title: Text(widget.ganzhiList[0]),
              leading: Icon(
                Icons.check_circle_outline,
                color: Theme.of(context).colorScheme.secondary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          // 阴阳遁选择
          Text('阴阳遁', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('阳遁')),
              ButtonSegment(value: false, label: Text('阴遁')),
            ],
            selected: {_isYangDun},
            onSelectionChanged: (selection) {
              setState(() => _isYangDun = selection.first);
            },
          ),
          const SizedBox(height: 16),
          // 匝数选择
          Row(
            children: [
              Text('匝数', style: Theme.of(context).textTheme.labelLarge),
              const Spacer(),
              Text('$_zaNum 匝', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          Slider(
            value: _zaNum.toDouble(),
            min: 1,
            max: 3,
            divisions: 2,
            label: '$_zaNum',
            onChanged: (value) {
              setState(() {
                _zaNum = value.toInt();
              });
            },
          ),
          const SizedBox(height: 12),
          // 确定按钮
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              // 执行重新排布九宫格的逻辑，传递选中的干支索引和阴阳遁
              widget.onRearrange(
                widget.cellIndex,
                _selectedGanzhiIndex,
                _isYangDun,
                _zaNum,
              );
            },
            icon: const Icon(Icons.refresh),
            label: const Text('再次轮排'),
          ),
        ],
      ),
    );
  }
}
