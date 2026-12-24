/// 择吉页面 - 吉时吉方计算
library zeji_page;

import 'package:suiyi_ui/suiyi_ui.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, rootBundle;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:lunar/lunar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/diaoti_constants.dart';
import 'features/zeji/zeji_badges.dart';
import 'features/zeji/ba_zhai_gui_cang.dart';
import 'features/zeji/zeji_filter.dart';
import 'features/zeji/zeji_target_logic.dart';
import 'services/nianming_group_manager.dart';
import 'services/tianxing_service.dart';
import 'services/yongshen_service.dart';
import 'models/shen_json_model.dart';
import 'models/nianming_group_model.dart';
import 'utils/zeji_calculator.dart';
import 'utils/diaoti_utils.dart';
import 'utils/xiong_fang_calculator.dart';
import 'utils/twentyfour_mountains.dart';
import 'utils/xingshen_display_utils.dart';
import 'services/wuzhudu_service.dart';
import 'pages/nianming_group_manager_page.dart';
import 'widgets/nianming_group_selector.dart';
import 'widgets/wheel_date_time_picker.dart';
import 'moira/core/cities.dart';

/// 洛书显示位置: palace → GridView 位置 (与 _lbl 顺序一致)
const Map<int, int> _palaceToDisplay = {
  4: 0,
  9: 1,
  2: 2,
  3: 3,
  5: 4,
  7: 5,
  8: 6,
  1: 7,
  6: 8,
};

class ZeJiPage extends StatefulWidget {
  const ZeJiPage({super.key});
  @override
  State<ZeJiPage> createState() => _ZeJiPageState();
}

class _ZeJiPageState extends State<ZeJiPage> {
  static const String _luMaCategory = '禄/马';
  static const String _peachBlossomCategory = '桃花生子';
  static const String _peachCategory = '桃花';
  static const String _hongLuanCategory = '红鸾';
  static const String _tianXiCategory = '天喜';
  static const String _healingCategory = '修方却病';
  final NianMingGroupManager _manager = NianMingGroupManager();
  DateTime _startDate = DateTime.now();
  DateTime _endDate = DateTime.now().add(const Duration(days: 7));
  String _prov = '直辖市';
  String _city = '北京';
  double _lon = 116.40, _lat = 39.90;
  List<Map<String, String>> _nianMingList = [];
  String _selectedGroupName = '';
  NianMingGroup? _selectedGroup;
  Map<String, dynamic>? _tianXingData;
  ShenJsonModel? _yongShenModel;
  List<ZejiResult> _results = [];
  List<ZejiResult> _filteredResults = [];
  Map<String, int> _categoryCounts = const {};
  bool _isComputing = false;
  String _progress = '';
  double _progressFraction = 0.0;
  static final _provinces = provinceList.toList();

  // ---- 星神分类 ----
  Map<String, dynamic> _categoryData = {};
  List<String> _categoryNames = [];
  Map<String, dynamic>? _wuzhuduMapping;
  String _selectedCategory = '全部';
  int _selectedZaNum = 1;
  int _categoryThreshold = 3; // 分类过滤最低命中同类星神数
  bool _enableOverflowLevelLimit = false;
  int _overflowCountThreshold = 100;
  int _overflowMinimumLevel = 3;
  bool _debugEnabled = false; // 调试输出开关
  bool _categoryNoMatch = false; // 分类过滤结果为空时显示全部
  bool _onlyShowWuZhuDuMatch = false; // 仅显示命中五主度
  bool _wuZhuDuUseMountainMode = false; // false=精确度数, true=坐山
  bool _enableTaiSui = true;
  bool _enableNianPo = true;
  bool _enableTianGuanFu = true;
  bool _enableDiGuanFu = true;
  bool _enableWuJiDuTian = true;
  bool _enableDiaotiTaiSuiNianPo = true;
  bool _enableDiaotiGuanFu = true;
  bool _enableZiBaiWuHuang = true;
  bool _enableMonthBingDing = true;
  bool _enableYearBingDing = true;
  bool _enableMonthWuJiDuTian = true;
  bool _enableWuZiSha = true;
  bool _enableChongYouSha = true;
  bool _enableDiaotiChongNianMing = true;
  bool _enableYinFu = true;
  bool _enableLiShi = false;
  bool _enableTianJinShen = false;
  bool _enableDiJinShen = false;
  bool _enableSanSha = false;
  bool _enableLuoJiSunSameMountain = true;
  bool _enableDayPillarChongNianMing = true;
  bool _enableSiZhuDiZhiChong = true;
  bool _enableSiZhuTianGanChongDay = true;
  bool _enableSiZhuDiZhiXingDay = true;
  Set<String> _luMaEnabledSources = {'月吊替', '日吊替'};
  bool _useTrueLuMa = false;
  Set<String> _peachEnabledSources = {'年吊替', '月吊替', '日吊替', '时吊替'};
  Set<String> _peachYongShenSources = {'年命年柱', '年命日柱', '命宫柱', '择吉年柱'};
  bool _enableHongLuan = false;
  bool _enableTianXi = false;
  Set<String> _hongLuanTianXiEnabledSources = {'年吊替', '月吊替', '日吊替', '时吊替'};
  Set<String> _hongLuanTianXiYongShenSources = {'年命年柱', '年命日柱', '命宫柱', '择吉年柱'};
  Set<String> _healingPillarSources = {'择吉年柱', '择吉月柱', '择吉日柱'};
  bool _healingCompareFullGanzhi = false;
  Set<String> _tianYueDeEnabledSources = {'月吊替', '日吊替', '日柱', '时柱'};
  Set<String> _suiDeEnabledSources = {'年吊替', '月吊替', '日吊替', '日柱', '时柱'};
  bool _enableYinGui = false;
  bool _enableYangGui = false;
  bool _guiRenCompareFullGanzhi = true;
  bool _excludeGuiRenInQianXunPalaces = true;
  Set<String> _guiRenEnabledSources = {'年吊替', '月吊替', '日吊替', '时吊替'};
  bool _enableSanHeJu = false;
  bool _enableZunDiStars = false;
  bool _enableTianXingSanHeOpposite = true;
  String _baZhaiSittingGua = '乾';
  bool _baZhaiUseMingGua = false;
  Set<String> _enabledNianShenSha = {
    '太阳',
    '丧门',
    '太阴',
    '死符',
    '岁破',
    '龙德',
    '白虎',
    '福德',
    '吊客',
    '病符',
  };
  bool _nianShenShaCompareFullGanzhi = false;
  Set<String> _nianShenShaEnabledSources = {'年吊替', '月吊替', '日吊替'};
  Set<String> _selectedGroupWuZhuDuMountains = const <String>{};
  List<double> _selectedGroupWuZhuDuDegrees = const <double>[];
  static const String _prefsKeyCategoryThreshold = 'zeji.categoryThreshold';
  static const String _prefsKeyEnableOverflowLevelLimit =
      'zeji.enableOverflowLevelLimit';
  static const String _prefsKeyOverflowCountThreshold =
      'zeji.overflowCountThreshold';
  static const String _prefsKeyOverflowMinimumLevel =
      'zeji.overflowMinimumLevel';
  static const String _prefsKeyDebugEnabled = 'zeji.debugEnabled';
  static const String _prefsKeyOnlyWuZhuDu = 'zeji.onlyShowWuZhuDuMatch';
  static const String _prefsKeyWuZhuDuUseMountainMode =
      'zeji.wuZhuDuUseMountainMode';
  static const String _prefsKeyEnableTaiSui = 'zeji.enableTaiSui';
  static const String _prefsKeyEnableNianPo = 'zeji.enableNianPo';
  static const String _prefsKeyEnableTianGuanFu = 'zeji.enableTianGuanFu';
  static const String _prefsKeyEnableDiGuanFu = 'zeji.enableDiGuanFu';
  static const String _prefsKeyEnableWuJiDuTian = 'zeji.enableWuJiDuTian';
  static const String _prefsKeyEnableDiaotiTaiSuiGroup =
      'zeji.enableDiaotiTaiSuiGroup';
  static const String _prefsKeyEnableDiaotiTaiSuiNianPo =
      'zeji.enableDiaotiTaiSuiNianPo';
  static const String _prefsKeyEnableDiaotiGuanFu = 'zeji.enableDiaotiGuanFu';
  static const String _prefsKeyEnableZiBaiWuHuang = 'zeji.enableZiBaiWuHuang';
  static const String _prefsKeyEnableMonthBingDing = 'zeji.enableMonthBingDing';
  static const String _prefsKeyEnableYearBingDing = 'zeji.enableYearBingDing';
  static const String _prefsKeyEnableMonthWuJiDuTian =
      'zeji.enableMonthWuJiDuTian';
  static const String _prefsKeyEnableWuZiSha = 'zeji.enableWuZiSha';
  static const String _prefsKeyEnableChongYouSha = 'zeji.enableChongYouSha';
  static const String _prefsKeyEnableDiaotiChongNianMing =
      'zeji.enableDiaotiChongNianMing';
  static const String _prefsKeyEnableYinFu = 'zeji.enableYinFu';
  static const String _prefsKeyEnableLiShi = 'zeji.enableLiShi';
  static const String _prefsKeyEnableTianJinShen = 'zeji.enableTianJinShen';
  static const String _prefsKeyEnableDiJinShen = 'zeji.enableDiJinShen';
  static const String _prefsKeyEnableSanSha = 'zeji.enableSanSha';
  static const String _prefsKeyEnableLuoJiSunSameMountain =
      'zeji.enableLuoJiSunSameMountain';
  static const String _prefsKeyEnableDayPillarChongNianMing =
      'zeji.enableDayPillarChongNianMing';
  static const String _prefsKeyEnableSiZhuDiZhiChong =
      'zeji.enableSiZhuDiZhiChong';
  static const String _prefsKeyEnableSiZhuTianGanChongDay =
      'zeji.enableSiZhuTianGanChongDay';
  static const String _prefsKeyEnableSiZhuDiZhiXingDay =
      'zeji.enableSiZhuDiZhiXingDay';
  static const String _prefsKeyLuMaSources = 'zeji.luMaSources';
  static const String _prefsKeyUseTrueLuMa = 'zeji.useTrueLuMa';
  static const String _prefsKeyPeachSources = 'zeji.peachSources';
  static const String _prefsKeyPeachYongShenSources =
      'zeji.peachYongShenSources';
  static const String _prefsKeyEnableHongLuan = 'zeji.enableHongLuan';
  static const String _prefsKeyEnableTianXi = 'zeji.enableTianXi';
  static const String _prefsKeyHongLuanTianXiSources =
      'zeji.hongLuanTianXiSources';
  static const String _prefsKeyHongLuanTianXiYongShenSources =
      'zeji.hongLuanTianXiYongShenSources';
  static const String _prefsKeyHealingPillarSources =
      'zeji.healingPillarSources';
  static const String _prefsKeyHealingCompareFullGanzhi =
      'zeji.healingCompareFullGanzhi';
  static const String _prefsKeyTianYueDeSources = 'zeji.tianYueDeSources';
  static const String _prefsKeySuiDeSources = 'zeji.suiDeSources';
  static const String _prefsKeyEnableYinGui = 'zeji.enableYinGui';
  static const String _prefsKeyEnableYangGui = 'zeji.enableYangGui';
  static const String _prefsKeyGuiRenCompareFullGanzhi =
      'zeji.guiRenCompareFullGanzhi';
  static const String _prefsKeyGuiRenSources = 'zeji.guiRenSources';
  static const String _prefsKeyExcludeGuiRenInQianXunPalaces =
      'zeji.excludeGuiRenInQianXunPalaces';
  static const String _prefsKeyEnabledNianShenSha = 'zeji.enabledNianShenSha';
  static const String _prefsKeyNianShenShaCompareFullGanzhi =
      'zeji.nianShenShaCompareFullGanzhi';
  static const String _prefsKeyNianShenShaSources = 'zeji.nianShenShaSources';
  static const String _prefsKeyEnableSanHeJu = 'zeji.enableSanHeJu';
  static const String _prefsKeyEnableZunDiStars = 'zeji.enableZunDiStars';
  static const String _prefsKeyEnableTianXingSanHeOpposite =
      'zeji.enableTianXingSanHeOpposite';
  static const String _prefsKeyBaZhaiSittingGua = 'zeji.baZhaiSittingGua';
  static const String _prefsKeyBaZhaiUseMingGua = 'zeji.baZhaiUseMingGua';
  static const String _prefsKeyProv = 'zeji.location.prov';
  static const String _prefsKeyCity = 'zeji.location.city';
  static const String _prefsKeyLon = 'zeji.location.lon';
  static const String _prefsKeyLat = 'zeji.location.lat';

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadSettings();
    _manager.addListener(_onManagerChanged);
  }

  @override
  void dispose() {
    _manager.removeListener(_onManagerChanged);
    super.dispose();
  }

  void _onManagerChanged() => setState(() {});

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _categoryThreshold =
          prefs.getInt(_prefsKeyCategoryThreshold) ?? _categoryThreshold;
      _enableOverflowLevelLimit =
          prefs.getBool(_prefsKeyEnableOverflowLevelLimit) ??
          _enableOverflowLevelLimit;
      _overflowCountThreshold =
          prefs.getInt(_prefsKeyOverflowCountThreshold) ??
          _overflowCountThreshold;
      _overflowMinimumLevel =
          prefs.getInt(_prefsKeyOverflowMinimumLevel) ?? _overflowMinimumLevel;
      _debugEnabled = prefs.getBool(_prefsKeyDebugEnabled) ?? _debugEnabled;
      _onlyShowWuZhuDuMatch =
          prefs.getBool(_prefsKeyOnlyWuZhuDu) ?? _onlyShowWuZhuDuMatch;
      _wuZhuDuUseMountainMode =
          prefs.getBool(_prefsKeyWuZhuDuUseMountainMode) ??
          _wuZhuDuUseMountainMode;
      _enableTaiSui = prefs.getBool(_prefsKeyEnableTaiSui) ?? _enableTaiSui;
      _enableNianPo = prefs.getBool(_prefsKeyEnableNianPo) ?? _enableNianPo;
      _enableTianGuanFu =
          prefs.getBool(_prefsKeyEnableTianGuanFu) ?? _enableTianGuanFu;
      _enableDiGuanFu =
          prefs.getBool(_prefsKeyEnableDiGuanFu) ?? _enableDiGuanFu;
      _enableWuJiDuTian =
          prefs.getBool(_prefsKeyEnableWuJiDuTian) ?? _enableWuJiDuTian;
      final legacyDiaotiTaiSuiGroup = prefs.getBool(
        _prefsKeyEnableDiaotiTaiSuiGroup,
      );
      _enableDiaotiTaiSuiNianPo =
          prefs.getBool(_prefsKeyEnableDiaotiTaiSuiNianPo) ??
          legacyDiaotiTaiSuiGroup ??
          _enableDiaotiTaiSuiNianPo;
      _enableDiaotiGuanFu =
          prefs.getBool(_prefsKeyEnableDiaotiGuanFu) ??
          legacyDiaotiTaiSuiGroup ??
          _enableDiaotiGuanFu;
      _enableZiBaiWuHuang =
          prefs.getBool(_prefsKeyEnableZiBaiWuHuang) ?? _enableZiBaiWuHuang;
      _enableMonthBingDing =
          prefs.getBool(_prefsKeyEnableMonthBingDing) ?? _enableMonthBingDing;
      _enableYearBingDing =
          prefs.getBool(_prefsKeyEnableYearBingDing) ?? _enableYearBingDing;
      _enableMonthWuJiDuTian =
          prefs.getBool(_prefsKeyEnableMonthWuJiDuTian) ??
          _enableMonthWuJiDuTian;
      _enableWuZiSha = prefs.getBool(_prefsKeyEnableWuZiSha) ?? _enableWuZiSha;
      _enableChongYouSha =
          prefs.getBool(_prefsKeyEnableChongYouSha) ?? _enableChongYouSha;
      _enableDiaotiChongNianMing =
          prefs.getBool(_prefsKeyEnableDiaotiChongNianMing) ??
          _enableDiaotiChongNianMing;
      _enableYinFu = prefs.getBool(_prefsKeyEnableYinFu) ?? _enableYinFu;
      _enableLiShi = prefs.getBool(_prefsKeyEnableLiShi) ?? _enableLiShi;
      _enableTianJinShen =
          prefs.getBool(_prefsKeyEnableTianJinShen) ?? _enableTianJinShen;
      _enableDiJinShen =
          prefs.getBool(_prefsKeyEnableDiJinShen) ?? _enableDiJinShen;
      _enableSanSha = prefs.getBool(_prefsKeyEnableSanSha) ?? _enableSanSha;
      _enableLuoJiSunSameMountain =
          prefs.getBool(_prefsKeyEnableLuoJiSunSameMountain) ??
          _enableLuoJiSunSameMountain;
      _enableDayPillarChongNianMing =
          prefs.getBool(_prefsKeyEnableDayPillarChongNianMing) ??
          _enableDayPillarChongNianMing;
      _enableSiZhuDiZhiChong =
          prefs.getBool(_prefsKeyEnableSiZhuDiZhiChong) ??
          _enableSiZhuDiZhiChong;
      _enableSiZhuTianGanChongDay =
          prefs.getBool(_prefsKeyEnableSiZhuTianGanChongDay) ??
          _enableSiZhuTianGanChongDay;
      _enableSiZhuDiZhiXingDay =
          prefs.getBool(_prefsKeyEnableSiZhuDiZhiXingDay) ??
          _enableSiZhuDiZhiXingDay;
      _luMaEnabledSources =
          (prefs.getStringList(_prefsKeyLuMaSources) ??
                  _luMaEnabledSources.toList())
              .toSet();
      _useTrueLuMa = prefs.getBool(_prefsKeyUseTrueLuMa) ?? _useTrueLuMa;
      _peachEnabledSources =
          (prefs.getStringList(_prefsKeyPeachSources) ??
                  _peachEnabledSources.toList())
              .toSet();
      _peachYongShenSources =
          (prefs.getStringList(_prefsKeyPeachYongShenSources) ??
                  _peachYongShenSources.toList())
              .toSet();
      _enableHongLuan =
          prefs.getBool(_prefsKeyEnableHongLuan) ?? _enableHongLuan;
      _enableTianXi = prefs.getBool(_prefsKeyEnableTianXi) ?? _enableTianXi;
      _hongLuanTianXiEnabledSources =
          (prefs.getStringList(_prefsKeyHongLuanTianXiSources) ??
                  _hongLuanTianXiEnabledSources.toList())
              .toSet();
      _hongLuanTianXiYongShenSources =
          (prefs.getStringList(_prefsKeyHongLuanTianXiYongShenSources) ??
                  _hongLuanTianXiYongShenSources.toList())
              .toSet();
      _healingPillarSources =
          (prefs.getStringList(_prefsKeyHealingPillarSources) ??
                  _healingPillarSources.toList())
              .toSet();
      _healingCompareFullGanzhi =
          prefs.getBool(_prefsKeyHealingCompareFullGanzhi) ??
          _healingCompareFullGanzhi;
      _tianYueDeEnabledSources =
          (prefs.getStringList(_prefsKeyTianYueDeSources) ??
                  _tianYueDeEnabledSources.toList())
              .toSet();
      _suiDeEnabledSources =
          (prefs.getStringList(_prefsKeySuiDeSources) ??
                  _suiDeEnabledSources.toList())
              .toSet();
      _enableYinGui = prefs.getBool(_prefsKeyEnableYinGui) ?? _enableYinGui;
      _enableYangGui = prefs.getBool(_prefsKeyEnableYangGui) ?? _enableYangGui;
      _guiRenCompareFullGanzhi =
          prefs.getBool(_prefsKeyGuiRenCompareFullGanzhi) ??
          _guiRenCompareFullGanzhi;
      _excludeGuiRenInQianXunPalaces =
          prefs.getBool(_prefsKeyExcludeGuiRenInQianXunPalaces) ??
          _excludeGuiRenInQianXunPalaces;
      _guiRenEnabledSources =
          (prefs.getStringList(_prefsKeyGuiRenSources) ??
                  _guiRenEnabledSources.toList())
              .toSet();
      _enabledNianShenSha =
          (prefs.getStringList(_prefsKeyEnabledNianShenSha) ??
                  _enabledNianShenSha.toList())
              .toSet();
      _nianShenShaCompareFullGanzhi =
          prefs.getBool(_prefsKeyNianShenShaCompareFullGanzhi) ??
          _nianShenShaCompareFullGanzhi;
      _nianShenShaEnabledSources =
          (prefs.getStringList(_prefsKeyNianShenShaSources) ??
                  _nianShenShaEnabledSources.toList())
              .toSet();
      _enableSanHeJu = prefs.getBool(_prefsKeyEnableSanHeJu) ?? _enableSanHeJu;
      _enableZunDiStars =
          prefs.getBool(_prefsKeyEnableZunDiStars) ?? _enableZunDiStars;
      _enableTianXingSanHeOpposite =
          prefs.getBool(_prefsKeyEnableTianXingSanHeOpposite) ??
          _enableTianXingSanHeOpposite;
      final savedBaZhaiSittingGua = prefs.getString(_prefsKeyBaZhaiSittingGua);
      if (baZhaiGuaCodes.containsKey(savedBaZhaiSittingGua)) {
        _baZhaiSittingGua = savedBaZhaiSittingGua!;
      }
      _baZhaiUseMingGua =
          prefs.getBool(_prefsKeyBaZhaiUseMingGua) ?? _baZhaiUseMingGua;
      _prov = prefs.getString(_prefsKeyProv) ?? _prov;
      _city = prefs.getString(_prefsKeyCity) ?? _city;
      _lon = prefs.getDouble(_prefsKeyLon) ?? _lon;
      _lat = prefs.getDouble(_prefsKeyLat) ?? _lat;
      final cities = _cityList();
      if (!cities.contains(_city) && cities.isNotEmpty) {
        _city = cities.first;
        _updateLocation();
      }
    });
  }

  Future<void> _saveLocationPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyProv, _prov);
    await prefs.setString(_prefsKeyCity, _city);
    await prefs.setDouble(_prefsKeyLon, _lon);
    await prefs.setDouble(_prefsKeyLat, _lat);
  }

  Future<void> _loadData() async {
    try {
      final tx = await TianXingService.loadTianXingData();
      if (!mounted) return;
      setState(() => _tianXingData = tx);
    } catch (_) {}
    try {
      final ys = await YongShenService.loadYongShenData();
      if (!mounted) return;
      setState(() => _yongShenModel = ys);
    } catch (_) {}
    _loadCategoryData();
  }

  Future<void> _loadCategoryData() async {
    try {
      final jsonStr = await rootBundle.loadString('assets/星神分类.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _categoryData = data;
        _categoryNames = [
          '全部',
          _luMaCategory,
          _peachBlossomCategory,
          _peachCategory,
          _hongLuanCategory,
          _tianXiCategory,
          _healingCategory,
          '三合局',
          '岁德',
          ...data.keys.where((k) => k != '备注').toList(),
        ].toSet().toList();
        _selectedCategory = '全部';
      });
    } catch (_) {}
    try {
      final jsonStr = await rootBundle.loadString('assets/干支对应.json');
      final data = json.decode(jsonStr) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _wuzhuduMapping = data;
        _rebuildSelectedGroupWuZhuDuDegrees();
      });
    } catch (_) {}
  }

  List<String> _cityList() =>
      allCities.where((c) => c.province == _prov).map((c) => c.city).toList();
  void _updateLocation() {
    final e = allCities.cast<CityEntry?>().firstWhere(
      (c) => c!.province == _prov && c.city == _city,
      orElse: () => null,
    );
    if (e != null) {
      _lon = e.lon;
      _lat = e.lat;
    }
  }

  Future<void> _startCompute() async {
    if (_nianMingList.isEmpty) {
      _showSnack('请先选择年命组');
      return;
    }
    if (_tianXingData == null) {
      _showSnack('天星数据加载失败');
      return;
    }
    setState(() {
      _isComputing = true;
      _results = [];
      _filteredResults = [];
      _progress = '准备中...';
      _progressFraction = 0.0;
    });
    final now = DateTime.now();
    final solar = Solar.fromYmdHms(now.year, now.month, now.day, 12, 0, 0);
    final lunar = Lunar.fromSolar(solar);
    ZejiCalculator.debugEnabled = _debugEnabled;
    XiongFangCalculator.debugEnabled = _debugEnabled;
    final calc = ZejiCalculator(
      startDate: _startDate,
      endDate: _endDate,
      latitude: _lat,
      longitude: _lon,
      nianMingList: _nianMingList,
      tianXingData: _tianXingData!,
      yongShenModel: _yongShenModel,
      currentYearGanzhi: lunar.getYearInGanZhiExact(),
      diaotiZaNum: _selectedZaNum,
      enableTaiSui: _enableTaiSui,
      enableNianPo: _enableNianPo,
      enableTianGuanFu: _enableTianGuanFu,
      enableDiGuanFu: _enableDiGuanFu,
      enableWuJiDuTian: _enableWuJiDuTian,
      enableDiaotiTaiSuiNianPo: _enableDiaotiTaiSuiNianPo,
      enableDiaotiGuanFu: _enableDiaotiGuanFu,
      enableZiBaiWuHuang: _enableZiBaiWuHuang,
      enableMonthBingDing: _enableMonthBingDing,
      enableYearBingDing: _enableYearBingDing,
      enableMonthWuJiDuTian: _enableMonthWuJiDuTian,
      enableWuZiSha: _enableWuZiSha,
      enableChongYouSha: _enableChongYouSha,
      enableDiaotiChongNianMing: _enableDiaotiChongNianMing,
      enableYinFu: _enableYinFu,
      enableLiShi: _enableLiShi,
      enableTianJinShen: _enableTianJinShen,
      enableDiJinShen: _enableDiJinShen,
      enableSanSha: _enableSanSha,
      enableLuoJiSunSameMountain: _enableLuoJiSunSameMountain,
      enableDayPillarChongNianMing: _enableDayPillarChongNianMing,
      enableSiZhuDiZhiChong: _enableSiZhuDiZhiChong,
      enableSiZhuTianGanChongDay: _enableSiZhuTianGanChongDay,
      enableSiZhuDiZhiXingDay: _enableSiZhuDiZhiXingDay,
      enableTianXingSanHeOpposite: _enableTianXingSanHeOpposite,
    );
    await calc.calculate();
    if (!mounted) return;
    _applyRankAndFilter(calc.results);
    setState(() {
      _isComputing = false;
      _progress = calc.progress;
    });
    if (_results.isEmpty) _showSnack('该日期范围内未找到可用吉时吉方');
  }

  /// 对结果分级 + 分类过滤 + 排序
  void _applyRankAndFilter(
    List<ZejiResult> raw, {
    bool refreshCategoryCounts = true,
  }) {
    _results = raw;
    final evaluated = raw
        .map((candidate) => candidate.forAssessment())
        .toList();
    assessZejiCandidates(
      raw: evaluated,
      yongShenModel: _yongShenModel,
      nianMingList: _nianMingList,
      luMaEnabledSources: _luMaEnabledSources,
      useTrueLuMa: _useTrueLuMa,
      peachEnabledSources: _peachEnabledSources,
      peachYongShenSources: _peachYongShenSources,
      enableHongLuan: _enableHongLuan,
      enableTianXi: _enableTianXi,
      hongLuanTianXiEnabledSources: _hongLuanTianXiEnabledSources,
      hongLuanTianXiYongShenSources: _hongLuanTianXiYongShenSources,
      healingPillarSources: _healingPillarSources,
      healingCompareFullGanzhi: _healingCompareFullGanzhi,
      tianYueDeEnabledSources: _tianYueDeEnabledSources,
      enableYinGui: _enableYinGui,
      enableYangGui: _enableYangGui,
      guiRenCompareFullGanzhi: _guiRenCompareFullGanzhi,
      excludeGuiRenInQianXunPalaces: _excludeGuiRenInQianXunPalaces,
      guiRenEnabledSources: _guiRenEnabledSources,
      enableSanHeJu: _enableSanHeJu || _selectedCategory == '三合局',
      enableZunDiStars: _enableZunDiStars,
      enabledNianShenSha: {
        if (_enableTaiSui) '太岁',
        if (_enableDiaotiGuanFu) '官符',
        ..._enabledNianShenSha,
      },
      nianShenShaCompareFullGanzhi: _nianShenShaCompareFullGanzhi,
      nianShenShaEnabledSources: _nianShenShaEnabledSources,
      suiDeEnabledSources: _suiDeEnabledSources,
      baZhaiSittingGua: _baZhaiSittingGua,
      baZhaiUseMingGua: _baZhaiUseMingGua,
      baZhaiMingGuaCode: _selectedBaZhaiMingGuaCode(),
    );
    final filtered = selectZejiCategory(
      raw: evaluated,
      selectedCategory: _selectedCategory,
      luMaCategory: _luMaCategory,
      peachBlossomCategory: _peachBlossomCategory,
      peachCategory: _peachCategory,
      hongLuanCategory: _hongLuanCategory,
      tianXiCategory: _tianXiCategory,
      healingCategory: _healingCategory,
      categoryData: _categoryData,
      categoryThreshold: _categoryThreshold,
      yongShenModel: _yongShenModel,
      nianMingList: _nianMingList,
    );
    _categoryNoMatch = filtered.categoryNoMatch;
    _filteredResults = _applyOverflowLevelLimitToDisplay(
      _applyWuZhuDuFilter(filtered.results),
    );
    if (refreshCategoryCounts) {
      _categoryCounts = _calculateCategoryCounts(evaluated);
    }
  }

  List<ZejiResult> _applyWuZhuDuFilter(List<ZejiResult> input) {
    if (!_onlyShowWuZhuDuMatch) return input;
    if (_wuZhuDuUseMountainMode) {
      if (_selectedGroupWuZhuDuMountains.isEmpty) return const <ZejiResult>[];
      return input
          .where((r) => _selectedGroupWuZhuDuMountains.contains(r.mountain))
          .toList();
    }
    if (_selectedGroupWuZhuDuDegrees.isEmpty) return const <ZejiResult>[];
    return input.where((r) => _isWuZhuDuMatchedDegree(r.degree)).toList();
  }

  Set<String> _expandWuZhuDuMountainsWithOpposites(Iterable<String> mountains) {
    final expanded = <String>{};
    for (final mountain in mountains) {
      if (mountain.isEmpty) continue;
      expanded.add(mountain);
      final opposite = oppositeMountain(mountain);
      if (opposite.isNotEmpty) expanded.add(opposite);
    }
    return expanded;
  }

  double _normalizeWuZhuDuDeg(double deg) => ((deg % 360) + 360) % 360;

  double _roundToOneDecimal(double value) =>
      double.parse(value.toStringAsFixed(1));

  double _circularDiff(double a, double b) {
    var diff = (_normalizeWuZhuDuDeg(a) - _normalizeWuZhuDuDeg(b)).abs();
    if (diff > 180) diff = 360 - diff;
    return diff;
  }

  bool _isWithinOneDegree(double a, double b) => _circularDiff(a, b) <= 1.0;

  bool _isWuZhuDuMatchedDegree(double targetDegree) {
    for (final baseDegree in _selectedGroupWuZhuDuDegrees) {
      final oppositeDegree = _normalizeWuZhuDuDeg(baseDegree + 180.0);
      if (_isWithinOneDegree(targetDegree, baseDegree) ||
          _isWithinOneDegree(targetDegree, oppositeDegree)) {
        return true;
      }
    }
    return false;
  }

  WuzhuduResult? _selectedGroupWuZhuDu() {
    final mapping = _wuzhuduMapping;
    final iso = _selectedGroup?.birthTrueSolarTimeIso;
    if (mapping == null || iso == null || iso.isEmpty) return null;
    return WuzhuduService.calculate(DateTime.parse(iso), mapping);
  }

  void _rebuildSelectedGroupWuZhuDuDegrees() {
    try {
      final wuzhudu = _selectedGroupWuZhuDu();
      if (wuzhudu == null) {
        _selectedGroupWuZhuDuMountains = const <String>{};
        _selectedGroupWuZhuDuDegrees = const <double>[];
        return;
      }
      final baseMountains = <String>{
        for (final md in wuzhudu.mainDegrees)
          if (md.degree != null) degreeToMountain(md.degree!),
        if (wuzhudu.mingGongZhu?.chartAngle != null)
          degreeToMountain(wuzhudu.mingGongZhu!.chartAngle!),
      };
      final baseDegrees = <double>{
        for (final md in wuzhudu.mainDegrees)
          if (md.degree != null)
            _roundToOneDecimal(_normalizeWuZhuDuDeg(md.degree!)),
        if (wuzhudu.mingGongZhu?.chartAngle != null)
          _roundToOneDecimal(
            _normalizeWuZhuDuDeg(wuzhudu.mingGongZhu!.chartAngle!),
          ),
      };
      _selectedGroupWuZhuDuMountains = _expandWuZhuDuMountainsWithOpposites(
        baseMountains,
      );
      _selectedGroupWuZhuDuDegrees = baseDegrees.toList()..sort();
    } catch (_) {
      _selectedGroupWuZhuDuMountains = const <String>{};
      _selectedGroupWuZhuDuDegrees = const <double>[];
    }
  }

  void _updateSelectedGroup(
    NianMingGroup group,
    List<Map<String, String>> nianMings,
  ) {
    _selectedGroup = group;
    _selectedGroupName = group.name;
    _nianMingList = nianMings;
    _rebuildSelectedGroupWuZhuDuDegrees();
    if (_results.isNotEmpty) {
      _applyRankAndFilter(_results);
    }
  }

  String _selectedBaZhaiMingGuaCode() {
    final trueSolarIso = _selectedGroup?.birthTrueSolarTimeIso;
    if (trueSolarIso == null || trueSolarIso.isEmpty) return '';
    try {
      final bazi = WuzhuduService.getBaZi(DateTime.parse(trueSolarIso));
      return guaCodeFromFourPillars([
        '${bazi['year']?['gan'] ?? ''}${bazi['year']?['zhi'] ?? ''}',
        '${bazi['month']?['gan'] ?? ''}${bazi['month']?['zhi'] ?? ''}',
        '${bazi['day']?['gan'] ?? ''}${bazi['day']?['zhi'] ?? ''}',
        '${bazi['hour']?['gan'] ?? ''}${bazi['hour']?['zhi'] ?? ''}',
      ]);
    } catch (_) {
      return '';
    }
  }

  bool _selectedGroupHasWuZhuDuBirthContext() {
    final group = _selectedGroup;
    return group != null &&
        group.birthClockTimeIso != null &&
        group.birthTrueSolarTimeIso != null &&
        group.birthProvince != null &&
        group.birthCity != null &&
        group.birthLongitude != null &&
        group.birthLatitude != null;
  }

  Future<void> _openCreateTimeBasedNianMingGroupDialog() async {
    await _manager.loadGroups();
    if (!mounted) return;
    await NianMingGroupManagerPage.showAsDialog(
      context,
      manager: _manager,
      openCreateTimeMode: true,
      onGroupSelected: (group) {
        setState(() {
          _updateSelectedGroup(
            group,
            group.nianMings
                .where(
                  (n) =>
                      (n['gan'] ?? '').isNotEmpty &&
                      (n['zhi'] ?? '').isNotEmpty,
                )
                .map(
                  (n) => {
                    'gan': n['gan']!,
                    'zhi': n['zhi']!,
                    if ((n['source'] ?? '').isNotEmpty) 'source': n['source']!,
                  },
                )
                .toList(),
          );
        });
      },
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  List<String> _buildWuZhuDuHitTextsForResult(ZejiResult r) {
    try {
      final wuzhudu = _selectedGroupWuZhuDu();
      if (wuzhudu == null) return const <String>[];
      final hits = <String>[];
      for (final md in wuzhudu.mainDegrees) {
        final deg = md.degree;
        if (deg == null) continue;
        if (_wuZhuDuUseMountainMode) {
          final mountain = degreeToMountain(deg);
          final opposite = oppositeMountain(mountain);
          if (mountain == r.mountain) {
            hits.add('${md.label} ${mountain}山');
          } else if (opposite == r.mountain) {
            hits.add('${md.label} 对山${opposite}');
          }
        } else {
          final baseDeg = _roundToOneDecimal(_normalizeWuZhuDuDeg(deg));
          final oppositeDeg = _roundToOneDecimal(
            _normalizeWuZhuDuDeg(baseDeg + 180.0),
          );
          if (_isWithinOneDegree(r.degree, baseDeg)) {
            hits.add('${md.label} ${baseDeg.toStringAsFixed(1)}°');
          } else if (_isWithinOneDegree(r.degree, oppositeDeg)) {
            hits.add('${md.label} 对向${oppositeDeg.toStringAsFixed(1)}°');
          }
        }
      }
      final mgz = wuzhudu.mingGongZhu;
      if (mgz?.chartAngle != null) {
        if (_wuZhuDuUseMountainMode) {
          final mountain = degreeToMountain(mgz!.chartAngle!);
          final opposite = oppositeMountain(mountain);
          if (mountain == r.mountain) {
            hits.add('命宫主 ${mountain}山');
          } else if (opposite == r.mountain) {
            hits.add('命宫主 对山${opposite}');
          }
        } else {
          final baseDeg = _roundToOneDecimal(
            _normalizeWuZhuDuDeg(mgz!.chartAngle!),
          );
          final oppositeDeg = _roundToOneDecimal(
            _normalizeWuZhuDuDeg(baseDeg + 180.0),
          );
          if (_isWithinOneDegree(r.degree, baseDeg)) {
            hits.add('命宫主 ${baseDeg.toStringAsFixed(1)}°');
          } else if (_isWithinOneDegree(r.degree, oppositeDeg)) {
            hits.add('命宫主 对向${oppositeDeg.toStringAsFixed(1)}°');
          }
        }
      }
      return hits;
    } catch (_) {
      return const <String>[];
    }
  }

  static List<int> _computeZiBaiGridLocal(int centerNum, bool isShun) {
    final order = isShun
        ? const [5, 9, 6, 7, 2, 8, 3, 4, 1]
        : const [5, 1, 4, 3, 8, 2, 7, 6, 9];
    final result = List.filled(9, 0);
    for (int i = 0; i < 9; i++) {
      final palace = order[i];
      result[palace - 1] = ((centerNum - 1 + i) % 9) + 1;
    }
    return result;
  }

  static bool _isZiBaiShunLocal(Lunar lunar, Solar solar) {
    final jieQi = lunar.getJieQiTable();
    final dongZhi = jieQi['冬至'] ?? jieQi['DONG_ZHI'];
    final xiaZhi = jieQi['夏至'];
    if (dongZhi == null || xiaZhi == null) return true;
    return solar.toYmd().compareTo(dongZhi.toYmd()) >= 0 &&
        solar.toYmd().compareTo(xiaZhi.toYmd()) < 0;
  }

  List<int> _computeDayZiBaiGridLocal(Lunar lunar, Solar solar) {
    final epoch = DateTime(1744, 1, 29);
    final target = DateTime(solar.getYear(), solar.getMonth(), solar.getDay());
    final delta = target.difference(epoch).inDays;
    const cycle = [1, 9, 8, 7, 6, 5, 4, 3, 2];
    return _computeZiBaiGridLocal(
      cycle[delta % 9],
      _isZiBaiShunLocal(lunar, solar),
    );
  }

  List<String> _buildFirstRoundDiaotiGrid(String ganzhi) {
    final sourceGrid = DiaotiUtils.generateGrid(ganzhi, true, 1);
    return sourceGrid
        .map(
          (palaceItems) =>
              palaceItems.isEmpty ? '' : palaceItems.first.split(' ').first,
        )
        .toList();
  }

  _XiongDaySummary _buildXiongSummaryForDate(DateTime date) {
    final solar = Solar.fromYmdHms(date.year, date.month, date.day, 12, 0, 0);
    final lunar = Lunar.fromSolar(solar);
    final yearGanzhi = lunar.getYearInGanZhiExact();
    final monthGanzhi = lunar.getMonthInGanZhiExact();
    final dayGanzhi = lunar.getDayInGanZhiExact2();
    final yearZiBai = _computeZiBaiGridLocal(
      lunar.getYearNineStar().getIndex() + 1,
      true,
    );
    final monthZiBai = _computeZiBaiGridLocal(
      lunar.getMonthNineStar().getIndex() + 1,
      true,
    );
    final dayZiBai = _computeDayZiBaiGridLocal(lunar, solar);
    final allNianMing = List<Map<String, String>>.from(_nianMingList);
    for (final ganzhi in [yearGanzhi, monthGanzhi]) {
      if (ganzhi.length < 2) continue;
      final gan = ganzhi[0];
      final zhi = ganzhi[ganzhi.length - 1];
      if (!allNianMing.any((nm) => nm['gan'] == gan && nm['zhi'] == zhi)) {
        allNianMing.add({'gan': gan, 'zhi': zhi});
      }
    }
    final texts = XiongFangCalculator.buildEnabledRuleSummaries(
      yearZhi: yearGanzhi.isNotEmpty ? yearGanzhi[yearGanzhi.length - 1] : '',
      yearGanzhi: yearGanzhi,
      yearDiaotiGanzhi: _buildFirstRoundDiaotiGrid(yearGanzhi),
      monthDiaotiGanzhi: _buildFirstRoundDiaotiGrid(monthGanzhi),
      yearZiBai: yearZiBai,
      monthZiBai: monthZiBai,
      dayZiBai: const <int>[],
      nianMingList: allNianMing,
      enableTaiSui: _enableTaiSui,
      enableNianPo: _enableNianPo,
      enableTianGuanFu: _enableTianGuanFu,
      enableDiGuanFu: _enableDiGuanFu,
      enableWuJiDuTian: _enableWuJiDuTian,
      enableDiaotiTaiSuiNianPo: _enableDiaotiTaiSuiNianPo,
      enableDiaotiGuanFu: _enableDiaotiGuanFu,
      enableZiBaiWuHuang: _enableZiBaiWuHuang,
      enableMonthBingDing: _enableMonthBingDing,
      enableYearBingDing: _enableYearBingDing,
      enableMonthWuJiDuTian: _enableMonthWuJiDuTian,
      enableWuZiSha: _enableWuZiSha,
      enableChongYouSha: _enableChongYouSha,
      enableDiaotiChongNianMing: _enableDiaotiChongNianMing,
      enableYinFu: _enableYinFu,
      enableLiShi: _enableLiShi,
      enableTianJinShen: _enableTianJinShen,
      enableDiJinShen: _enableDiJinShen,
      enableSanSha: _enableSanSha,
    );
    final dayWuHuangTexts = _enableZiBaiWuHuang
        ? XiongFangCalculator.buildDayWuHuangSummaries(dayZiBai)
        : const <String>[];
    return _XiongDaySummary(
      ganzhiLabel: '$yearGanzhi年 / $monthGanzhi月 / $dayGanzhi日',
      texts: texts,
      dayWuHuangTexts: dayWuHuangTexts,
    );
  }

  String _formatXiongDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  void _showXiongSummaryDialog() {
    final start = DateTime(_startDate.year, _startDate.month, _startDate.day);
    final end = DateTime(_endDate.year, _endDate.month, _endDate.day);
    if (end.isBefore(start)) {
      _showSnack('结束日期不能早于开始日期');
      return;
    }

    final periods = <_XiongSummaryPeriod>[];
    final dailyWuHuang = <_XiongDailyWuHuang>[];
    var cursor = start;
    while (!cursor.isAfter(end)) {
      final summary = _buildXiongSummaryForDate(cursor);
      if (summary.dayWuHuangTexts.isNotEmpty) {
        dailyWuHuang.add(
          _XiongDailyWuHuang(
            date: cursor,
            ganzhiLabel: summary.ganzhiLabel,
            texts: summary.dayWuHuangTexts,
          ),
        );
      }
      final key = jsonEncode(summary.texts);
      if (periods.isNotEmpty && periods.last.key == key) {
        periods.last.end = cursor;
        periods.last.endGanzhiLabel = summary.ganzhiLabel;
      } else {
        periods.add(
          _XiongSummaryPeriod(
            start: cursor,
            end: cursor,
            startGanzhiLabel: summary.ganzhiLabel,
            endGanzhiLabel: summary.ganzhiLabel,
            texts: summary.texts,
            key: key,
          ),
        );
      }
      cursor = cursor.add(const Duration(days: 1));
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('查看忌修方'),
        content: SizedBox(
          width: MediaQuery.of(context).size.width * 0.86,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '除日五黄外，连续相同的忌修方已合并；日五黄在下方单独逐日列出。',
                  style: TextStyle(fontSize: 12, color: SuiyiPalette.of(context).quiet),
                ),
                const SizedBox(height: 12),
                if (periods.every((period) => period.texts.isEmpty) &&
                    dailyWuHuang.isEmpty)
                  const Text('当前未开启任何忌修方规则')
                else
                  ...periods.where((period) => period.texts.isNotEmpty).map((
                    period,
                  ) {
                    final sameDay = period.start == period.end;
                    final sameGanzhi =
                        period.startGanzhiLabel == period.endGanzhiLabel;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sameDay
                                ? _formatXiongDate(period.start)
                                : '${_formatXiongDate(period.start)} ～ ${_formatXiongDate(period.end)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sameGanzhi
                                ? period.startGanzhiLabel
                                : '${period.startGanzhiLabel} ～ ${period.endGanzhiLabel}',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ...period.texts.map(
                            (text) => Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Text(
                                '• $text',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                if (dailyWuHuang.isNotEmpty) ...[
                  const Divider(height: 24),
                  const Text(
                    '日五黄（逐日）',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  ...dailyWuHuang.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _formatXiongDate(item.date),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            item.ganzhiLabel,
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          ...item.texts.map(
                            (text) => Text(
                              '• $text',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  void _showDetail(ZejiResult r) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _DetailPage(
          result: r,
          yongShenModel: _yongShenModel,
          tianXingData: _tianXingData,
          latitude: _lat,
          longitude: _lon,
          nianMingList: _nianMingList,
          wuZhuDuHitTexts: _buildWuZhuDuHitTextsForResult(r),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('择吉'),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.help_outline),
          tooltip: '分级说明',
          onPressed: () => _showLevelHelp(context),
        ),
        IconButton(
          icon: const Icon(Icons.settings),
          tooltip: '设置',
          onPressed: () => _showSettingsDialog(context),
        ),
      ],
    ),
    body: SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(12.w, 12.w, 12.w, 0),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildNianmingSection(),
                SizedBox(height: 10.h),
                _buildDateSection(),
                SizedBox(height: 10.h),
                _buildDiaotiZaNumSection(),
                SizedBox(height: 10.h),
                _buildLocationSection(),
                SizedBox(height: 10.h),
                _buildComputeButton(),
                SizedBox(height: 10.h),
                if (_isComputing) _buildProgressSection(),
                if (_results.isNotEmpty) ...[
                  _buildFilterBar(),
                  if (_categoryNoMatch) _buildNoMatchHint(),
                  SizedBox(height: 8.h),
                ],
              ]),
            ),
          ),
          if (_results.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 12.w),
              sliver: _filteredResults.isEmpty
                  ? SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 12.h),
                        child: Text(
                          '无',
                          style: TextStyle(
                            fontSize: 14.sp,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => RepaintBoundary(
                          child: _buildResultCard(_filteredResults[index]),
                        ),
                        childCount: _filteredResults.length,
                        addAutomaticKeepAlives: false,
                      ),
                    ),
            ),
        ],
      ),
    ),
  );

  void _showLevelHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        final palette = SuiyiPalette.of(context);
        return AlertDialog(
          title: const Text('择吉分级说明'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '时间说明：页面选择的是行政区域时间；请先选择当前所在位置。年命输入若使用时间模式，则按“行政区域时间 + 出生地”生成。',
                  style: TextStyle(fontSize: 12, color: palette.mutedInk),
                ),
                const SizedBox(height: 12),
                Text(
                  '吊、替说明：吉方按所选匝数累计判断；凶方固定只按第一匝判断。因此多匝时，只要累计匝数里有一个吉可取，且该方位未被第一匝凶方命中，即可保留。',
                  style: TextStyle(fontSize: 12, color: palette.mutedInk),
                ),
                const SizedBox(height: 4),
                Text(
                  '五主度说明：五主度过滤与匝数无关，可切换为“坐山”或“精确度数”两种模式。坐山模式按本山+对山判断；精确度数模式按五主度±1°或对向180°±1°判断，度数保留一位小数。',
                  style: TextStyle(fontSize: 12, color: palette.quiet),
                ),
                const SizedBox(height: 12),
                _levelRow(context, '1', '仅年吊替有星神', '目标方位上的年吊替干支匹配到年命组星神'),
                _levelRow(context, '2', '仅月吊替有星神', '目标方位上的月吊替干支匹配到年命组星神'),
                _levelRow(context, '3', '年月吊替均有', '年、月吊替干支都匹配到年命组星神'),
                _levelRow(context, '4', '3级 + 日柱星神', '年月吊替都有 + 日柱干支匹配星神'),
                _levelRow(context, '5', '3级 + 日时星神', '年月吊替都有 + 日柱和时柱都匹配星神'),
                _levelRow(
                  context,
                  '6',
                  '5级 + 日吊替 + 天德/月德',
                  '5级基础上，日吊或日替有星神，并且按设置命中天德或月德：月吊、月替按月支取值，日吊、日替按日支取值；日柱可与月支取值比较，时柱可与月支、日支取值比较',
                ),
                const SizedBox(height: 12),
                Text(
                  '注：天月二德只按设置中勾选的月吊替、日吊替、日柱、时柱来源判断；月吊替使用月支查表，日吊替使用日支查表。',
                  style: TextStyle(fontSize: 12, color: palette.quiet),
                ),
                const SizedBox(height: 12),
                Text(
                  '禄马分类说明：选择“禄/马”分类时，不按普通星神分类阈值筛选；只要目标方位在设置中勾选的吊替来源里命中「正马」或「天禄」之一即可显示。',
                  style: TextStyle(fontSize: 12, color: palette.mutedInk),
                ),
                const SizedBox(height: 4),
                Text(
                  '注：若同时勾选多个来源（年/月/日吊替），按“任一来源命中即可”处理，并非必须全部命中。',
                  style: TextStyle(fontSize: 12, color: palette.quiet),
                ),
                const SizedBox(height: 12),
                Text(
                  '桃花生子分类说明：总类包含桃花、红鸾、天喜三个子分类；三个子分类可分别筛选，具体用神与吊替来源按设置执行。',
                  style: TextStyle(fontSize: 12, color: palette.mutedInk),
                ),
                const SizedBox(height: 4),
                Text(
                  '注：若同时勾选多个来源（年/月/日吊替），同样按“任一来源命中即可”处理，并非必须全部命中。',
                  style: TextStyle(fontSize: 12, color: palette.quiet),
                ),
                const SizedBox(height: 12),
                Text(
                  '天月德说明：天月德判断同样可在设置里选择年/月/日吊替来源；多匝时，只要勾选来源中任一匝命中天德或月德，即可算命中。',
                  style: TextStyle(fontSize: 12, color: palette.mutedInk),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('知道了'),
            ),
          ],
        );
      },
    );
  }

  void _showSettingsDialog(BuildContext context) {
    int localThreshold = _categoryThreshold;
    bool localEnableOverflowLevelLimit = _enableOverflowLevelLimit;
    int localOverflowCountThreshold = _overflowCountThreshold;
    int localOverflowMinimumLevel = _overflowMinimumLevel;
    bool localDebug = _debugEnabled;
    bool localOnlyWuZhuDu = _onlyShowWuZhuDuMatch;
    bool localEnableTaiSui = _enableTaiSui;
    bool localEnableNianPo = _enableNianPo;
    bool localEnableTianGuanFu = _enableTianGuanFu;
    bool localEnableDiGuanFu = _enableDiGuanFu;
    bool localEnableWuJiDuTian = _enableWuJiDuTian;
    bool localEnableDiaotiTaiSuiNianPo = _enableDiaotiTaiSuiNianPo;
    bool localEnableDiaotiGuanFu = _enableDiaotiGuanFu;
    bool localEnableZiBaiWuHuang = _enableZiBaiWuHuang;
    bool localEnableMonthBingDing = _enableMonthBingDing;
    bool localEnableYearBingDing = _enableYearBingDing;
    bool localEnableMonthWuJiDuTian = _enableMonthWuJiDuTian;
    bool localEnableWuZiSha = _enableWuZiSha;
    bool localEnableChongYouSha = _enableChongYouSha;
    bool localEnableDiaotiChongNianMing = _enableDiaotiChongNianMing;
    bool localEnableYinFu = _enableYinFu;
    bool localEnableLiShi = _enableLiShi;
    bool localEnableTianJinShen = _enableTianJinShen;
    bool localEnableDiJinShen = _enableDiJinShen;
    bool localEnableSanSha = _enableSanSha;
    bool localEnableLuoJiSunSameMountain = _enableLuoJiSunSameMountain;
    bool localEnableDayPillarChongNianMing = _enableDayPillarChongNianMing;
    bool localEnableSiZhuDiZhiChong = _enableSiZhuDiZhiChong;
    bool localEnableSiZhuTianGanChongDay = _enableSiZhuTianGanChongDay;
    bool localEnableSiZhuDiZhiXingDay = _enableSiZhuDiZhiXingDay;
    bool localEnableYinGui = _enableYinGui;
    bool localEnableYangGui = _enableYangGui;
    bool localGuiRenCompareFullGanzhi = _guiRenCompareFullGanzhi;
    bool localExcludeGuiRenInQianXunPalaces = _excludeGuiRenInQianXunPalaces;
    final localGuiRenSources = Set<String>.from(_guiRenEnabledSources);
    bool localEnableSanHeJu = _enableSanHeJu;
    bool localEnableZunDiStars = _enableZunDiStars;
    bool localEnableTianXingSanHeOpposite = _enableTianXingSanHeOpposite;
    String localBaZhaiSittingGua = _baZhaiSittingGua;
    bool localBaZhaiUseMingGua = _baZhaiUseMingGua;
    final localEnabledNianShenSha = Set<String>.from(_enabledNianShenSha);
    bool localNianShenShaCompareFullGanzhi = _nianShenShaCompareFullGanzhi;
    final localNianShenShaSources = Set<String>.from(
      _nianShenShaEnabledSources,
    );
    final localTianYueDeSources = Set<String>.from(_tianYueDeEnabledSources);
    final localSuiDeSources = Set<String>.from(_suiDeEnabledSources);
    final localHealingPillarSources = Set<String>.from(_healingPillarSources);
    bool localHealingCompareFullGanzhi = _healingCompareFullGanzhi;
    bool localWuZhuDuUseMountainMode = _wuZhuDuUseMountainMode;
    bool localExpandXiongSettings = false;
    final localLuMaSources = Set<String>.from(_luMaEnabledSources);
    bool localUseTrueLuMa = _useTrueLuMa;
    final localPeachSources = Set<String>.from(_peachEnabledSources);
    final localPeachYongShenSources = Set<String>.from(_peachYongShenSources);
    bool localEnableHongLuan = _enableHongLuan;
    bool localEnableTianXi = _enableTianXi;
    final localHongLuanTianXiSources = Set<String>.from(
      _hongLuanTianXiEnabledSources,
    );
    final localHongLuanTianXiYongShenSources = Set<String>.from(
      _hongLuanTianXiYongShenSources,
    );
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('择吉设置'),
          content: SizedBox(
            width: MediaQuery.of(context).size.width * 0.86,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 分类阈值
                    const Text(
                      '星神分类最低命中数',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: localThreshold > 1
                              ? () => setDialogState(() => localThreshold--)
                              : null,
                        ),
                        Container(
                          width: 40,
                          alignment: Alignment.center,
                          child: Text(
                            '$localThreshold',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () =>
                              setDialogState(() => localThreshold++),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '当前分类需命中至少 $localThreshold 个同类星神才显示结果（无上限，匹配不到请调小）',
                      style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                    ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '结果过多时按等级截断',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        localEnableOverflowLevelLimit
                            ? '超过 $localOverflowCountThreshold 条时，只显示 $localOverflowMinimumLevel 级及以上'
                            : '关闭：不因结果数量抛弃低等级条目',
                        style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                      ),
                      value: localEnableOverflowLevelLimit,
                      onChanged: (value) => setDialogState(
                        () => localEnableOverflowLevelLimit = value,
                      ),
                    ),
                    if (localEnableOverflowLevelLimit) ...[
                      Row(
                        children: [
                          const Expanded(child: Text('触发数量 n')),
                          SizedBox(
                            width: 100,
                            child: TextFormField(
                              initialValue: '$localOverflowCountThreshold',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              textAlign: TextAlign.center,
                              decoration: const InputDecoration(
                                isDense: true,
                                border: OutlineInputBorder(),
                                hintText: '正整数',
                              ),
                              onChanged: (value) => setDialogState(
                                () => localOverflowCountThreshold =
                                    int.tryParse(value) ?? 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Expanded(child: Text('最低显示等级 x')),
                          DropdownButton<int>(
                            value: localOverflowMinimumLevel,
                            items: List.generate(
                              6,
                              (index) => DropdownMenuItem<int>(
                                value: index + 1,
                                child: Text('${index + 1}级'),
                              ),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(
                                  () => localOverflowMinimumLevel = value,
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                    const Divider(height: 24),
                    // 调试开关
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '调试输出',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        localDebug ? '控制台输出 [择吉] [凶方] 详细信息' : '关闭',
                        style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                      ),
                      value: localDebug,
                      onChanged: (v) => setDialogState(() => localDebug = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '仅显示五主度命中',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        localOnlyWuZhuDu
                            ? (localWuZhuDuUseMountainMode
                                  ? '未命中五主度本山/对山的目标方位直接隐藏'
                                  : '未命中五主度±1°或对向180°±1°的目标方位直接隐藏')
                            : '关闭',
                        style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                      ),
                      value: localOnlyWuZhuDu,
                      onChanged: (v) async {
                        if (v && !_selectedGroupHasWuZhuDuBirthContext()) {
                          Navigator.pop(ctx);
                          _showSnack('当前年命组缺少出生时间/地点，请先按时间模式新建或编辑年命组');
                          await _openCreateTimeBasedNianMingGroupDialog();
                          if (!mounted) return;
                          return;
                        }
                        setDialogState(() => localOnlyWuZhuDu = v);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        '五主度按坐山判断',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        localWuZhuDuUseMountainMode
                            ? '当前使用本山+对山模式；关闭后改为精确度数±1°模式'
                            : '当前使用精确度数±1°模式；打开后改为本山+对山模式',
                        style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                      ),
                      value: localWuZhuDuUseMountainMode,
                      onChanged: (v) =>
                          setDialogState(() => localWuZhuDuUseMountainMode = v),
                    ),
                    const Divider(height: 24),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      initiallyExpanded: localExpandXiongSettings,
                      onExpansionChanged: (v) =>
                          setDialogState(() => localExpandXiongSettings = v),
                      title: const Text(
                        '凶神/凶方开关',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        localExpandXiongSettings
                            ? '已展开全部凶神与凶方规则开关'
                            : '默认收起，点此展开',
                        style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                      ),
                      children: [
                        const Text(
                          '四柱凶神',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '命中后直接排除该时间，不属于二十四山凶方',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('日柱冲年命'),
                          subtitle: Text(
                            localEnableDayPillarChongNianMing
                                ? '日柱干支冲年命组的年柱、日柱或命宫时排除'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableDayPillarChongNianMing,
                          onChanged: (v) => setDialogState(
                            () => localEnableDayPillarChongNianMing = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('四柱地支相冲'),
                          subtitle: Text(
                            localEnableSiZhuDiZhiChong
                                ? '年月日时任意两柱地支相冲时排除'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableSiZhuDiZhiChong,
                          onChanged: (v) => setDialogState(
                            () => localEnableSiZhuDiZhiChong = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('四柱天干冲日干'),
                          subtitle: Text(
                            localEnableSiZhuTianGanChongDay
                                ? '年干、月干或时干冲日干时排除'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableSiZhuTianGanChongDay,
                          onChanged: (v) => setDialogState(
                            () => localEnableSiZhuTianGanChongDay = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('四柱地支刑日支'),
                          subtitle: Text(
                            localEnableSiZhuDiZhiXingDay
                                ? '年支、月支或时支刑日支时排除'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableSiZhuDiZhiXingDay,
                          onChanged: (v) => setDialogState(
                            () => localEnableSiZhuDiZhiXingDay = v,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          '方位凶神',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '按第一匝吊替或二十四山规则参与方位排除',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('太岁'),
                          value: localEnableTaiSui,
                          onChanged: (v) =>
                              setDialogState(() => localEnableTaiSui = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('年破'),
                          value: localEnableNianPo,
                          onChanged: (v) =>
                              setDialogState(() => localEnableNianPo = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('天官符'),
                          value: localEnableTianGuanFu,
                          onChanged: (v) =>
                              setDialogState(() => localEnableTianGuanFu = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('地官符'),
                          value: localEnableDiGuanFu,
                          onChanged: (v) =>
                              setDialogState(() => localEnableDiGuanFu = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('戊己都天'),
                          value: localEnableWuJiDuTian,
                          onChanged: (v) =>
                              setDialogState(() => localEnableWuJiDuTian = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('吊替太岁/年破'),
                          value: localEnableDiaotiTaiSuiNianPo,
                          onChanged: (v) => setDialogState(
                            () => localEnableDiaotiTaiSuiNianPo = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('吊替官符'),
                          value: localEnableDiaotiGuanFu,
                          onChanged: (v) =>
                              setDialogState(() => localEnableDiaotiGuanFu = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('紫白五黄'),
                          value: localEnableZiBaiWuHuang,
                          onChanged: (v) =>
                              setDialogState(() => localEnableZiBaiWuHuang = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('月丙丁独火'),
                          value: localEnableMonthBingDing,
                          onChanged: (v) => setDialogState(
                            () => localEnableMonthBingDing = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('年丙丁独火'),
                          value: localEnableYearBingDing,
                          onChanged: (v) =>
                              setDialogState(() => localEnableYearBingDing = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('月戊己都天'),
                          value: localEnableMonthWuJiDuTian,
                          onChanged: (v) => setDialogState(
                            () => localEnableMonthWuJiDuTian = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('戊子煞'),
                          value: localEnableWuZiSha,
                          onChanged: (v) =>
                              setDialogState(() => localEnableWuZiSha = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('重游煞'),
                          value: localEnableChongYouSha,
                          onChanged: (v) =>
                              setDialogState(() => localEnableChongYouSha = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('吊替冲年命'),
                          value: localEnableDiaotiChongNianMing,
                          onChanged: (v) => setDialogState(
                            () => localEnableDiaotiChongNianMing = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('阴府'),
                          subtitle: Text(
                            localEnableYinFu ? '按年干直定二十四山计入凶方' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableYinFu,
                          onChanged: (v) =>
                              setDialogState(() => localEnableYinFu = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('力士'),
                          subtitle: Text(
                            localEnableLiShi ? '按年支直定二十四山计入凶方' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableLiShi,
                          onChanged: (v) =>
                              setDialogState(() => localEnableLiShi = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('天金神'),
                          subtitle: Text(
                            localEnableTianJinShen ? '只看年吊替，天干庚/辛计入凶方' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableTianJinShen,
                          onChanged: (v) =>
                              setDialogState(() => localEnableTianJinShen = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('地金神'),
                          subtitle: Text(
                            localEnableDiJinShen ? '只看月吊替，纳音金指定干支计入凶方' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableDiJinShen,
                          onChanged: (v) =>
                              setDialogState(() => localEnableDiJinShen = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('三煞'),
                          subtitle: Text(
                            localEnableSanSha ? '按年支直定二十四山计入凶方' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableSanSha,
                          onChanged: (v) =>
                              setDialogState(() => localEnableSanSha = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('罗计太阳同山'),
                          subtitle: Text(
                            localEnableLuoJiSunSameMountain
                                ? '地平静盘中罗、计、太阳落同一二十四山时，该山计入凶方'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableLuoJiSunSameMountain,
                          onChanged: (v) => setDialogState(
                            () => localEnableLuoJiSunSameMountain = v,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: EdgeInsets.zero,
                      title: const Text(
                        '吉神开关',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '禄马 / 桃花生子 / 修方却病 / 天月德 / 贵人设置',
                        style: TextStyle(fontSize: 11, color: SuiyiPalette.of(context).quiet),
                      ),
                      children: [
                        Text(
                          '六十用神类吉神默认取四用神：择吉年柱、年命年柱、年命日柱、命宫',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          '禄马来源',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          localUseTrueLuMa
                              ? '真禄马按四用神、五虎遁及禄神/驿马表定完整干支'
                              : '通常禄马取《六十用神》中的“正马”和“天禄”',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, label: Text('通常禄马')),
                              ButtonSegment(value: true, label: Text('真禄马')),
                            ],
                            selected: {localUseTrueLuMa},
                            onSelectionChanged: (selection) => setDialogState(
                              () => localUseTrueLuMa = selection.first,
                            ),
                          ),
                        ),
                        SizedBox(height: 8.h),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('当前选择'),
                          subtitle: Text(
                            _formatSourceSummary(localLuMaSources),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await _showSourcePickerDialog(
                              context: ctx,
                              title: '禄马来源',
                              initialSources: localLuMaSources,
                            );
                            if (result != null) {
                              setDialogState(() {
                                localLuMaSources
                                  ..clear()
                                  ..addAll(result);
                              });
                            }
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          '桃花来源',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '按所选四用神的地支定桃花，再匹配所选年月日时吊替',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('吊替来源'),
                          subtitle: Text(
                            _formatSourceSummary(localPeachSources),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await _showSourcePickerDialog(
                              context: ctx,
                              title: '桃花来源',
                              initialSources: localPeachSources,
                            );
                            if (result != null) {
                              setDialogState(() {
                                localPeachSources
                                  ..clear()
                                  ..addAll(result);
                              });
                            }
                          },
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('四用神来源'),
                          subtitle: Text(
                            _formatSelectedSources(
                              localPeachYongShenSources,
                              const ['年命年柱', '年命日柱', '命宫柱', '择吉年柱'],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await _showSourcePickerDialog(
                              context: ctx,
                              title: '桃花四用神来源',
                              initialSources: localPeachYongShenSources,
                              options: const ['年命年柱', '年命日柱', '命宫柱', '择吉年柱'],
                            );
                            if (result != null) {
                              setDialogState(() {
                                localPeachYongShenSources
                                  ..clear()
                                  ..addAll(result);
                              });
                            }
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          '红鸾天喜',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '按所选四用神的地支分别定红鸾、天喜，再匹配所选年月日时吊替',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('红鸾'),
                          value: localEnableHongLuan,
                          onChanged: (value) =>
                              setDialogState(() => localEnableHongLuan = value),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('天喜'),
                          value: localEnableTianXi,
                          onChanged: (value) =>
                              setDialogState(() => localEnableTianXi = value),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('吊替来源'),
                          subtitle: Text(
                            _formatSelectedSources(
                              localHongLuanTianXiSources,
                              const ['年吊替', '月吊替', '日吊替', '时吊替'],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await _showSourcePickerDialog(
                              context: ctx,
                              title: '红鸾天喜吊替来源',
                              initialSources: localHongLuanTianXiSources,
                            );
                            if (result != null) {
                              setDialogState(() {
                                localHongLuanTianXiSources
                                  ..clear()
                                  ..addAll(result);
                              });
                            }
                          },
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('四用神来源'),
                          subtitle: Text(
                            _formatSelectedSources(
                              localHongLuanTianXiYongShenSources,
                              const ['年命年柱', '年命日柱', '命宫柱', '择吉年柱'],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await _showSourcePickerDialog(
                              context: ctx,
                              title: '红鸾天喜四用神来源',
                              initialSources:
                                  localHongLuanTianXiYongShenSources,
                              options: const ['年命年柱', '年命日柱', '命宫柱', '择吉年柱'],
                            );
                            if (result != null) {
                              setDialogState(() {
                                localHongLuanTianXiYongShenSources
                                  ..clear()
                                  ..addAll(result);
                              });
                            }
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          '修方却病',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '人道按农历大小月固定在二十四山；生气、天医按所选年月日柱查询六十用神并匹配吊替',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('用神柱来源'),
                          subtitle: Text(
                            _formatSelectedSources(
                              localHealingPillarSources,
                              const ['择吉年柱', '择吉月柱', '择吉日柱'],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final result = await _showSourcePickerDialog(
                              context: ctx,
                              title: '修方却病用神柱来源',
                              initialSources: localHealingPillarSources,
                              options: const ['择吉年柱', '择吉月柱', '择吉日柱'],
                            );
                            if (result != null) {
                              setDialogState(() {
                                localHealingPillarSources
                                  ..clear()
                                  ..addAll(result);
                              });
                            }
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('生气、天医按完整干支匹配'),
                          subtitle: Text(
                            localHealingCompareFullGanzhi
                                ? '打开：同时比较天干和地支'
                                : '关闭：只比较地支',
                          ),
                          value: localHealingCompareFullGanzhi,
                          onChanged: (value) => setDialogState(
                            () => localHealingCompareFullGanzhi = value,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          '天月二德',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '月吊替按月支、日吊替按日支查天德月德；日柱与月支取值比较，时柱与月支及日支取值比较',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('匹配来源'),
                          subtitle: Text(
                            _formatSelectedSources(
                              localTianYueDeSources,
                              const ['月吊替', '日吊替', '日柱', '时柱'],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final selected = await _showSourcePickerDialog(
                              context: ctx,
                              title: '天月二德匹配来源',
                              initialSources: localTianYueDeSources,
                              options: const ['月吊替', '日吊替', '日柱', '时柱'],
                            );
                            if (selected != null) {
                              setDialogState(() {
                                localTianYueDeSources
                                  ..clear()
                                  ..addAll(selected);
                              });
                            }
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          '岁德',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '按择吉年干定岁德，可匹配目标方位年/月/日吊与替，以及日柱、时柱天干',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('匹配来源'),
                          subtitle: Text(
                            _formatSelectedSources(localSuiDeSources, const [
                              '年吊替',
                              '月吊替',
                              '日吊替',
                              '日柱',
                              '时柱',
                            ]),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final selected = await _showSourcePickerDialog(
                              context: ctx,
                              title: '岁德匹配来源',
                              initialSources: localSuiDeSources,
                              options: const ['年吊替', '月吊替', '日吊替', '日柱', '时柱'],
                            );
                            if (selected != null) {
                              setDialogState(() {
                                localSuiDeSources
                                  ..clear()
                                  ..addAll(selected);
                              });
                            }
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          '年神煞（仅详情显示）',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '太岁、官符沿用上方开关；其余神煞可单独开启，不参与结果过滤',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('匹配来源'),
                          subtitle: Text(
                            _formatSelectedSources(
                              localNianShenShaSources,
                              const ['年吊替', '月吊替', '日吊替'],
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final selected = await _showSourcePickerDialog(
                              context: ctx,
                              title: '年神煞匹配来源',
                              initialSources: localNianShenShaSources,
                              options: const ['年吊替', '月吊替', '日吊替'],
                            );
                            if (selected != null) {
                              setDialogState(() {
                                localNianShenShaSources
                                  ..clear()
                                  ..addAll(selected);
                              });
                            }
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('年神煞匹配完整干支'),
                          subtitle: Text(
                            localNianShenShaCompareFullGanzhi
                                ? '开启：使用五虎遁天干与地支完整匹配'
                                : '关闭：只匹配地支',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localNianShenShaCompareFullGanzhi,
                          onChanged: (value) => setDialogState(
                            () => localNianShenShaCompareFullGanzhi = value,
                          ),
                        ),
                        for (final name in const [
                          '太阳',
                          '丧门',
                          '太阴',
                          '死符',
                          '岁破',
                          '龙德',
                          '白虎',
                          '福德',
                          '吊客',
                          '病符',
                        ])
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(name),
                            value: localEnabledNianShenSha.contains(name),
                            onChanged: (value) => setDialogState(() {
                              if (value) {
                                localEnabledNianShenSha.add(name);
                              } else {
                                localEnabledNianShenSha.remove(name);
                              }
                            }),
                          ),
                        const Divider(height: 24),
                        const Text(
                          '贵人',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          '按年命组的年柱、日柱、命宫及择吉年柱，以贵人表定地支，再由用神天干通过五虎遁配出完整干支',
                          style: TextStyle(
                            fontSize: 11,
                            color: SuiyiPalette.of(context).quiet,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('阴贵'),
                          subtitle: Text(
                            localEnableYinGui ? '显示命中的阴贵标签' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableYinGui,
                          onChanged: (v) =>
                              setDialogState(() => localEnableYinGui = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('阳贵'),
                          subtitle: Text(
                            localEnableYangGui ? '显示命中的阳贵标签' : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableYangGui,
                          onChanged: (v) =>
                              setDialogState(() => localEnableYangGui = v),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('阴贵阳贵按整个干支比较'),
                          subtitle: Text(
                            localGuiRenCompareFullGanzhi
                                ? '开启：天干地支必须完全一致'
                                : '关闭：只比较地支',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localGuiRenCompareFullGanzhi,
                          onChanged: (v) => setDialogState(
                            () => localGuiRenCompareFullGanzhi = v,
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('贵人在巽、乾宫不计'),
                          subtitle: Text(
                            localExcludeGuiRenInQianXunPalaces
                                ? '开启：贵人落在巽宫或乾宫时不显示'
                                : '关闭：巽宫、乾宫也参与贵人匹配',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localExcludeGuiRenInQianXunPalaces,
                          onChanged: (value) => setDialogState(
                            () => localExcludeGuiRenInQianXunPalaces = value,
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('匹配来源'),
                          subtitle: Text(
                            _formatSelectedSources(localGuiRenSources, const [
                              '年吊替',
                              '月吊替',
                              '日吊替',
                              '时吊替',
                            ]),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final selected = await _showSourcePickerDialog(
                              context: ctx,
                              title: '贵人匹配来源',
                              initialSources: localGuiRenSources,
                              options: const ['年吊替', '月吊替', '日吊替', '时吊替'],
                            );
                            if (selected != null) {
                              setDialogState(() {
                                localGuiRenSources
                                  ..clear()
                                  ..addAll(selected);
                              });
                            }
                          },
                        ),
                        const Divider(height: 24),
                        const Text(
                          '天星吉神',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('黄道静盘日三合、对照山'),
                          subtitle: Text(
                            localEnableTianXingSanHeOpposite
                                ? '开启：方位必须属于日的本山、对照山或两个三合山'
                                : '关闭：全部吊替吉山均可进入后续天星匹配',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableTianXingSanHeOpposite,
                          onChanged: (value) => setDialogState(
                            () => localEnableTianXingSanHeOpposite = value,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          '四柱吉神',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('三合局'),
                          subtitle: Text(
                            localEnableSanHeJu
                                ? '四柱地支成寅午戌、亥卯未、巳酉丑或申子辰时显示'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableSanHeJu,
                          onChanged: (v) =>
                              setDialogState(() => localEnableSanHeJu = v),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: localBaZhaiSittingGua,
                          decoration: const InputDecoration(
                            labelText: '八宅归藏·坐卦宫',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                          items: baZhaiGuaCodes.keys
                              .map(
                                (gua) => DropdownMenuItem<String>(
                                  value: gua,
                                  child: Text(gua),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(
                                () => localBaZhaiSittingGua = value,
                              );
                            }
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('八宅归藏使用命卦'),
                          subtitle: Text(
                            localBaZhaiUseMingGua
                                ? (_selectedBaZhaiMingGuaCode().isEmpty
                                      ? '当前年命组无有效出生真太阳时，命卦不参与'
                                      : '当前命卦：${guaNameFromCode(_selectedBaZhaiMingGuaCode())}')
                                : '关闭：仅使用时卦、方卦、坐卦',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localBaZhaiUseMingGua,
                          onChanged: (value) => setDialogState(
                            () => localBaZhaiUseMingGua = value,
                          ),
                        ),
                        const Divider(height: 24),
                        const Text(
                          '节气吉神',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('尊帝二星'),
                          subtitle: Text(
                            localEnableZunDiStars
                                ? '按当前节气对应的二十四山分别显示帝星、尊星'
                                : '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: SuiyiPalette.of(context).quiet,
                            ),
                          ),
                          value: localEnableZunDiStars,
                          onChanged: (v) =>
                              setDialogState(() => localEnableZunDiStars = v),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                if (localEnableOverflowLevelLimit &&
                    localOverflowCountThreshold < 1) {
                  _showSnack('触发数量 n 必须输入正整数');
                  return;
                }
                if (localLuMaSources.isEmpty ||
                    localPeachSources.isEmpty ||
                    localPeachYongShenSources.isEmpty ||
                    localTianYueDeSources.isEmpty ||
                    localSuiDeSources.isEmpty ||
                    localGuiRenSources.isEmpty ||
                    localNianShenShaSources.isEmpty ||
                    ((localEnableHongLuan || localEnableTianXi) &&
                        (localHongLuanTianXiSources.isEmpty ||
                            localHongLuanTianXiYongShenSources.isEmpty))) {
                  _showSnack('已启用神煞的吊替及四用神来源至少各选一个');
                  return;
                }
                setState(() {
                  _categoryThreshold = localThreshold;
                  _enableOverflowLevelLimit = localEnableOverflowLevelLimit;
                  _overflowCountThreshold = localOverflowCountThreshold;
                  _overflowMinimumLevel = localOverflowMinimumLevel;
                  _debugEnabled = localDebug;
                  _onlyShowWuZhuDuMatch = localOnlyWuZhuDu;
                  _wuZhuDuUseMountainMode = localWuZhuDuUseMountainMode;
                  _enableTaiSui = localEnableTaiSui;
                  _enableNianPo = localEnableNianPo;
                  _enableTianGuanFu = localEnableTianGuanFu;
                  _enableDiGuanFu = localEnableDiGuanFu;
                  _enableWuJiDuTian = localEnableWuJiDuTian;
                  _enableDiaotiTaiSuiNianPo = localEnableDiaotiTaiSuiNianPo;
                  _enableDiaotiGuanFu = localEnableDiaotiGuanFu;
                  _enableZiBaiWuHuang = localEnableZiBaiWuHuang;
                  _enableMonthBingDing = localEnableMonthBingDing;
                  _enableYearBingDing = localEnableYearBingDing;
                  _enableMonthWuJiDuTian = localEnableMonthWuJiDuTian;
                  _enableWuZiSha = localEnableWuZiSha;
                  _enableChongYouSha = localEnableChongYouSha;
                  _enableDiaotiChongNianMing = localEnableDiaotiChongNianMing;
                  _enableYinFu = localEnableYinFu;
                  _enableLiShi = localEnableLiShi;
                  _enableTianJinShen = localEnableTianJinShen;
                  _enableDiJinShen = localEnableDiJinShen;
                  _enableSanSha = localEnableSanSha;
                  _enableLuoJiSunSameMountain = localEnableLuoJiSunSameMountain;
                  _enableDayPillarChongNianMing =
                      localEnableDayPillarChongNianMing;
                  _enableSiZhuDiZhiChong = localEnableSiZhuDiZhiChong;
                  _enableSiZhuTianGanChongDay = localEnableSiZhuTianGanChongDay;
                  _enableSiZhuDiZhiXingDay = localEnableSiZhuDiZhiXingDay;
                  _luMaEnabledSources = Set<String>.from(localLuMaSources);
                  _useTrueLuMa = localUseTrueLuMa;
                  _peachEnabledSources = Set<String>.from(localPeachSources);
                  _peachYongShenSources = Set<String>.from(
                    localPeachYongShenSources,
                  );
                  _enableHongLuan = localEnableHongLuan;
                  _enableTianXi = localEnableTianXi;
                  _hongLuanTianXiEnabledSources = Set<String>.from(
                    localHongLuanTianXiSources,
                  );
                  _hongLuanTianXiYongShenSources = Set<String>.from(
                    localHongLuanTianXiYongShenSources,
                  );
                  _healingPillarSources = Set<String>.from(
                    localHealingPillarSources,
                  );
                  _healingCompareFullGanzhi = localHealingCompareFullGanzhi;
                  _enableYinGui = localEnableYinGui;
                  _enableYangGui = localEnableYangGui;
                  _guiRenCompareFullGanzhi = localGuiRenCompareFullGanzhi;
                  _excludeGuiRenInQianXunPalaces =
                      localExcludeGuiRenInQianXunPalaces;
                  _guiRenEnabledSources = Set<String>.from(localGuiRenSources);
                  _enableSanHeJu = localEnableSanHeJu;
                  _enableZunDiStars = localEnableZunDiStars;
                  _enableTianXingSanHeOpposite =
                      localEnableTianXingSanHeOpposite;
                  _baZhaiSittingGua = localBaZhaiSittingGua;
                  _baZhaiUseMingGua = localBaZhaiUseMingGua;
                  _enabledNianShenSha = Set<String>.from(
                    localEnabledNianShenSha,
                  );
                  _nianShenShaEnabledSources = Set<String>.from(
                    localNianShenShaSources,
                  );
                  _tianYueDeEnabledSources = Set<String>.from(
                    localTianYueDeSources,
                  );
                  _suiDeEnabledSources = Set<String>.from(localSuiDeSources);
                  _nianShenShaCompareFullGanzhi =
                      localNianShenShaCompareFullGanzhi;
                });
                SharedPreferences.getInstance().then((prefs) {
                  prefs.setInt(_prefsKeyCategoryThreshold, localThreshold);
                  prefs.setBool(
                    _prefsKeyEnableOverflowLevelLimit,
                    _enableOverflowLevelLimit,
                  );
                  prefs.setInt(
                    _prefsKeyOverflowCountThreshold,
                    _overflowCountThreshold,
                  );
                  prefs.setInt(
                    _prefsKeyOverflowMinimumLevel,
                    _overflowMinimumLevel,
                  );
                  prefs.setBool(_prefsKeyDebugEnabled, localDebug);
                  prefs.setBool(_prefsKeyOnlyWuZhuDu, localOnlyWuZhuDu);
                  prefs.setBool(
                    _prefsKeyWuZhuDuUseMountainMode,
                    localWuZhuDuUseMountainMode,
                  );
                  prefs.setBool(_prefsKeyEnableTaiSui, _enableTaiSui);
                  prefs.setBool(_prefsKeyEnableNianPo, _enableNianPo);
                  prefs.setBool(_prefsKeyEnableTianGuanFu, _enableTianGuanFu);
                  prefs.setBool(_prefsKeyEnableDiGuanFu, _enableDiGuanFu);
                  prefs.setBool(_prefsKeyEnableWuJiDuTian, _enableWuJiDuTian);
                  prefs.setBool(
                    _prefsKeyEnableDiaotiTaiSuiNianPo,
                    _enableDiaotiTaiSuiNianPo,
                  );
                  prefs.setBool(
                    _prefsKeyEnableDiaotiGuanFu,
                    _enableDiaotiGuanFu,
                  );
                  prefs.setBool(
                    _prefsKeyEnableZiBaiWuHuang,
                    _enableZiBaiWuHuang,
                  );
                  prefs.setBool(
                    _prefsKeyEnableMonthBingDing,
                    _enableMonthBingDing,
                  );
                  prefs.setBool(
                    _prefsKeyEnableYearBingDing,
                    _enableYearBingDing,
                  );
                  prefs.setBool(
                    _prefsKeyEnableMonthWuJiDuTian,
                    _enableMonthWuJiDuTian,
                  );
                  prefs.setBool(_prefsKeyEnableWuZiSha, _enableWuZiSha);
                  prefs.setBool(_prefsKeyEnableChongYouSha, _enableChongYouSha);
                  prefs.setBool(
                    _prefsKeyEnableDiaotiChongNianMing,
                    _enableDiaotiChongNianMing,
                  );
                  prefs.setBool(_prefsKeyEnableYinFu, _enableYinFu);
                  prefs.setBool(_prefsKeyEnableLiShi, _enableLiShi);
                  prefs.setBool(_prefsKeyEnableTianJinShen, _enableTianJinShen);
                  prefs.setBool(_prefsKeyEnableDiJinShen, _enableDiJinShen);
                  prefs.setBool(_prefsKeyEnableSanSha, _enableSanSha);
                  prefs.setBool(
                    _prefsKeyEnableLuoJiSunSameMountain,
                    _enableLuoJiSunSameMountain,
                  );
                  prefs.setBool(
                    _prefsKeyEnableDayPillarChongNianMing,
                    _enableDayPillarChongNianMing,
                  );
                  prefs.setBool(
                    _prefsKeyEnableSiZhuDiZhiChong,
                    _enableSiZhuDiZhiChong,
                  );
                  prefs.setBool(
                    _prefsKeyEnableSiZhuTianGanChongDay,
                    _enableSiZhuTianGanChongDay,
                  );
                  prefs.setBool(
                    _prefsKeyEnableSiZhuDiZhiXingDay,
                    _enableSiZhuDiZhiXingDay,
                  );
                  prefs.setStringList(
                    _prefsKeyLuMaSources,
                    _luMaEnabledSources.toList(),
                  );
                  prefs.setBool(_prefsKeyUseTrueLuMa, _useTrueLuMa);
                  prefs.setStringList(
                    _prefsKeyPeachSources,
                    _peachEnabledSources.toList(),
                  );
                  prefs.setStringList(
                    _prefsKeyPeachYongShenSources,
                    _peachYongShenSources.toList(),
                  );
                  prefs.setBool(_prefsKeyEnableHongLuan, _enableHongLuan);
                  prefs.setBool(_prefsKeyEnableTianXi, _enableTianXi);
                  prefs.setStringList(
                    _prefsKeyHongLuanTianXiSources,
                    _hongLuanTianXiEnabledSources.toList(),
                  );
                  prefs.setStringList(
                    _prefsKeyHongLuanTianXiYongShenSources,
                    _hongLuanTianXiYongShenSources.toList(),
                  );
                  prefs.setStringList(
                    _prefsKeyHealingPillarSources,
                    _healingPillarSources.toList(),
                  );
                  prefs.setBool(
                    _prefsKeyHealingCompareFullGanzhi,
                    _healingCompareFullGanzhi,
                  );
                  prefs.setBool(_prefsKeyEnableYinGui, _enableYinGui);
                  prefs.setBool(_prefsKeyEnableYangGui, _enableYangGui);
                  prefs.setBool(
                    _prefsKeyGuiRenCompareFullGanzhi,
                    _guiRenCompareFullGanzhi,
                  );
                  prefs.setStringList(
                    _prefsKeyGuiRenSources,
                    _guiRenEnabledSources.toList(),
                  );
                  prefs.setBool(
                    _prefsKeyExcludeGuiRenInQianXunPalaces,
                    _excludeGuiRenInQianXunPalaces,
                  );
                  prefs.setBool(_prefsKeyEnableSanHeJu, _enableSanHeJu);
                  prefs.setBool(_prefsKeyEnableZunDiStars, _enableZunDiStars);
                  prefs.setBool(
                    _prefsKeyEnableTianXingSanHeOpposite,
                    _enableTianXingSanHeOpposite,
                  );
                  prefs.setString(_prefsKeyBaZhaiSittingGua, _baZhaiSittingGua);
                  prefs.setBool(_prefsKeyBaZhaiUseMingGua, _baZhaiUseMingGua);
                  prefs.setStringList(
                    _prefsKeyEnabledNianShenSha,
                    _enabledNianShenSha.toList(),
                  );
                  prefs.setStringList(
                    _prefsKeyNianShenShaSources,
                    _nianShenShaEnabledSources.toList(),
                  );
                  prefs.setStringList(
                    _prefsKeyTianYueDeSources,
                    _tianYueDeEnabledSources.toList(),
                  );
                  prefs.setStringList(
                    _prefsKeySuiDeSources,
                    _suiDeEnabledSources.toList(),
                  );
                  prefs.setBool(
                    _prefsKeyNianShenShaCompareFullGanzhi,
                    _nianShenShaCompareFullGanzhi,
                  );
                });
                // 重新过滤已有结果
                if (_results.isNotEmpty) {
                  _applyRankAndFilter(_results);
                }
                Navigator.pop(ctx);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  String _formatSourceSummary(Set<String> sources) {
    const order = ['年吊替', '月吊替', '日吊替', '时吊替'];
    return _formatSelectedSources(sources, order);
  }

  String _formatSelectedSources(Set<String> sources, List<String> order) {
    final selected = order.where(sources.contains).toList();
    return selected.isEmpty ? '未选择' : selected.join('、');
  }

  Future<Set<String>?> _showSourcePickerDialog({
    required BuildContext context,
    required String title,
    required Set<String> initialSources,
    List<String> options = const ['年吊替', '月吊替', '日吊替', '时吊替'],
  }) async {
    final local = Set<String>.from(initialSources);
    return showDialog<Set<String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(title),
          content: Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: options
                .map(
                  (option) => FilterChip(
                    label: Text(option),
                    selected: local.contains(option),
                    onSelected: (_) => setDialogState(
                      () => local.contains(option)
                          ? local.remove(option)
                          : local.add(option),
                    ),
                  ),
                )
                .toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('取消'),
            ),
            ElevatedButton(
              onPressed: () {
                if (local.isEmpty) {
                  _showSnack('至少选择一个来源');
                  return;
                }
                Navigator.pop(ctx, local);
              },
              child: const Text('确定'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _levelRow(
    BuildContext context,
    String level,
    String title,
    String desc,
  ) {
    final palette = SuiyiPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: palette.inkWater.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: Text(
              level,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  desc,
                  style: TextStyle(fontSize: 12, color: palette.quiet),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNianmingSection() => NianMingGroupSelector(
    initialGroupName: _selectedGroupName,
    showNianMingSelector: true,
    showManageButton: true,
    onGroupSelected: (g, _) => setState(() {
      _updateSelectedGroup(
        g,
        g.nianMings
            .where(
              (n) => (n['gan'] ?? '').isNotEmpty && (n['zhi'] ?? '').isNotEmpty,
            )
            .map((n) => Map<String, String>.from(n))
            .toList(),
      );
    }),
    onNianMingSelected: (_) {},
  );

  Widget _buildDateSection() => Card(
    child: Padding(
      padding: EdgeInsets.all(10.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '日期范围',
            style: TextStyle(
              fontSize: FontSizes.title.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            '开始',
            style: TextStyle(fontSize: 11.sp, color: SuiyiPalette.of(context).quiet),
          ),
          SizedBox(height: 4.h),
          UnifiedWheelDateField(
            value: _startDate,
            onChanged: (d) => setState(() => _startDate = d),
          ),
          SizedBox(height: 6.h),
          Text(
            '结束',
            style: TextStyle(fontSize: 11.sp, color: SuiyiPalette.of(context).quiet),
          ),
          SizedBox(height: 4.h),
          UnifiedWheelDateField(
            value: _endDate,
            onChanged: (d) => setState(() => _endDate = d),
          ),
        ],
      ),
    ),
  );

  Widget _buildDiaotiZaNumSection() => Card(
    child: Padding(
      padding: EdgeInsets.all(10.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '吊替匝数',
            style: TextStyle(
              fontSize: FontSizes.title.sp,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 40.h,
                  child: DropdownButtonFormField<int>(
                    value: _selectedZaNum,
                    isDense: true,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: InputLabels.zaNum,
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                    ),
                    items: [1, 2, 3]
                        .map(
                          (number) => DropdownMenuItem<int>(
                            value: number,
                            child: Text('$number 匝'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedZaNum = value ?? 1),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 40.h,
                  child: OutlinedButton(
                    onPressed: _showXiongSummaryDialog,
                    child: const Text('查看忌修方'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildLocationSection() {
    final cs = _cityList();
    return Card(
      child: Padding(
        padding: EdgeInsets.all(10.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '所在地',
              style: TextStyle(
                fontSize: FontSizes.title.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 6.h),
            Row(
              children: [
                Expanded(
                  child: _dd(
                    '省/直辖市',
                    _provinces,
                    _provinces.indexOf(_prov).clamp(0, _provinces.length - 1),
                    (v) => setState(() {
                      _prov = _provinces[v];
                      _city = _cityList().first;
                      _updateLocation();
                      _saveLocationPrefs();
                    }),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: _dd(
                    '市/区',
                    cs,
                    cs.indexOf(_city).clamp(0, cs.length - 1),
                    (v) => setState(() {
                      _city = cs[v];
                      _updateLocation();
                      _saveLocationPrefs();
                    }),
                  ),
                ),
              ],
            ),
            SizedBox(height: 6.h),
            Text(
              '经度 ${_lon.toStringAsFixed(2)}°  纬度 ${_lat.toStringAsFixed(2)}°',
              style: TextStyle(fontSize: 11.sp, color: SuiyiPalette.of(context).quiet),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dd(String lbl, List<String> items, int idx, ValueChanged<int> cb) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            lbl,
            style: TextStyle(fontSize: 11.sp, color: SuiyiPalette.of(context).quiet),
          ),
          SizedBox(
            height: 36.h,
            child: DropdownButtonFormField<int>(
              value: idx.clamp(0, items.length - 1),
              isDense: true,
              isExpanded: true,
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 0,
                ),
                border: OutlineInputBorder(),
              ),
              style: TextStyle(
                fontSize: 13.sp,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              items: List.generate(
                items.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(items[i], style: TextStyle(fontSize: 13.sp)),
                ),
              ),
              onChanged: (v) {
                if (v != null) cb(v);
              },
            ),
          ),
        ],
      );

  Widget _buildComputeButton() {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      height: 44.h,
      child: ElevatedButton.icon(
        onPressed: _isComputing ? null : _startCompute,
        icon: _isComputing
            ? SizedBox(
                width: 18.w,
                height: 18.h,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.onPrimary,
                ),
              )
            : const Icon(Icons.search),
        label: Text(
          _isComputing ? '计算中...' : '开始计算',
          style: TextStyle(fontSize: 16.sp),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
        ),
      ),
    );
  }

  Widget _buildProgressSection() => Card(
    child: Padding(
      padding: EdgeInsets.all(16.w),
      child: Column(
        children: [
          LinearProgressIndicator(value: _progressFraction),
          SizedBox(height: 8.h),
          Text(
            _progress,
            style: TextStyle(fontSize: 13.sp, color: SuiyiPalette.of(context).quiet),
          ),
        ],
      ),
    ),
  );

  Widget _buildNoMatchHint() {
    final palette = SuiyiPalette.of(context);
    return Container(
      margin: EdgeInsets.only(top: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: palette.ochre.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6.r),
        border: Border.all(color: palette.ochre.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '分类「$_selectedCategory」命中数要求过高（≥$_categoryThreshold），无匹配结果，已显示全部。请调小阈值。',
              style: TextStyle(fontSize: 11.sp, color: palette.ochre),
            ),
          ),
        ],
      ),
    );
  }

  /// 分类过滤栏
  Widget _buildFilterBar() {
    return Row(
      children: [
        Text(
          '星神分类:',
          style: TextStyle(fontSize: 13.sp, color: SuiyiPalette.of(context).quiet),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: SizedBox(
            height: 36.h,
            child: DropdownButtonFormField<String>(
              value: _categoryNames.contains(_selectedCategory)
                  ? _selectedCategory
                  : '全部',
              isDense: true,
              isExpanded: true,
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 0,
                ),
                border: OutlineInputBorder(),
              ),
              style: TextStyle(
                fontSize: 13.sp,
                color: Theme.of(context).colorScheme.onSurface,
              ),
              items: _categoryNames.map((c) {
                final count = _categoryCounts[c] ?? 0;
                final label = switch (c) {
                  _peachCategory ||
                  _hongLuanCategory ||
                  _tianXiCategory => '　$c',
                  _ => c,
                };
                return DropdownMenuItem(
                  value: c,
                  child: Text(
                    '$label ($count)',
                    style: TextStyle(fontSize: 13.sp),
                  ),
                );
              }).toList(),
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    _selectedCategory = v;
                  });
                  _applyRankAndFilter(_results, refreshCategoryCounts: false);
                }
              },
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          _categoryNoMatch
              ? '${_filteredResults.length}条 (未过滤)'
              : '${_filteredResults.length}条',
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }

  Map<String, int> _calculateCategoryCounts(List<ZejiResult> raw) =>
      countZejiCategories(
        raw: raw,
        categoryNames: _categoryNames,
        luMaCategory: _luMaCategory,
        peachBlossomCategory: _peachBlossomCategory,
        peachCategory: _peachCategory,
        hongLuanCategory: _hongLuanCategory,
        tianXiCategory: _tianXiCategory,
        healingCategory: _healingCategory,
        categoryData: _categoryData,
        categoryThreshold: _categoryThreshold,
        yongShenModel: _yongShenModel,
        nianMingList: _nianMingList,
        filterForDisplay: (results) =>
            _applyOverflowLevelLimitToDisplay(_applyWuZhuDuFilter(results)),
      );

  List<ZejiResult> _applyOverflowLevelLimitToDisplay(List<ZejiResult> results) {
    return applyOverflowLevelLimit(
      results,
      enabled: _enableOverflowLevelLimit,
      countThreshold: _overflowCountThreshold,
      minimumLevel: _overflowMinimumLevel,
    );
  }

  Color _levelColor(SuiyiPalette palette, int level) {
    switch (level) {
      case 6:
        return palette.indigo;
      case 5:
        return palette.violet;
      case 4:
        return palette.plum;
      case 3:
        return palette.adverse;
      case 2:
        return palette.ochre;
      default:
        return palette.quiet;
    }
  }

  String _levelLabel(int level) {
    switch (level) {
      case 6:
        return '6级';
      case 5:
        return '5级';
      case 4:
        return '4级';
      case 3:
        return '3级';
      case 2:
        return '2级';
      default:
        return '1级';
    }
  }

  Widget _buildResultCard(ZejiResult r) {
    final palette = SuiyiPalette.of(context);
    final levelColor = _levelColor(palette, r.level);
    final badges = _buildResultBadges(palette, r);
    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      child: InkWell(
        onTap: () => _showDetail(r),
        borderRadius: BorderRadius.circular(8.r),
        child: Padding(
          padding: EdgeInsets.all(12.w),
          child: Row(
            children: [
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: levelColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Center(
                  child: Text(
                    _levelLabel(r.level),
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      color: levelColor,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 90.w,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.time.month}/${r.time.day} ${r.time.hour.toString().padLeft(2, '0')}:${r.time.minute.toString().padLeft(2, '0')}${r.clockTime != null ? '  (钟表 ${r.clockTime!.hour.toString().padLeft(2, '0')}:${r.clockTime!.minute.toString().padLeft(2, '0')})' : ''}',
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                r.direction,
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  color: palette.quiet,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${r.degree.toStringAsFixed(1)}°  ${r.mountain}山',
                                style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              if (r.matchedStars.isNotEmpty)
                                Text(
                                  '吉星: ${r.matchedStars.join(', ')}',
                                  style: TextStyle(
                                    fontSize: 11.sp,
                                    color: palette.adverse,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (badges.isNotEmpty) ...[
                      SizedBox(height: 5.h),
                      Wrap(spacing: 4.w, runSpacing: 4.h, children: badges),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                width: 12.w,
                height: 12.w,
                decoration: BoxDecoration(
                  color: r.direction == '黄道静盘'
                      ? palette.ochre
                      : palette.inkWater,
                  shape: BoxShape.circle,
                ),
              ),
              SizedBox(width: 8.w),
              Icon(Icons.chevron_right, color: palette.faded, size: 20.sp),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildResultBadges(SuiyiPalette palette, ZejiResult r) {
    return buildResultBadgeSpecs(r, palette)
        .map(
          (spec) => Container(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: spec.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4.r),
            ),
            child: Text(
              spec.text,
              style: TextStyle(
                fontSize: 9.sp,
                color: spec.color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        )
        .toList();
  }
}

// ===================================================================
// 详情页
// ===================================================================

class _DetailPage extends StatelessWidget {
  final ZejiResult result;
  final ShenJsonModel? yongShenModel;
  final double latitude, longitude;
  final Map<String, dynamic>? tianXingData;
  final List<Map<String, String>> nianMingList;
  final List<String> wuZhuDuHitTexts;
  static const List<String> _diaotiLabels = [
    '巽四',
    '离九',
    '坤二',
    '震三',
    '中五',
    '兑七',
    '艮八',
    '坎一',
    '乾六',
  ];
  const _DetailPage({
    required this.result,
    this.yongShenModel,
    this.tianXingData,
    required this.latitude,
    required this.longitude,
    required this.nianMingList,
    this.wuZhuDuHitTexts = const <String>[],
  });

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${result.time.month}月${result.time.day}日 ${result.time.hour}:${result.time.minute.toString().padLeft(2, '0')}${result.clockTime != null ? '  (钟表 ${result.clockTime!.hour.toString().padLeft(2, '0')}:${result.clockTime!.minute.toString().padLeft(2, '0')})' : ''}',
        ),
      ),
      body: LayoutBuilder(
        builder: (context, cts) => SingleChildScrollView(
          padding: EdgeInsets.all(16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SecTitle(
                '${result.degree.toStringAsFixed(1)}° ${result.mountain}山  ${result.direction}',
              ),
              _buildYueTianDeBadges(palette),
              SizedBox(height: 16.h),
              _buildSizhu(palette),
              SizedBox(height: 20.h),
              _SecTitle('吊、替情况'),
              SizedBox(height: 10.h),
              _buildDiaotiGrid(
                palette,
                '年柱 (${result.yearGanzhi})',
                result.yearDiaotiGanzhi,
                result.yearTiGanzhi,
              ),
              SizedBox(height: 12.h),
              _buildDiaotiGrid(
                palette,
                '月柱 (${result.monthGanzhi})',
                result.monthDiaotiGanzhi,
                result.monthTiGanzhi,
              ),
              SizedBox(height: 12.h),
              _buildDiaotiGrid(
                palette,
                '日柱 (${result.dayGanzhi})',
                result.dayDiaotiGanzhi,
                result.dayTiGanzhi,
              ),
              SizedBox(height: 12.h),
              _buildDiaotiGrid(
                palette,
                '时柱 (${result.hourGanzhi})',
                result.hourDiaotiGanzhi,
                result.hourTiGanzhi,
              ),
              SizedBox(height: 20.h),
              _SecTitle('目标方位天体'),
              SizedBox(height: 10.h),
              _buildStarsAtDegree(palette),
              SizedBox(height: 20.h),
              _SecTitle('星神情况'),
              SizedBox(height: 10.h),
              _buildXingshenInfo(palette),
            ],
          ),
        ),
      ),
    );
  }

  /// 显示月德/天德命中标记
  Widget _buildYueTianDeBadges(SuiyiPalette palette) {
    final specs = buildDetailBadgeSpecs(result, palette);
    final badges = specs.map((spec) => _badge(spec.text, spec.color)).toList();
    if (badges.isEmpty) return const SizedBox();
    return Padding(
      padding: EdgeInsets.only(top: 8.h),
      child: Wrap(spacing: 8.w, runSpacing: 6.h, children: badges),
    );
  }

  Widget _badge(String text, Color color) => Container(
    margin: EdgeInsets.only(right: 8.w),
    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(4.r),
      border: Border.all(color: color),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13.sp,
        fontWeight: FontWeight.bold,
        color: color,
      ),
    ),
  );

  Widget _buildSizhu(SuiyiPalette palette) => Card(
    child: Padding(
      padding: EdgeInsets.all(14.w),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _pillar(palette, '年', result.yearGanzhi),
          _pillar(palette, '月', result.monthGanzhi),
          _pillar(palette, '日', result.dayGanzhi),
          _pillar(palette, '时', result.hourGanzhi),
        ],
      ),
    ),
  );

  Widget _pillar(SuiyiPalette palette, String l, String g) => Column(
    children: [
      Text(
        l,
        style: TextStyle(fontSize: 12.sp, color: palette.quiet),
      ),
      SizedBox(height: 4.h),
      Text(
        g,
        style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold),
      ),
    ],
  );

  Widget _buildDiaotiGrid(
    SuiyiPalette palette,
    String title,
    List<String> diaoGanzhi,
    List<String> tiGanzhi,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w500,
                  color: palette.mutedInk,
                ),
              ),
            ),
            _diaotiLayerLegend('吊', palette.adverse),
            SizedBox(width: 8.w),
            _diaotiLayerLegend('替', palette.favorable),
          ],
        ),
        SizedBox(height: 6.h),
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: palette.rule),
              borderRadius: BorderRadius.circular(6.r),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5.r),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 0,
                  mainAxisSpacing: 0,
                ),
                itemCount: 9,
                itemBuilder: (_, i) => Container(
                  decoration: BoxDecoration(
                    color: i == 4
                        ? palette.gold.withValues(alpha: 0.22)
                        : Colors.transparent,
                    border: Border.all(
                      color: palette.rule.withValues(alpha: 0.65),
                    ),
                  ),
                  child: _buildDiaotiCell(
                    palette,
                    i,
                    i < diaoGanzhi.length ? diaoGanzhi[i] : '',
                    i < tiGanzhi.length ? tiGanzhi[i] : '',
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _diaotiLayerLegend(String label, Color color) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8.w,
        height: 8.w,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      SizedBox(width: 3.w),
      Text(
        label,
        style: TextStyle(fontSize: 11.sp, color: color),
      ),
    ],
  );

  Widget _buildDiaotiCell(
    SuiyiPalette palette,
    int index,
    String diaoCell,
    String tiCell,
  ) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 3.h),
      child: Column(
        children: [
          Text(
            _diaotiLabels[index],
            style: TextStyle(fontSize: 10.sp, color: palette.quiet),
          ),
          SizedBox(height: 2.h),
          Expanded(
            child: _buildDiaotiLayer(
              label: '吊',
              cell: diaoCell,
              color: palette.adverse,
            ),
          ),
          Container(
            height: 1,
            margin: EdgeInsets.symmetric(vertical: 2.h),
            color: palette.rule,
          ),
          Expanded(
            child: _buildDiaotiLayer(
              label: '替',
              cell: tiCell,
              color: palette.favorable,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiaotiLayer({
    required String label,
    required String cell,
    required Color color,
  }) {
    final items = splitDiaotiCell(cell);
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 2.w, vertical: 1.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(3.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 8.sp,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(width: 2.w),
          Expanded(
            child: items.isEmpty
                ? const SizedBox()
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: items
                          .map(
                            (item) => FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStarsAtDegree(SuiyiPalette palette) {
    final targetMtn = result.mountain; // 直接使用结果中的山名（已是盘面坐标系）
    double toChartDeg(double d) => ((315.0 - d) % 360.0 + 360.0) % 360.0;
    final bodiesNearby = <String, Map<String, dynamic>>{};

    for (final e in result.planetLongitudes.entries) {
      if (degreeToMountain(toChartDeg(e.value)) == targetMtn) {
        bodiesNearby.putIfAbsent(e.key, () => {});
        bodiesNearby[e.key]!['ecl'] = e.value;
      }
    }
    for (final e in result.planetAzimuths.entries) {
      if (degreeToMountain(e.value) == targetMtn) {
        bodiesNearby.putIfAbsent(e.key, () => {});
        bodiesNearby[e.key]!['az'] = e.value;
      }
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: palette.adverse.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(6.r),
              ),
              child: Text(
                '目标方位: ${result.degree.toStringAsFixed(1)}° ${result.mountain}山',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: palette.adverse,
                ),
              ),
            ),
            if (wuZhuDuHitTexts.isNotEmpty) ...[
              SizedBox(height: 8.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: palette.jade.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  '本方位命中五主度：${wuZhuDuHitTexts.join('、')}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: palette.jade,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (result.hitYaoStars.isNotEmpty) ...[
              SizedBox(height: 12.h),
              _SecTitle('命中星宿/曜星'),
              SizedBox(height: 8.h),
              ...result.hitYaoStars.entries.map((entry) {
                return Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.w,
                      vertical: 8.h,
                    ),
                    decoration: BoxDecoration(
                      color: palette.mutedInk.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          entry.value.join('、'),
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: palette.jade,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
            SizedBox(height: 10.h),
            if (bodiesNearby.isEmpty)
              Text(
                '$targetMtn 山内无七曜天体',
                style: TextStyle(fontSize: 12.sp, color: palette.quiet),
              )
            else ...[
              Text(
                '附近天体:',
                style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 6.h),
              ...bodiesNearby.entries.map((entry) {
                final body = entry.key;
                final pos = entry.value;
                final eclDeg = pos['ecl'] as double?;
                final azDeg = pos['az'] as double?;
                return Padding(
                  padding: EdgeInsets.only(bottom: 8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 3.h,
                        ),
                        decoration: BoxDecoration(
                          color: palette.mutedInk.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4.r),
                        ),
                        child: Text(
                          body,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (eclDeg != null)
                        Padding(
                          padding: EdgeInsets.only(top: 2.h, left: 8.w),
                          child: Text(
                            '黄道 ${toChartDeg(eclDeg).toStringAsFixed(2)}° ${degreeToMountain(toChartDeg(eclDeg))}山',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: palette.ochre,
                            ),
                          ),
                        ),
                      if (azDeg != null)
                        Padding(
                          padding: EdgeInsets.only(top: 2.h, left: 8.w),
                          child: Text(
                            '地平 ${azDeg.toStringAsFixed(2)}° ${degreeToMountain(azDeg)}山',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: palette.inkWater,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              SizedBox(height: 14.h),
              if (tianXingData != null && nianMingList.isNotEmpty) ...[
                Text(
                  '各年命对应曜星:',
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 6.h),
                ...nianMingList.map((nm) {
                  final nmGz = '${nm['gan'] ?? ''}${nm['zhi'] ?? ''}';
                  if (nmGz.length < 2) return const SizedBox();
                  final entry = tianXingData!['${nmGz}化曜'];
                  final bodyYaoList = <Map<String, dynamic>>[];
                  if (entry != null) {
                    for (final star in (entry['main_stars'] as List? ?? [])) {
                      if (star is Map) {
                        final body = star['celestial_body']?.toString() ?? '';
                        if (bodiesNearby.containsKey(body)) {
                          bodyYaoList.add({
                            'body': body,
                            'yao': star['yao_stars'] ?? [],
                          });
                        }
                      }
                    }
                  }
                  if (bodyYaoList.isEmpty) return const SizedBox();
                  return Padding(
                    padding: EdgeInsets.only(bottom: 10.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: palette.violet.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4.r),
                          ),
                          child: Text(
                            '年命 $nmGz',
                            style: TextStyle(
                              fontSize: 14.sp,
                              fontWeight: FontWeight.bold,
                              color: palette.violet,
                            ),
                          ),
                        ),
                        SizedBox(height: 4.h),
                        ...bodyYaoList.map(
                          (b) => Padding(
                            padding: EdgeInsets.only(left: 12.w, bottom: 4.h),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 6.w,
                                    vertical: 2.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.mutedInk.withValues(
                                      alpha: 0.1,
                                    ),
                                    borderRadius: BorderRadius.circular(3.r),
                                  ),
                                  child: Text(
                                    b['body'] as String,
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: palette.mutedInk,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 4.w),
                                Expanded(
                                  child: Text(
                                    (b['yao'] as List).cast<String>().join('、'),
                                    style: TextStyle(
                                      fontSize: 12.sp,
                                      color: palette.favorable,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildXingshenInfo(SuiyiPalette palette) {
    if (yongShenModel == null)
      return Text(
        '星神数据未加载',
        style: TextStyle(fontSize: 13.sp, color: palette.quiet),
      );

    // 目标宫位的干支
    final targetPalace = mountainToPalace(result.mountain);
    final targetIdx =
        (targetPalace >= 1 && targetPalace <= 9 && targetPalace != 5)
        ? (_palaceToDisplay[targetPalace] ?? 4)
        : -1;
    final targetGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.yearDiaotiGanzhi.length)
        ...splitDiaotiCell(result.yearDiaotiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.monthDiaotiGanzhi.length)
        ...splitDiaotiCell(result.monthDiaotiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.dayDiaotiGanzhi.length)
        ...splitDiaotiCell(result.dayDiaotiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.hourDiaotiGanzhi.length)
        ...splitDiaotiCell(result.hourDiaotiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.yearTiGanzhi.length)
        ...splitDiaotiCell(result.yearTiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.monthTiGanzhi.length)
        ...splitDiaotiCell(result.monthTiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.dayTiGanzhi.length)
        ...splitDiaotiCell(result.dayTiGanzhi[targetIdx]),
      if (targetIdx >= 0 && targetIdx < result.hourTiGanzhi.length)
        ...splitDiaotiCell(result.hourTiGanzhi[targetIdx]),
    };
    final targetYearGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.yearDiaotiGanzhi.length)
        ...splitDiaotiCell(result.yearDiaotiGanzhi[targetIdx]),
    };
    final targetMonthGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.monthDiaotiGanzhi.length)
        ...splitDiaotiCell(result.monthDiaotiGanzhi[targetIdx]),
    };
    final targetDayDiaoGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.dayDiaotiGanzhi.length)
        ...splitDiaotiCell(result.dayDiaotiGanzhi[targetIdx]),
    };
    final targetHourDiaoGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.hourDiaotiGanzhi.length)
        ...splitDiaotiCell(result.hourDiaotiGanzhi[targetIdx]),
    };
    final targetYearTiGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.yearTiGanzhi.length)
        ...splitDiaotiCell(result.yearTiGanzhi[targetIdx]),
    };
    final targetMonthTiGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.monthTiGanzhi.length)
        ...splitDiaotiCell(result.monthTiGanzhi[targetIdx]),
    };
    final targetDayTiGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.dayTiGanzhi.length)
        ...splitDiaotiCell(result.dayTiGanzhi[targetIdx]),
    };
    final targetHourTiGzSet = <String>{
      if (targetIdx >= 0 && targetIdx < result.hourTiGanzhi.length)
        ...splitDiaotiCell(result.hourTiGanzhi[targetIdx]),
    };
    final dayHourSet = <String>{
      if (result.dayGanzhi.isNotEmpty) result.dayGanzhi,
      if (result.hourGanzhi.isNotEmpty) result.hourGanzhi,
    };

    final allGz = <String>{};
    for (final gz in result.yearDiaotiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.monthDiaotiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.dayDiaotiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.hourDiaotiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.yearTiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.monthTiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.dayTiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    for (final gz in result.hourTiGanzhi) {
      allGz.addAll(splitDiaotiCell(gz));
    }
    // 日时柱本身也可能是星神（对应4级）
    if (result.dayGanzhi.isNotEmpty) allGz.add(result.dayGanzhi);
    if (result.hourGanzhi.isNotEmpty) allGz.add(result.hourGanzhi);
    if (allGz.isEmpty)
      return Text(
        '无干支数据',
        style: TextStyle(fontSize: 13.sp, color: palette.quiet),
      );

    final extNianMing2 = buildExtendedNianMing(nianMingList, result);
    final nmStars = <String, Map<String, List<String>>>{};
    for (final nm in extNianMing2) {
      final nmGz = '${nm['gan'] ?? ''}${nm['zhi'] ?? ''}';
      if (nmGz.length < 2) continue;
      for (final gz in allGz) {
        final mr = XingshenDisplayUtils.matchXingshen(
          extNianMing2,
          yongShenModel,
          gz,
        );
        for (int i = 0; i < mr.count; i++) {
          if (mr.nianMingList[i] == nmGz) {
            nmStars
                .putIfAbsent(nmGz, () => {})
                .putIfAbsent(gz, () => [])
                .add(mr.xingShenList[i]);
          }
        }
      }
    }

    if (nmStars.isEmpty)
      return Text(
        '该时刻无星神匹配',
        style: TextStyle(fontSize: 13.sp, color: palette.quiet),
      );

    final rows = <Widget>[];
    for (final nmEntry in nmStars.entries) {
      final nmGz = nmEntry.key;
      final gzMap = nmEntry.value;

      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: palette.violet.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4.r),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.person, size: 14.sp, color: palette.violet),
                SizedBox(width: 4.w),
                Text(
                  '年命 $nmGz',
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.bold,
                    color: palette.violet,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      for (final gzEntry in gzMap.entries) {
        final gz = gzEntry.key;
        final stars = gzEntry.value;
        final isTarget = targetGzSet.contains(gz) || dayHourSet.contains(gz);
        if (!isTarget) continue;
        const maxShow = 5;
        final overflow = stars.length > maxShow;

        final fromDay = result.dayGanzhi == gz;
        final fromHour = result.hourGanzhi == gz;
        rows.add(
          _XingshenRow(
            gz: gz,
            stars: stars,
            isTarget: isTarget,
            overflow: overflow,
            maxShow: maxShow,
            fromYear: targetYearGzSet.contains(gz),
            fromMonth: targetMonthGzSet.contains(gz),
            fromDayDiao: targetDayDiaoGzSet.contains(gz),
            fromHourDiao: targetHourDiaoGzSet.contains(gz),
            fromYearTi: targetYearTiGzSet.contains(gz),
            fromMonthTi: targetMonthTiGzSet.contains(gz),
            fromDayTi: targetDayTiGzSet.contains(gz),
            fromHourTi: targetHourTiGzSet.contains(gz),
            fromDay: fromDay,
            fromHour: fromHour,
          ),
        );
      }
    }

    return Card(
      child: Padding(
        padding: EdgeInsets.all(14.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: rows,
        ),
      ),
    );
  }
}

// ---- 星神行 ----
class _XingshenRow extends StatelessWidget {
  final String gz;
  final List<String> stars;
  final bool isTarget;
  final bool overflow;
  final int maxShow;
  final bool fromYear;
  final bool fromMonth;
  final bool fromDay;
  final bool fromHour;
  final bool fromDayDiao;
  final bool fromHourDiao;
  final bool fromYearTi;
  final bool fromMonthTi;
  final bool fromDayTi;
  final bool fromHourTi;
  const _XingshenRow({
    required this.gz,
    required this.stars,
    required this.isTarget,
    required this.overflow,
    required this.maxShow,
    required this.fromYear,
    required this.fromMonth,
    this.fromDay = false,
    this.fromHour = false,
    this.fromDayDiao = false,
    this.fromHourDiao = false,
    this.fromYearTi = false,
    this.fromMonthTi = false,
    this.fromDayTi = false,
    this.fromHourTi = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = SuiyiPalette.of(context);
    final displayStars = stars;

    final fromYear = this.fromYear;
    final fromMonth = this.fromMonth;
    final fromDay = this.fromDay;
    final fromHour = this.fromHour;
    final tiLabels = <String>[
      if (fromYearTi) '年替',
      if (fromMonthTi) '月替',
      if (fromDayTi) '日替',
      if (fromHourTi) '时替',
    ];
    String srcLabel;
    Color srcColor;
    if (tiLabels.isNotEmpty) {
      srcLabel = tiLabels.join('/');
      srcColor = palette.tan;
    } else if (fromDay || fromHour) {
      srcLabel = (fromDay && fromHour) ? '日时' : (fromDay ? '日' : '时');
      srcColor = palette.violet;
    } else if (fromDayDiao || fromHourDiao) {
      srcLabel = fromDayDiao && fromHourDiao
          ? '日吊/时吊'
          : (fromDayDiao ? '日吊' : '时吊');
      srcColor = palette.jade;
    } else if (fromYear && fromMonth) {
      srcLabel = '年月';
      srcColor = palette.adverse;
    } else if (fromYear) {
      srcLabel = '年';
      srcColor = palette.ochre;
    } else {
      srcLabel = '月';
      srcColor = palette.inkWater;
    }

    return Padding(
      padding: EdgeInsets.only(left: 12.w, bottom: 4.h),
      child: Container(
        padding: EdgeInsets.all(6.w),
        decoration: BoxDecoration(
          color: isTarget
              ? palette.adverse.withValues(alpha: 0.08)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(4.r),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: (fromYear && fromMonth)
                    ? palette.adverse.withValues(alpha: 0.15)
                    : (fromYear
                          ? palette.ochre.withValues(alpha: 0.15)
                          : palette.inkWater.withValues(alpha: 0.15)),
                borderRadius: BorderRadius.circular(3.r),
              ),
              child: Text(
                srcLabel,
                style: TextStyle(
                  fontSize: 10.sp,
                  fontWeight: FontWeight.bold,
                  color: srcColor,
                ),
              ),
            ),
            SizedBox(width: 4.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
              decoration: BoxDecoration(
                color: palette.mutedInk.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(3.r),
              ),
              child: Text(
                (fromDay || fromHour)
                    ? gz
                    : (tiLabels.isNotEmpty ? '替 $gz' : '吊 $gz'),
                style: TextStyle(fontSize: 12.sp, color: palette.mutedInk),
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: Text(
                displayStars.join('、'),
                style: TextStyle(fontSize: 12.sp, color: palette.favorable),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _XiongDaySummary {
  final String ganzhiLabel;
  final List<String> texts;
  final List<String> dayWuHuangTexts;

  const _XiongDaySummary({
    required this.ganzhiLabel,
    required this.texts,
    required this.dayWuHuangTexts,
  });
}

class _XiongDailyWuHuang {
  final DateTime date;
  final String ganzhiLabel;
  final List<String> texts;

  const _XiongDailyWuHuang({
    required this.date,
    required this.ganzhiLabel,
    required this.texts,
  });
}

class _XiongSummaryPeriod {
  final DateTime start;
  DateTime end;
  final String startGanzhiLabel;
  String endGanzhiLabel;
  final List<String> texts;
  final String key;

  _XiongSummaryPeriod({
    required this.start,
    required this.end,
    required this.startGanzhiLabel,
    required this.endGanzhiLabel,
    required this.texts,
    required this.key,
  });
}

class _SecTitle extends StatelessWidget {
  final String text;
  const _SecTitle(this.text);
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(8.r),
      border: Border(
        left: BorderSide(
          color: Theme.of(context).colorScheme.primary,
          width: 3.w,
        ),
      ),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: FontSizes.title.sp,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
