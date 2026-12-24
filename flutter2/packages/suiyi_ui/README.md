# 随易设计系统

主应用、九个功能包及共享 AI 设置使用同一套界面规范。干支神数在主应用内。页面只引用公开入口 `package:suiyi_ui/suiyi_ui.dart`。提供日间「山水书目」（`SuiyiTheme.light`）与夜间「月夜」（`SuiyiTheme.night`）两套主题；独立应用默认使用 `SuiyiTheme.light`，嵌入主应用时优先继承宿主主题并支持在线换肤。奇门独立运行时保留自有深色排版契约。

## 要改什么，去哪里找

| 目标 | 文件与用法 |
| --- | --- |
| 主色、宣纸、字体、标题、按钮、弹窗、导航 | `lib/src/theme.dart`（`SuiyiTheme.light` / `SuiyiTheme.night`）。优先用 Material 原生组件和 `Theme.of(context)`，保留焦点、键盘和无障碍行为 |
| 间距、圆角、触控尺寸 | `lib/src/tokens.dart` 的 `SuiyiMetrics` |
| 宣纸层次、五行、吉凶、阴阳与批注色 | 同文件的 `SuiyiPalette`（`ThemeExtension`），组件内通过 `SuiyiPalette.of(context)` 动态读取；业务模块继续决定语义和排盘位置 |
| 山水、页眉、书页边角、图章 | `lib/src/ink_landscape.dart`（`InkLandscape.fromPalette`、`MountainEdge.fromPalette`、`FolioBorder.fromPalette`）和 `lib/src/seal.dart`（`SuiyiSeal(..., color: ...)`） |
| 阅读面板、时间滚轮 | `lib/src/components.dart`。滚轮选择范围及回调留在功能包 |
| 字体和截图测试 | 字体在 `assets/fonts`。测试导入 `package:suiyi_ui/testing.dart`，初始化 binding 后调用 `setUpAll(loadSuiyiFonts)` |

```dart
final theme = Theme.of(context);
final palette = SuiyiPalette.of(context);
return SuiyiPanel(
  child: Text(
    title,
    style: theme.textTheme.titleMedium?.copyWith(color: palette.ink),
  ),
);
```

`SuiyiTrigrams.ttf` 提供八卦、异或、范围符及大于等于号。正常构建直接使用仓库内字体。仅在修改字形时，使用装有 fontTools 的 Python 运行 `tool/build_trigrams.py`。

## 校验

从 `flutter2` 目录执行以下命令。

```powershell
./tools/addtwo.ps1 check
dart tools/check_ui_test.dart
./tools/addtwo.ps1 test suiyi_ui -Offline
./tools/addtwo.ps1 test -Offline
```

首次缺少缓存时去掉 `-Offline`。修改模块后用包名再跑该模块测试，例如 `./tools/addtwo.ps1 test qimen_dunjia -Offline`。

工程检查、主应用测试和发布构建会执行 `tools/check_ui.dart`。脚本按文件、表达式和次数检查新增的色值、静态设计令牌取色（`static_token`）、独立主题、字体、字号、间距、圆角、容器装饰和按钮样式。保留在 `tools/ui_baseline.json` 的条目包括既有布局和专业图形。减少旧样式时，可先用 `dart tools/check_ui.dart --snapshot` 查看新清单，或执行 `dart tools/check_ui.dart --tighten` 仅对已减少的条目做减量收紧。新增绘图例外需逐条核对，不要直接覆盖整份基线。

检查基于文本匹配，不能识别所有变量间接赋值或确认图形是否遮挡。变更主题后仍需查看手机、桌面、大字号和弹窗的截图，确认后再更新对应基准图。
