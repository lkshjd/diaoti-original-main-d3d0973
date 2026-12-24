# 电脑端 Python 星历脚本说明

本文档说明当前电脑端排盘脚本：

- 脚本路径：`E:\Program_Project\Addtwo\flutter2\apps\addtwo\python\compute_chart.py`

它的作用是：

- 桌面端由 Dart 启动 Python 进程
- Python 调用 `pyswisseph`
- 返回天星择日页面所需的黄道静盘、地平动盘、宫位数据

---

## 一、脚本总体职责

`compute_chart.py` 是桌面端的星历桥接脚本，主要负责：

1. 从标准输入读取 JSON 参数
2. 调用 Swiss Ephemeris 计算星体数据
3. 整理成 Dart 侧需要的结果结构
4. 以 JSON 输出到标准输出

当前支持两种输入形式：

- **单条请求**
- **批量请求**

---

## 二、脚本中的方法列表与用途

## 1. `normalize(d)`

作用：

- 把任意角度归一化到 `0 ~ 360` 范围

用途：

- 所有经度、方位角、宫位角度在输出前都会走这个方法

---

## 2. `sanitize(obj)`

作用：

- 递归清洗输出对象中的非法浮点值
- 如果遇到 `NaN` 或 `Inf`，转成 `None`

用途：

- 防止最终输出 JSON 时出现 Dart 无法正常处理的非法数值

---

## 3. `compute_planet(jd_ut, swe_id)`

作用：

- 调用 `swe.calc_ut(...)`
- 计算普通星体的黄道数据

返回：

- `lon`：黄经
- `lat`：黄纬
- `speed_lon`：黄经速度

当前用于：

- 日、月、水、金、火、木、土

---

## 4. `compute_true_node(jd_ut)`

作用：

- 调用 `SE_TRUE_NODE`
- 计算真交点

返回：

- 真交点黄经
- 真交点速度

当前用途：

- 用来生成罗睺 / 计都

说明：

- 当前脚本里：
  - `7` 号位输出为 `真交点 + 180°`
  - `8` 号位输出为 `真交点本身`
- 这是当前 Dart 侧使用的约定

---

## 5. `compute_bo(jd_ut)`

作用：

- 调用 `SE_MEAN_APOG`
- 计算孛（平均月球远地点 / Lilith）

返回：

- `lon`：黄经
- `lat`：黄纬
- `dist`：距离
- `speed_lon`：黄经速度

说明：

- 这里不是只取黄经
- 当前脚本会把孛的真实 `lat/dist` 一并拿出来
- 后续地平动盘方位计算也会用到

---

## 6. `compute_qi(jd_ut)`

作用：

- 计算气

实现方式：

- 不是 Swiss Ephemeris 原生天体
- 是按项目内固定参数做线性推进：
  - `QI_BASE_JD`
  - `QI_BASE_DEG`
  - `QI_SPEED`

用途：

- 生成第 `10` 号星体“气”的黄经

---

## 7. `compute_azimuth(ecl_lon, ecl_lat, dist, jd_ut, obs_lon, obs_lat, mag_shift)`

作用：

- 把黄道坐标转换成地平动盘使用的方位角

内部做法：

1. 组织观察者地理位置
2. 组织天体黄道输入
3. 调用 `swe.azalt(..., swe.ECL2HOR, ...)`
4. 将 Swiss Ephemeris 的方位角制式转换为当前程序使用的罗盘角度

说明：

- 当前脚本注释中写明：
  - Swiss Ephemeris 方位角：`0=South, +Westward`
  - 当前程序方位角：`0=North, 90=East, 180=South, 270=West`
- 当前换算公式是：

`compass_az = swiss_az + 180 + mag_shift`

另外还有两个保护动作：

- 黄纬会先限制到 `-89.999 ~ 89.999`
- 距离至少钳到 `0.001`

用途：

- 给地平动盘生成每颗星的方位角

---

## 8. `_local_sidereal_time(jd_ut, lon)`

作用：

- 根据儒略日和经度计算地方恒星时

说明：

- 当前脚本里这个方法**目前没有被主流程使用**
- 它是历史保留的辅助函数

---

## 9. `compute(jd_ut, obs_lat, obs_lon, mag_shift, ayanamsha=0.0)`

作用：

- 这是脚本的**核心总入口**
- 负责一次完整排盘计算

输入：

- `jd_ut`：UT 儒略日
- `obs_lat`：观测地纬度
- `obs_lon`：观测地经度
- `mag_shift`：磁偏角修正
- `ayanamsha`：岁差修正值

内部流程：

1. 初始化结果数组
2. 调用 `swe.houses(..., b'R')`
   - 计算宫位
   - 计算 `ascendant`
   - 计算 `mc`
3. 逐个计算七政
4. 计算罗睺、计都
5. 计算孛
6. 计算气
7. 对每颗星补地平动盘方位角
8. 汇总为字典返回

输出字段：

- `longitudes`
- `latitudes`
- `speeds`
- `azimuths`
- `ascendant`
- `mc`
- `houses`

说明：

- 当前宫位系统是**写死的 `R`**
- 即 **Regiomontanus**

---

## 三、脚本主程序部分

脚本底部是：

- `if __name__ == '__main__':`

它负责：

1. 从 stdin 读取原始 JSON
2. 判断是单条还是批量
3. 调用 `compute(...)`
4. 对结果做 `sanitize(...)`
5. 输出 JSON

### 批量模式

输入格式：

```json
[
  {
    "jd_ut": 2461213.1,
    "lat": 39.9,
    "lon": 116.4,
    "mag_shift": 0.0,
    "ayanamsha": 0.0
  }
]
```

### 单条模式

输入格式：

```json
{
  "jd_ut": 2461213.1,
  "lat": 39.9,
  "lon": 116.4,
  "mag_shift": 0.0,
  "ayanamsha": 0.0
}
```

---

## 四、当前脚本在电脑端的实际地位

当前桌面端链路大致是：

1. Flutter / Dart 页面准备时间、地点、JD UT
2. `PythonEphemeris` 启动 Python
3. Python 运行 `compute_chart.py`
4. Python 输出 JSON
5. Dart 解析为 `MoiraPlanetResult`
6. 天星择日页面显示黄道静盘、地平动盘、宫位

---

## 五、当前要点总结

当前这个脚本里，真正重要的方法就是：

- `normalize`
- `sanitize`
- `compute_planet`
- `compute_true_node`
- `compute_bo`
- `compute_qi`
- `compute_azimuth`
- `compute`

其中：

- **`compute` 是总入口**
- **`compute_azimuth` 负责地平动盘**
- **`compute_bo` 专门负责孛**
- **`compute_qi` 专门负责气**
- **宫位系统当前固定为 `Regiomontanus (R)`**

当前未实际参与主流程的方法：

- `_local_sidereal_time`

