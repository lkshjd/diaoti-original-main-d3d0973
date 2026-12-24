import 'package:flutter/material.dart';
import 'package:diaoti_flutter/models/constants.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

// 六十甲子对照表页面
class JiaziTablePage extends StatelessWidget {
  const JiaziTablePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // 将标题改为"六十甲子对照表"（保持居中，这是AppBar的默认行为）
        title: const Text('六十甲子对照表'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // 确保正确返回
            Navigator.maybePop(context);
          },
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          // 根据屏幕宽度调整列数
          int crossAxisCount = constraints.maxWidth > 600 ? 10 : 5;

          return Padding(
            // 使用固定内边距
            padding: EdgeInsets.all(16.w),
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                // 使用固定间距
                crossAxisSpacing: 5.w,
                mainAxisSpacing: 5.h,
              ),
              itemCount: sixtyJia.length,
              itemBuilder: (context, index) {
                String ganzhi = sixtyJia[index];
                // 查找纳音
                String nayin = '';
                for (MapEntry<String, String> entry in jiaZiNaYin.entries) {
                  if (entry.key.contains(ganzhi)) {
                    nayin = entry.value;
                    break;
                  }
                }

                final colors = Theme.of(context).colorScheme;
                return Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: colors.outlineVariant),
                    color: colors.surfaceContainerLowest,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          ganzhi,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14.sp,
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          nayin,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
