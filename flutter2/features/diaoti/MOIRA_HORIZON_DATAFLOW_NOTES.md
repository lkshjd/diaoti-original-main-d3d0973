# Moira 地平动盘星宿数据链路梳理（以原版 Java 为准）

## 目的
梳理原版 Moira Java 中“地平动盘星宿数据如何从天文计算走到盘面显示”，并对照当前桌面端实现，找出为什么源码上看公式不同、但实际盘面对照时桌面端原方案反而更接近原版显示。

---

## 一、原版 Moira Java 的地平动盘数据链路

关键文件：

- `E:\Program_Project\flutter_star\org\athomeprojects\base\ChartData.java`
- `E:\Program_Project\flutter_star\org\athomeprojects\base\Calculate.java`

### 1. 先算黄道位置

在 `ChartData.java` 的主计算流程中：

- 先 `cal.computeHouses(cusps)`
- 再分别计算：
  - `sign_pos[SUN] = computePlanet(SUN)`
  - `sign_pos[MOON] = computePlanet(MOON)`
  - 其他星体同理

也就是说，地平动盘不是直接独立算出来，而是：

**先有黄道经度 `sign_pos[]`，再派生地平方位 `sign_azimuth[]`。**

### 2. 再算地平方位角

`ChartData.java`

- `sign_azimuth[SUN] = computeAzimuth(SUN, sign_pos, cusps);`
- `sign_azimuth[MOON] = computeAzimuth(MOON, sign_pos, cusps);`

内部走到：

- `computeAzimuth(int planet_no, double[] sign_pos, double[] cusps)`
- 再到：
- `computeAzimuth(double sign_pos, double[] cusps, boolean quick)`

这里非常关键：

```java
double pos = cal.computeAzimuth(true_north ? 0.0 : magnetic_shift);
if (quick)
    return cal.computeAzimuth(true_north ? 0.0 : magnetic_shift, sign_pos, cusps);
else
    return pos;
```

也就是说原版有两条链：

1. **普通地平方位链**
   - `cal.computeAzimuth(magnetic_shift)`
2. **quick azimuth 链**
   - `cal.computeAzimuth(magnetic_shift, sign_pos, cusps)`

### 3. `Calculate.java` 里的两种 azimuth

#### 3.1 普通链

```java
eph.swe_azalt(...)
azimuth[0] = City.normalizeDegree(135.0 - azimuth[0] + magnetic_shift);
```

这是真正的天文地平方位角换算。

#### 3.2 quick 链

```java
computeAzimuth(magnetic_shift);
...
degree = 30.0 * ratio + 180.0 + (i - 1) * 30.0 + magnetic_shift;
return City.normalizeDegree(degree);
```

这条链不是直接返回 `swe_azalt` 的角，而是：

- 先借 `computeAzimuth(magnetic_shift)` 拿高度等辅助量
- 再结合 `cusps`
- 将黄道位置投影到 house-based 的 30° 分段盘面角度

这说明：

## 原版 Moira 的“地平动盘显示”不一定总是直接显示 `135 - azimuth[0]`

而是要看当前是否走了 **quick azimuth / cusps 投影链**。

---

## 二、原版数据到盘面显示的关键事实

### 事实 1
原版最终用于显示的地平动盘数组是：

- `sign_azimuth[]`

而不是 `Calculate.computeAzimuth()` 的单次原始返回值本身。

### 事实 2
`sign_azimuth[]` 的来源分两种：

- 普通天文地平方位
- quick azimuth（经 cusps 二次映射）

### 事实 3
所以只拿 `Calculate.java` 里的：

```java
135 - azimuth[0] + magnetic_shift
```

去硬对当前 Flutter 盘面显示，可能会误判。

因为：

**原版最终显示角度，可能已经过了 cusps / quick 映射。**

---

## 三、当前 dart4 桌面端天星择日页的链路

关键文件：

- `E:\Program_Project\Addtwo\flutter2\features\diaoti\lib\moira\main.dart`
- `E:\Program_Project\Addtwo\flutter2\features\diaoti\lib\services\python_ephemeris.dart`
- `E:\Program_Project\Addtwo\flutter2\apps\addtwo\python\compute_chart.py`
- `E:\Program_Project\Addtwo\flutter2\features\diaoti\lib\moira\renderer\chart_painter.dart`

### 1. 页面取数

`main.dart` 中：

- `_data.computeChart()` 只负责时间/区位/JD 等准备
- 真正星体数据来自：
  - `PythonEphemeris.computeBatch(...)`
- 返回后：
  - `_applyMoiraPlanetResult(results.first)`

### 2. 数据写入

写入的是：

- `_data.planetLongitudes[i] = r.longitudes[i]`
- `_data.planetAzimuths[i] = r.azimuths[i]`
- `_data.houseCusps[i] = r.houses[i - 1]`
- `_data.ascendant = r.ascendant`
- `_data.mc = r.mc`

### 3. 盘面显示

`chart_painter.dart` 中地平动盘直接使用：

```dart
double azDeg = data.planetAzimuths[i];
double aRad = (azDeg + 90) * math.pi / 180.0;
```

也就是：

## 当前 Flutter 地平动盘直接画的是 `planetAzimuths[]`

没有再做一次 Java `quick azimuth` 那种基于 cusps 的二次投影。

---

## 四、为什么源码看起来手机端公式更像 Java，但你实测电脑端原本更接近 Moira

原因在于对比对象不同：

### 如果只对比 `Calculate.computeAzimuth(magnetic_shift)`

那么 Java 原始公式更像：

- `135 - azimuth[0] + magnetic_shift`

这和安卓 native 当前实现一致。

### 但如果对比“原版最终盘面上显示出来的地平动盘位置”

则原版可能走的是：

- `quick azimuth`
- `cusps` 二次映射

此时最终显示角就不再等于单纯的 `135 - azimuth[0]`。

而当前 Flutter 桌面端虽然 `compute_chart.py` 用的是：

- `az + 180 + mag_shift`

但它最终直接喂给 `chart_painter.dart`，没有再做 quick/cusps 投影。

所以可能恰好在你人工对照的盘面显示上，更接近原版最终视觉结果。

---

## 五、当前电脑端与原版的真正差异点

### 1. 当前电脑端没有实现 Java 的 quick azimuth 分支

原版：

- `computeAzimuth(magnetic_shift, sign_pos, cusps)`

当前 Flutter：

- 没有这一步
- 只是把 Python 返回的 `planetAzimuths[]` 直接画出来

### 2. 因此，不能只改 `compute_chart.py` 单个方位角公式

如果只把：

- `az + 180 + mag_shift`

改成：

- `135 - az + mag_shift`

但仍然不补 quick/cusps 投影链，

那最终画面可能反而**更远离原版盘面显示**。

### 3. 当前电脑端“原本更像原版显示”，更可能是：

- `Python` 返回值
- `Flutter 直接绘图方式`
- `原版最终 quick azimuth 结果`

这三者在盘面上形成了某种“显示层近似对齐”

而不是因为电脑端底层公式真的和 Java 原始天文换算一致。

---

## 六、当前结论

### 结论 1
原版 Moira 的地平动盘显示链路，**不是单一公式**，而是：

- 黄道位置 `sign_pos`
- houses / cusps
- `computeAzimuth(...)`
- 可能再走 quick azimuth 投影
- 最终进入 `sign_azimuth[]`
- 再被盘面绘制

### 结论 2
当前 dart4 桌面端：

- 只实现了“返回一组 azimuth 然后直接画”
- **没有完整实现 Java 的 quick azimuth / cusps 再投影**

### 结论 3
因此，“电脑端源码公式看起来不像 Java，但盘面对照却更像 Moira”是有可能成立的。

根因是：

## 当前对比的是“原版最终显示效果”，而不是“Java 中间层单步公式”。

---

## 七、后续修复原则

如果要真正“以 Moira 为标准修复不一样的”：

1. **不能只改单个 azimuth 公式**
2. 必须先确认原版当前页面/模式下是否使用 quick azimuth
3. 然后在 Flutter 端补齐：
   - house cusp
   - quick azimuth 映射
   - 最终显示层逻辑

否则只改底层公式，很容易把原本肉眼对得上的盘面改坏。

