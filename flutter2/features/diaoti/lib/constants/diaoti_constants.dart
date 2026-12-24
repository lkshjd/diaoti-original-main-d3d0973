/// 应用级常量定义
/// 
/// 集中管理所有魔法值，包括：
/// - 颜色值
/// - 布局尺寸
/// - 字符串标签
/// - 枚举映射

import 'package:flutter/material.dart';
import 'package:suiyi_ui/suiyi_ui.dart';

// ============================================================================
// 颜色常量
// ============================================================================

/// 神煞类型颜色
class ShenshaColors {
  ShenshaColors._();

  static Color yearOf(SuiyiPalette p) => p.ochre;
  static Color monthOf(SuiyiPalette p) => p.gold;
  static Color dayOf(SuiyiPalette p) => p.favorable;
  static Color defaultOf(SuiyiPalette p) => p.violet;
}

/// 遁法颜色
class DunColors {
  DunColors._();

  static Color yangOf(SuiyiPalette p) => p.ochre;
  static Color yinOf(SuiyiPalette p) => p.water;
}

// ============================================================================
// 尺寸常量
// ============================================================================

/// 通用间距
class Spacing {
  Spacing._();

  static const double mobile = 16.0;
  static const double tablet = 20.0;
  static const double desktop = 24.0;
  static const double small = 10.0;
  static const double large = 20.0;
}

/// 圆角
class Radii {
  Radii._();

  static const double small = 4.0;
  static const double medium = 8.0;
  static const double large = 12.0;
}

/// 字体大小
class FontSizes {
  FontSizes._();

  static const double small = 12.0;
  static const double medium = 14.0;
  static const double large = 16.0;
  static const double title = 18.0;
  static const double header = 20.0;
}

// ============================================================================
// 字符串常量
// ============================================================================

/// 导航标签
class NavLabels {
  NavLabels._();

  static const String diaoti = '吊替';
  static const String time = '神煞';
  static const String reverseCalc = '逆推';
  static const String tianxing = '天星';
  static const String wuzhudu = '五主度';
  static const String sanqi = '三奇';
}

/// 遁法选项
class DunOptions {
  DunOptions._();

  static const String yangDun = '阳遁';
  static const String yinDun = '阴遁';
  static const List<String> all = [yangDun, yinDun];
}

/// 页面标题
class PageTitles {
  PageTitles._();

  static const String diaoti = '吊替';
  static const String tianxing = '天星';
  static const String wuzhudu = '五主度';
  static const String sanqi = '三奇推算';
  static const String jiaziTable = '六十甲子对照表';
  static const String nianmingGroupManager = '常用年命组管理';
}

/// 功能按钮文本
class ButtonLabels {
  ButtonLabels._();

  static const String generate = '生成九宫格';
  static const String addNianming = '添加年命';
  static const String removeNianming = '删除此年命';
  static const String yongshen = '用神';
  static const String createGroup = '新建';
  static const String deleteGroup = '删除';
  static const String save = '保存';
  static const String cancel = '取消';
  static const String close = '关闭';
  static const String selectAll = '全选';
  static const String invertSelect = '反选';
  static const String currentTime = '使用当前时间';
  static const String viewTable = '查看六十甲子对照表';
  static const String rearrange = '再次轮排';
  static const String xingshenInfo = '星神信息';
  static const String confirm = '确定';
}

/// 输入标签
class InputLabels {
  InputLabels._();

  static const String dun = '阴阳遁';
  static const String shiGan = '十干';
  static const String shiErZhi = '十二支';
  static const String zaNum = '匝数';
  static const String nianmingGan = '年命十干';
  static const String nianmingZhi = '年命十二支';
  static const String groupName = '年命组名称';
  static const String nianmingList = '年命列表';
  static const String selectTime = '选择时间';
  static const String year = '年';
  static const String month = '月';
  static const String day = '日';
  static const String hour = '时';
  static const String minute = '分';
  static const String second = '秒';
}

/// 占位文本
class PlaceholderText {
  PlaceholderText._();

  static const String noGroup = '暂无年命组';
  static const String noGroupHint = '请先在设置中添加';
  static const String selectNianming = '请在上方选择一个年命以查看详细信息';
  static const String noTianxingInfo = '未找到对应的天星化曜信息';
  static const String selectGanzhi = '请选择要处理的干支：';
  static const String noXingshen = '未找到对应的星神信息';
  static const String noOverlap = '没有发现年命天星重叠';
  static const String noNianmingHint = '请至少选择2个年命进行重叠分析';
  static const String noGroupSelected = '暂无年命组，请先在设置中添加';
}

/// 提示文本
class TooltipText {
  TooltipText._();

  static const String enterGroupName = '请输入年命组名称';
  static const String enterAtLeastOne = '请至少添加一个年命';
  static const String invalidNianming = '存在无效的年命，请检查';
  static const String nameAlreadyExists = '年命组名称已存在，请使用其他名称';
  static const String selectTime = '点击选择时间';
  static const String tapToZoom = '点击放大';
  static const String currentSelection = '当前选择';
  static const String nianmingSelect = '年命选择';
  static const String selectGroup = '选择年命组：';
  static const String selectNianming = '选择年命：';
  static const String overlapAnalysis = '年命天星重叠分析';
  static const String nianmingSection = '年命';
  static const String ganzhiInfo = '干支信息';
  static const String dunMethod = '遁法';
  static const String legend = '图例';
  static const String nianGanzhi = '年';
  static const String yueGanzhi = '月';
  static const String riGanzhi = '日';
  static const String shiGanzhi = '时';
  static const String jieqi = '节气';
  static const String nianDun = '年遁';
  static const String yueDun = '月遁';
  static const String riDun = '日遁';
  static const String shiDun = '时遁';
  static const String nianGanzhiHighlight = '年干支（阳遁）';
  static const String yueGanzhiHighlight = '月干支（阳遁）';
  static const String riGanzhiHighlight = '日干支（阴阳遁）';
  static const String nianmingHighlight = '年命高亮';
  static const String xingshenBadge = '星神标记';
  static const String baJieSanqi = '八节三奇';
  static const String yueSanqi = '月三奇';
  static const String taiSui = '太岁';
  static const String mainStars = '主要星曜';
  static const String specialNotes = '特殊说明';
  static const String tianxingInfo = '天星化曜信息';
  static const String overlap = '重叠';
}

/// 对话框文本
class DialogText {
  DialogText._();

  static const String ganzhiOperation = '干支操作';
  static const String newGroup = '新建年命组';
  static const String editGroup = '编辑年命组';
  static const String selectGanzhi = '选择干支';
  static const String xingshenList = '星神列表（左右滑动查看不同年命）';
  static const String ganzhi = '干支';
  static const String overlaping = '年命天星重叠分析';
  static const String noOverlaps = '没有发现重叠的天星信息';
  static const String nianmingCombo = '年命组合';
  static const String overlapStars = '重叠曜星';
}

/// 图例文本
class LegendText {
  LegendText._();

  static const String yiQi = '乙奇';
  static const String bingQi = '丙奇';
  static const String dingQi = '丁奇';
  static const String yueYi = '月乙';
  static const String yueBing = '月丙';
  static const String yueDing = '月丁';
}

/// 神煞类型文本
class ShenshaText {
  ShenshaText._();

  static const String year = '年';
  static const String month = '月';
  static const String day = '日';
}

// ============================================================================
// 数值常量
// ============================================================================

/// 默认值
class Defaults {
  Defaults._();

  static const int zaNum = 1;
  static const int selectedHourZhiIndex = 0;
  static const int lunarMonth = 1;
  static const bool isYangDun = true;
}

/// 数值范围
class Ranges {
  Ranges._();

  static const int minZaNum = 1;
  static const int maxZaNum = 3;
  static const int yearRange = 4000;
  static const int monthRange = 12;
  static const int dayRange = 31;
  static const int hourRange = 24;
  static const int minuteRange = 60;
  static const int secondRange = 60;
}

/// 九宫格
class NineGridConstants {
  NineGridConstants._();

  static const int count = 9;
  static const int crossAxisCount = 3;
}

/// 三奇区间
class SanqiConstants {
  SanqiConstants._();

  static const int yiStart = 1;
  static const int yiEnd = 15;
  static const int bingStart = 16;
  static const int bingEnd = 45;
  static const int dingStart = 46;
  static const int dingEnd = 90;
  static const int totalDays = 90;
}

// ============================================================================
// 映射常量
// ============================================================================

/// 遁法到布尔值的映射
class DunMapping {
  DunMapping._();

  static bool toBool(String dun) => dun == DunOptions.yangDun;
  static String fromBool(bool isYang) => isYang ? DunOptions.yangDun : DunOptions.yinDun;
}

/// 年命索引常量
class NianmingIndex {
  NianmingIndex._();

  static const int diaoti = 0;
  static const int diaotiTime = 1;
  static const int niTui = 2;
  static const int tianxing = 3;
  static const int wuzhudu = 4;
  static const int sanqi = 5;
}

// ============================================================================
// SharedPreferences 键
// ============================================================================

class StorageKeys {
  StorageKeys._();

  static const String nianmingGroups = 'nianMingGroups';
}

// ============================================================================
// JSON 资源路径
// ============================================================================

class AssetPaths {
  AssetPaths._();

  static const String yongshen60 = 'assets/六十用神.json';
  static const String tianxingYongshen = 'assets/天星用神.json';
  static const String ganzhiMapping = 'assets/干支对应.json';
  static const String xingshenCategory = 'assets/星神分类.json';
  static const String yueSanqi = 'assets/月三奇.json';
}

// ============================================================================
// 设计尺寸
// ============================================================================

class DesignSize {
  DesignSize._();

  static const double width = 375.0;
  static const double height = 812.0;
}

// ============================================================================
// 五主度颜色（色弱友好配色）
// ============================================================================

class WuzhuduColors {
  WuzhuduColors._();

  static const Color douzhi = Color(0xFF000000);    // 黑色 - 斗指
  static const Color nianGan = Color(0xFF0000CC);  // 深蓝 - 年干
  static const Color nianZhi = Color(0xFFDD0000);  // 纯红 - 年支
  static const Color riGan = Color(0xFFEEAA00);     // 金黄 - 日干
  static const Color riZhi = Color(0xFF00AA44);    // 绿色 - 日支
  static const Color mingGong = Color(0xFF00796B);  // 深青绿 - 命宫主
}

// ============================================================================
// 三奇颜色
// ============================================================================

class SanqiColors {
  SanqiColors._();

  static Color yiOf(SuiyiPalette p) => p.favorable;
  static Color bingOf(SuiyiPalette p) => p.ochre;
  static Color dingOf(SuiyiPalette p) => p.adverse;
  static Color yueYiOf(SuiyiPalette p) => p.jade;
  static Color yueBingOf(SuiyiPalette p) => p.violet;
  static Color yueDingOf(SuiyiPalette p) => p.indigo;
}

// ============================================================================
// 年命组输入模式
// ============================================================================

/// 年命组输入模式
enum NianMingGroupInputMode {
  manual,  // 手动选择模式（原有）
  time,    // 时间输入模式（新增）
}

/// 年命组输入模式相关常量
class NianMingGroupInputConstants {
  NianMingGroupInputConstants._();

  static const String manualMode = '手动选择';
  static const String timeMode = '时间输入';
  static const String selectTimeHint = '点击选择出生时间';
  static const String birthTime = '出生时间';
  static const String nianZhu = '年柱';
  static const String riZhu = '日柱';
  static const String mingGong = '命宫';
  static const String baziPreview = '四柱预览';
  static const String lunarMonth = '农历月';
  static const String timeZhi = '时辰';
}
