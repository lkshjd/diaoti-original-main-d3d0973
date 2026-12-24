# 择吉页面说明文档

## 一、整体架构

```
用户输入（时间范围 + 地点 + 年命组）
        │
        ▼
┌──────────────────────────────┐
│  ZejiCalculator.calculate()  │  核心计算引擎
│  时间切片 → 真太阳时 → 星历 │
└──────────────┬───────────────┘
               │ 返回 List<ZejiResult>
               ▼
┌──────────────────────────────┐
│  _ZeJiPageState              │  UI 层
│  分级、分类过滤、排序、展示  │
└──────────────────────────────┘
```

### 关键文件

| 文件 | 职责 |
|---|---|
| `zeji_calculator.dart` | 择吉计算引擎：时间切片、真太阳时、星历批量调用、八字计算、吊替、吉方筛选、星体匹配 |
| `zeji_page.dart` | UI 层：输入面板、结果列表、详情卡片、分级逻辑、星神分类过滤 |
| `xiong_fang_calculator.dart` | 凶方禁区计算：太岁、年破、天官符、地官符、吊替落宫、紫白五黄、丙丁独火、戊己都天、戊子煞、重游煞、年命相冲 |
| `true_solar_time.dart` | 真太阳时工具：经度偏移 + Spencer 均时差公式 |
| `twentyfour_mountains.dart` | 二十四山映射、五行生克、宫位转换 |

---

## 二、计算引擎 `ZejiCalculator`

### 2.1 `calculate()` 主流程

```
1. 根据时间范围和步长生成时间切片列表 slices[]
2. 收集所有切片的 jdUt（真太阳时 → Solar → JulianDay），构建批量 Python 星历请求
3. 一次性调用 Python ephemeris（瑞士星历 DE431），获取所有时刻的行星黄经/方位
4. 逐切片处理 _processTimeSlice():
   Step 2 → 日干克方/生方剔除，确定吉山
   Step 3 → 年月日吊替
   Step 4 → 凶方计算（XiongFangCalculator）
   Step 5-6 → 太阳盘面度数 → 候选 4 度（0°/120°/180°/240° 三合）
   Step 7 → 剔除候选度中落在凶方区间的
   Step 8 → 遍历七曜，匹配目标山位，输出结果
5. 返回所有命中的 ZejiResult 列表
```

### 2.2 真太阳时转换

每个时间切片在两条路径上都会调用 `toTrueSolarTime()`：

- **批量 JD 路径**：`toTrueSolarTime(slices[si], longitude)` → `Solar.fromYmdHms()` → `getJulianDay() - 8h` → `jdUt` 发给 Python 星历
- **逐片八字路径**：`toTrueSolarTime(slices[si], longitude)` → `Lunar.fromSolar()` → 四柱干支

真太阳时 = 钟表时 + 经度偏移（(lon-120)×4 分钟）+ 均时差（Spencer 公式，约 ±15 分钟）

### 2.3 关键方法

| 方法 | 说明 |
|---|---|
| `calculate()` | 主入口，构建切片→批量星历→逐片筛选→返回结果 |
| `toChartDeg(eclDeg)` | 黄道经度→罗盘盘面度数：`(315 - eclDeg) % 360` |
| `_processTimeSlice(dt, planetResult)` | 单个时间片的完整择吉判断 |
| `_runDiaoti(ganzhi, isYangDun)` | 干支入中宫吊替，返回 9 宫干支 |
| `_computeZiBaiGrid(center, isShun)` | 紫白九星排盘 |
| `_isDayYangDun(lunar, solar)` | 冬至→夏至 = 阳遁（顺飞），否则阴遁 |

---

## 三、ZejiResult 数据结构

```dart
class ZejiResult {
  DateTime time;           // 真太阳时
  DateTime? clockTime;     // 原始钟表时（用于显示对比）
  double degree;           // 目标盘面度数
  String mountain;         // 目标二十四山名
  List<String> matchedStars;  // 命中的吉星列表
  String direction;        // '黄道静盘' 或 '地平动盘'
  
  // 四柱
  String yearGanzhi, monthGanzhi, dayGanzhi, hourGanzhi;
  int lunarMonth;          // 农历月
  
  // 吊替结果（9宫）
  List<String> yearDiaotiGanzhi;
  List<String> monthDiaotiGanzhi;
  List<String> dayDiaotiGanzhi;
  
  // 星体数据
  Map<String, double> planetLongitudes;   // 七曜原始黄经
  Map<String, double> planetAzimuths;     // 七曜地平方位
  
  int level = 1;           // 星神分级 1-6（由 UI 层计算）
  bool hasTianYueDe = false;  // 月/日吊替中有天德/月德
}
```

---

## 四、UI 层 `_ZeJiPageState`

### 4.1 结果处理流程

```
计算结果 List<ZejiResult>
  │
  ├─ _computeLevel(r)    ← 为每条结果计算 1-6 级
  ├─ _matchesCategory(r) ← 按星神分类过滤
  └─ sort by level desc  ← 按级别降序排列
```

### 4.2 分级逻辑 `_computeLevel()`

| 级别 | 条件 |
|---|---|
| 1 | 仅年吊替干支匹配年命组星神 |
| 2 | 仅月吊替干支匹配年命组星神 |
| 3 | 年月吊替干支都匹配年命组星神 |
| 4 | 3级 + 日柱干支匹配星神 |
| 5 | 3级 + 日柱和时柱都匹配星神 |
| 6 | 5级 + 日吊替有星神 + 月/日吊替中有天德或月德落目标方位 |

3-5 级额外检测：月/日吊替中是否有天德/月德，有则标记 `hasTianYueDe=true` 并在卡片中显示。

### 4.3 星神分类过滤

分类名来自神煞 JSON 数据，典型分类：
- 催官仕进类 / 催财旺富类 / 旺丁添福类 …

过滤逻辑：结果的星神列表中包含分类名对应的星神，才保留。

### 4.4 关键方法

| 方法 | 说明 |
|---|---|
| `_applyRankAndFilter()` | 对结果分级、分类过滤、排序 |
| `_computeLevel(r)` | 计算单条结果的 1-6 级 |
| `_matchesCategory(r)` | 判断结果的星神是否命中当前分类 |
| `_buildResultCard(r)` | 列表卡片：级别徽章、时间、方位、吉星 |
| `_showDetail(r)` | 打开详情页 |
| `_buildDiaotiGrid()` | 展示 9 宫吊替布局 |
| `_buildStarsAtDegree()` | 展示目标方位附近的七曜天体 |
| `_buildYueTianDeBadges()` | 展示天德/月德命中标记（红/橙色标签） |
| `_buildXingshenInfo()` | 展示星神详情表格 |

---

## 五、凶方计算 `XiongFangCalculator`

### 5.1 输入

```dart
calculate(
  yearZhi,            // 年柱地支
  yearGanzhi,         // 年柱干支（用于戊己都天煞和戊子煞）
  yearDiaotiGanzhi,   // 年吊替 9 宫干支
  monthDiaotiGanzhi,  // 月吊替 9 宫干支
  yearZiBai,          // 年紫白 9 宫
  monthZiBai,         // 月紫白 9 宫
  dayZiBai,           // 日紫白 9 宫
  nianMingList,       // 年命组列表 [{gan, zhi}, ...]
)
```

### 5.2 凶方来源（按计算顺序）

| 序号 | 凶方名称 | 来源 |
|---|---|---|
| 1 | 太岁 | 年柱地支 → 二十四山 |
| 2 | 年破 | 年柱地支对冲 → 二十四山 |
| 3 | 天官符 | 年柱地支 → 二十四山 |
| 4 | 地官符 | 年柱地支 → 二十四山 |
| 5 | 戊己都天煞 | 年干查表 → 二十四山 |
| 6 | 年吊替落宫 | 年吊替中地支=太岁/年破/天官符/地官符 → 宫位 |
| 7 | 月吊替落宫 | 同上，月吊替版本 |
| 8 | 紫白五黄 | 年/月/日紫白中值为 5 的宫位 |
| 9 | 月丙丁独火 | 月吊替中天干为丙/丁的宫位 |
| 10 | 年丙丁独火 | 年吊替中天干为丙/丁的宫位 |
| 11 | 月戊己都天 | 月吊替中天干为戊/己的宫位 |
| 12 | 戊子煞 | 五虎遁法求戊子所落宫位 |
| 13 | 重游煞 | 戊子煞的对宫（差 4 位） |
| 14 | 年命相冲 | 吊替干支与年命组地支相冲的宫位 |

所有凶方最终合并去重，输出连续的度数区间，用于 Step7 剔除候选方位。

---

## 六、关键常量

### 6.1 宫位映射

```
九宫 → 八卦 → 二十四山
 1坎 → 北 → 壬子癸
 2坤 → 西南 → 未坤申
 3震 → 东 → 甲卯乙
 4巽 → 东南 → 辰巽巳
 5中 → （无山）
 6乾 → 西北 → 戌乾亥
 7兑 → 西 → 庚酉辛
 8艮 → 东北 → 丑艮寅
 9离 → 南 → 丙午丁
```

### 6.2 二十四山度数（子山正中 = 0°，顺时针）

```
子(0°) 癸(15°) 丑(30°) 艮(45°) 寅(60°) 甲(75°)
卯(90°) 乙(105°) 辰(120°) 巽(135°) 巳(150°) 丙(165°)
午(180°) 丁(195°) 未(210°) 坤(225°) 申(240°) 庚(255°)
酉(270°) 辛(285°) 戌(300°) 乾(315°) 亥(330°) 壬(345°)
```

### 6.3 五行生克

- 相生：木→火→土→金→水→木
- 相克：木→土→水→火→金→木
- `wuXingBornBy`：key 被谁生（如 '木': '水'）
- `wuXingOvercome`：key 克谁（如 '木': '土'）

### 6.4 黄道→盘面转换

`toChartDeg(eclDeg) = (315° - eclDeg) % 360°`

黄道白羊座 0° → 盘面 315°（乾山/戌山交界）

---

## 七、数据流示意

```
时钟时间 + 经度
    │
    ▼ toTrueSolarTime()
真太阳时 DateTime
    │
    ├──→ Solar → Lunar → 四柱 (年/月/日/时干支)
    │                        │
    │                        ├──→ 吊替 (年月日)
    │                        ├──→ 紫白九星 (年月日)
    │                        └──→ 日干→吉山筛选 (克方+生方剔除)
    │
    └──→ Solar → jdUt → Python Swiss Ephemeris
                              │
                              ├──→ 七曜黄经 (longitudes)
                              └──→ 七曜方位 (azimuths)
                                       │
                                       ▼
                               黄经 → toChartDeg() → 盘面度数
                               方位 → 直接映射 → 盘面度数
                                       │
                                       ▼
                               太阳盘面 → 候选4度
                               凶方区间 → 剔除
                               剩余度数 → 匹配天体
                                       │
                                       ▼
                                  ZejiResult
```
