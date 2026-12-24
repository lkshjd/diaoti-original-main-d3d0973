# dart4 第一阶段低风险重构说明

## 当前问题

当前 `lib/zeji_page.dart` 同时承担了：

- 页面状态与交互
- 结果等级判定
- 星神分类过滤
- 禄/马分类过滤
- 目标宫位吊替干支与星神来源判断
- 列表与详情 badge 组装

这会导致页面文件过大、规则分散、后续继续加条件时容易误改既有行为。

## 本阶段目标

本阶段只做低风险拆分，不改核心择吉计算结果，不改 native / moira / 真太阳时主链路。

目标：

- 把 `zeji_page.dart` 中的过滤、目标宫位逻辑、badge 组装拆出
- 保持现有“禄/马分类”“年吊替不计禄马”“天月德 / 禄 / 马 badge”行为不变
- 让 `zeji_page.dart` 只保留页面状态、数据加载、交互触发、UI 组合

## 拆分后的模块边界

### `lib/features/zeji/zeji_filter.dart`

负责：

- 结果等级刷新
- 禄/马来源字段刷新
- 普通星神分类过滤
- 禄/马专属分类过滤
- 无匹配时是否回退到全部
- 最终排序与输出

### `lib/features/zeji/zeji_target_logic.dart`

负责：

- 扩展年命列表构建
- 目标宫位干支收集
- 目标宫位星神来源收集
- 星神去重收集
- 等级判定

### `lib/features/zeji/zeji_badges.dart`

负责：

- 列表 badge 规格组装
- 详情 badge 规格组装
- badge 文案与颜色语义

## 本阶段明确不动

- `lib/moira/main.dart`
- `lib/services/native_ephemeris.dart`
- `lib/services/python_ephemeris.dart`
- 真太阳时核心计算公式
- Android FFI 初始化逻辑
- `lib/main.dart` 的 tab 壳与 preload 策略
- 全局状态管理方案
- 大规模模型类型化与目录总重组

## 验证清单

- 择吉基础结果仍能正常计算
- “全部”分类行为不变
- 普通星神分类行为不变
- “禄/马”分类只显示带禄或马标签的结果
- “禄/马”分类无结果时显示“无”，不回退到全部
- 年吊替不计入禄/马来源
- 详情 badge 只显示月吊替 / 日吊替来源
- `dart analyze` 无新增 error
