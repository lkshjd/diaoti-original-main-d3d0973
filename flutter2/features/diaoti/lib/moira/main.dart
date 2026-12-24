// Moira Flutter - 天星择日
library main;

import 'package:geolocator/geolocator.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants.dart';
import 'core/cities.dart';
import 'core/geomag.dart';
import 'core/bazi.dart';
import 'core/swisseph.dart'; // only for sweTimeEqu in info overlay
import '../services/python_ephemeris.dart';
import 'models/chart_data.dart';
import 'models/chart_mode.dart';
import 'renderer/chart_painter.dart';
import '../widgets/wheel_date_time_picker.dart';
import '../theme/diaoti_theme.dart';

void main() => runApp(const MoiraApp());

typedef MoiraEphemerisComputer =
    Future<List<MoiraPlanetResult>> Function(List<BatchRequest> requests);

class MoiraApp extends StatelessWidget {
  const MoiraApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '天星择日',
      debugShowCheckedModeBanner: false,
      theme: DiaotiTheme.lightTheme,
      home: const ChartPage(),
    );
  }
}

class ChartPage extends StatefulWidget {
  const ChartPage({
    super.key,
    this.initialChartReady = false,
    this.ephemerisComputer,
  });

  @visibleForTesting
  final bool initialChartReady;

  @visibleForTesting
  final MoiraEphemerisComputer? ephemerisComputer;

  @override
  State<ChartPage> createState() => _ChartPageState();
}

class _ChartPageState extends State<ChartPage> {
  static const String _prefsKeyProv = 'moira.location.prov';
  static const String _prefsKeyCity = 'moira.location.city';
  static const String _prefsKeyLon = 'moira.location.lon';
  static const String _prefsKeyLat = 'moira.location.lat';
  final _data = ChartData();
  final _eph = SwissEph();
  final TransformationController _chartTransform = TransformationController();
  bool _chartReady = false;
  bool _isComputing = false;
  String? _computeError;
  String _zone = 'Asia/Shanghai';
  double _lon = 116.40, _lat = 39.90;
  late int _y, _m, _d, _h, _min;
  String _prov = '直辖市', _city = '北京';
  final _mountainCtrl = TextEditingController();
  final _magCtrl = TextEditingController();
  double _mountainDeg = 0.0;
  int _dayChoice = 0;

  // Hover tracking for planet labels
  PlanetHitInfo? _hoveredPlanet;
  Offset? _mousePosition;

  static const _months = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '8',
    '9',
    '10',
    '11',
    '12',
  ];
  static final _years = List<String>.generate(
    201,
    (i) => (1900 + i).toString(),
  );
  static final _days = List<String>.generate(31, (i) => (i + 1).toString());
  static final _hours = List<String>.generate(24, (i) => i.toString());
  static final _mins = List<String>.generate(
    60,
    (i) => i.toString().padLeft(2, '0'),
  );
  final _zoneLabel = {
    'Asia/Shanghai': 'UTC+8',
    'Asia/Hong_Kong': 'UTC+8',
    'Asia/Macau': 'UTC+8',
    'Asia/Taipei': 'UTC+8',
  };

  @override
  void initState() {
    super.initState();
    _chartReady = widget.initialChartReady;
    _hoveredPlanet = null;
    _mousePosition = null;
    final now = DateTime.now();
    _y = now.year;
    _m = now.month;
    _d = now.day;
    _h = now.hour;
    _min = now.minute;
    _loadSavedLocation().then((_) {
      _updateMag();
      _initLocation();
    });
  }

  @override
  void dispose() {
    _chartTransform.dispose();
    _mountainCtrl.dispose();
    _magCtrl.dispose();
    super.dispose();
  }

  void _updateMag() {
    final decl = getMagneticShift([_y, _m, _d], _lon, _lat);
    _magCtrl.text = decl.toStringAsFixed(2) + '\u00b0';
    _data.setMagneticShift(decl, 'WMM');
  }

  Future<void> _loadSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prov = prefs.getString(_prefsKeyProv) ?? _prov;
      _city = prefs.getString(_prefsKeyCity) ?? _city;
      _lon = prefs.getDouble(_prefsKeyLon) ?? _lon;
      _lat = prefs.getDouble(_prefsKeyLat) ?? _lat;
      final cities = _cityList(_prov);
      if (!cities.contains(_city) && cities.isNotEmpty) {
        _city = cities.first;
      }
    });
    _syncLocationFromCity();
  }

  Future<void> _saveLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyProv, _prov);
    await prefs.setString(_prefsKeyCity, _city);
    await prefs.setDouble(_prefsKeyLon, _lon);
    await prefs.setDouble(_prefsKeyLat, _lat);
  }

  Future<void> _initLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return; // keep Beijing default

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return; // keep Beijing
      }

      if (permission == LocationPermission.deniedForever)
        return; // keep Beijing

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 5),
        ),
      );
      if (!mounted) return;
      setState(() {
        _lon = pos.longitude;
        _lat = pos.latitude;
        // Try to match nearest city
        final nearest = _findNearestCity(_lon, _lat);
        if (nearest != null) {
          _prov = nearest.province;
          _city = nearest.city;
          _lon = nearest.lon;
          _lat = nearest.lat;
          _zone = nearest.zone.isNotEmpty ? nearest.zone : 'Asia/Shanghai';
        }
      });
      _saveLocation();
      _updateMag();
    } catch (_) {
      // location unavailable, keep Beijing default
    }
  }

  CityEntry? _findNearestCity(double lon, double lat) {
    CityEntry? best;
    double bestDist = double.infinity;
    for (final c in allCities) {
      final d = (c.lon - lon) * (c.lon - lon) + (c.lat - lat) * (c.lat - lat);
      if (d < bestDist) {
        bestDist = d;
        best = c;
      }
    }
    // Only match if within ~2 degrees (~200km)
    if (best != null && bestDist < 4.0) return best;
    return null;
  }

  CityEntry? _find(String prov, String city) {
    for (final c in allCities) {
      if (c.province == prov && c.city == city) return c;
    }
    return null;
  }

  List<String> _cityList(String prov) {
    return allCities
        .where((c) => c.province == prov)
        .map((c) => c.city)
        .toList();
  }

  List<String> _provinceList() => provinceList.toList();

  void _syncLocationFromCity() {
    final c = _find(_prov, _city);
    if (c != null) {
      _lon = c.lon;
      _lat = c.lat;
      _zone = c.zone.isNotEmpty ? c.zone : 'Asia/Shanghai';
    }
  }

  Future<void> _compute() async {
    if (_isComputing) return;
    setState(() {
      _isComputing = true;
      _computeError = null;
    });

    _data.setBirthDate(_y, _m, _d, _h, _min, _zone);
    _data.setLocation(_lon, _lat, _city, _prov);
    _data.setMountainOffset(_mountainDeg);
    _data.computeChart();
    if (!_data.computed) {
      if (!mounted) return;
      setState(() {
        _isComputing = false;
        _computeError = '排盘参数无效，请检查后重试';
      });
      return;
    }

    final jdUt = _data.birthJdUt;
    try {
      final requests = [
        BatchRequest(
          jdUt: jdUt,
          lat: _lat,
          lon: _lon,
          magShift: 0.0,
          ayanamsha: _data.ayanamsha,
        ),
      ];
      final results = widget.ephemerisComputer != null
          ? await widget.ephemerisComputer!(requests)
          : await PythonEphemeris().computeBatch(requests);
      if (results.isEmpty) {
        throw StateError('Ephemeris returned no result');
      }
      if (!mounted) return;
      _applyMoiraPlanetResult(results.first);
    } catch (e, st) {
      debugPrint('Ephemeris failed: $e');
      debugPrintStack(stackTrace: st);
      if (!mounted) return;
      setState(() {
        _computeError = '星历计算失败，请重试';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isComputing = false;
        });
      }
    }
  }

  /// 应用 Python 返回的行星数据
  void _applyMoiraPlanetResult(MoiraPlanetResult r) {
    for (int i = 0; i <= 10; i++) {
      _data.planetLongitudes[i] = r.longitudes[i];
      _data.planetLatitudes[i] = r.latitudes[i];
      _data.planetSpeeds[i] = r.speeds[i];
      _data.planetAzimuths[i] = r.azimuths[i];
    }
    for (int i = 1; i <= 12; i++) {
      _data.houseCusps[i] = r.houses[i - 1];
    }
    _data.ascendant = r.ascendant;
    _data.mc = r.mc;
    _updateMag();
    setState(() {
      _chartReady = true;
    });
  }

  /// Dart SwissEph 回退计算（移动端 / Python 不可用时）

  void _onChartHover(PointerEvent event, Size chartSize) {
    final hits = ChartPainter.computePlanetHits(_data, chartSize);
    final chartPosition = _chartTransform.toScene(event.localPosition);
    PlanetHitInfo? found;
    for (final h in hits) {
      if (h.hitRect.contains(chartPosition)) {
        found = h;
        break;
      }
    }
    if (found != _hoveredPlanet || event.localPosition != _mousePosition) {
      setState(() {
        _hoveredPlanet = found;
        _mousePosition = event.localPosition;
      });
    }
  }

  Widget _buildPlanetTooltip(PlanetHitInfo info) {
    final colors = Theme.of(context).colorScheme;
    final typeLabel = info.chartType == 'ecliptic' ? '黄道' : '地平';
    final degStr = info.degree.toStringAsFixed(2);
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(6),
      color: colors.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Text(
          typeLabel +
              ' ' +
              info.name +
              ' ' +
              degStr +
              '°  ' +
              info.mountainName +
              '山',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoOverlay() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateStr =
        '${_y}-${_m.toString().padLeft(2, '0')}-${_d.toString().padLeft(2, '0')} ${_h.toString().padLeft(2, '0')}:${_min.toString().padLeft(2, '0')}';
    final locStr = _city.isNotEmpty
        ? _city
        : '${_lat.toStringAsFixed(2)}°, ${_lon.toStringAsFixed(2)}°';
    // BaZi
    String baziStr = '';
    if (_chartReady && !_data.birthJdUt.isNaN) {
      final dt = DateTime(_y, _m, _d, _h, _min);
      final bz = computeBaZi(dt, _data.birthJdUt, _lon);
      baziStr = '八字 ${bz.fullString}';
    }
    return Material(
      key: const Key('moira-chart-info'),
      color: colors.surfaceContainerLowest.withValues(alpha: 0.94),
      elevation: 1,
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dateStr,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (baziStr.isNotEmpty)
              Text(
                baziStr,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            Text(
              '钟表时 $dateStr',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            Text(
              locStr,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('天星择日'),
        actions: [
          IconButton(
            icon: const Icon(Icons.format_list_numbered_rounded),
            tooltip: '星宿度数',
            onPressed: _chartReady ? () => _showPlanetDegrees(context) : null,
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final useSidebar = constraints.maxWidth >= 960;
            if (useSidebar) {
              return Row(
                key: const Key('moira-wide-layout'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 340, child: _buildInputPanel(sidebar: true)),
                  const VerticalDivider(width: 1),
                  Expanded(
                    child: _chartReady
                        ? _buildChartViewport(showInfoOverlay: false)
                        : _buildEmptyState(),
                  ),
                ],
              );
            }
            return Column(
              children: [
                _buildInputPanel(),
                Expanded(
                  child: _chartReady
                      ? _buildChartViewport()
                      : _buildEmptyState(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildChartViewport({bool showInfoOverlay = true}) {
    final colors = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        const outerGap = 12.0;
        const reservedInfoWidth = 300.0;
        const reservedInfoHeight = 88.0;
        final shortestSide = constraints.maxWidth < constraints.maxHeight
            ? constraints.maxWidth
            : constraints.maxHeight;
        var side = shortestSide > outerGap * 2
            ? shortestSide - outerGap * 2
            : 0.0;
        final hasRoomBeside =
            constraints.maxWidth - side >= reservedInfoWidth + outerGap * 2;
        final hasRoomBelow =
            constraints.maxHeight - side >= reservedInfoHeight + outerGap * 2;
        if (showInfoOverlay && !hasRoomBeside && !hasRoomBelow) {
          final heightLimited =
              constraints.maxHeight - reservedInfoHeight - outerGap * 3;
          final widthLimited = constraints.maxWidth - outerGap * 2;
          side = (heightLimited < widthLimited ? heightLimited : widthLimited)
              .clamp(0.0, double.infinity)
              .toDouble();
        }
        final chartSize = Size.square(side);
        return Stack(
          alignment: showInfoOverlay ? Alignment.topCenter : Alignment.center,
          children: [
            Container(
              key: const Key('moira-chart-viewport'),
              width: side,
              height: side,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: colors.surfaceContainerLowest,
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(8),
              ),
              child: MouseRegion(
                onHover: (event) => _onChartHover(event, chartSize),
                onExit: (_) => setState(() {
                  _hoveredPlanet = null;
                  _mousePosition = null;
                }),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        onDoubleTap: () {
                          _chartTransform.value = Matrix4.identity();
                        },
                        child: InteractiveViewer(
                          transformationController: _chartTransform,
                          minScale: 1,
                          maxScale: 4,
                          panEnabled: true,
                          boundaryMargin: const EdgeInsets.all(96),
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox.square(
                            dimension: side,
                            child: CustomPaint(
                              painter: ChartPainter(
                                data: _data,
                                useMountain:
                                    ChartModeState.degreeMode ==
                                    DegreeMode.mountain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_hoveredPlanet != null && _mousePosition != null)
                      Positioned(
                        left: (_mousePosition!.dx + 14).clamp(4, side - 144),
                        top: (_mousePosition!.dy - 36).clamp(4, side - 44),
                        child: IgnorePointer(
                          child: _buildPlanetTooltip(_hoveredPlanet!),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (showInfoOverlay)
              Positioned(
                left: 12,
                bottom: 12,
                child: IgnorePointer(child: _buildInfoOverlay()),
              ),
          ],
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    if (_isComputing) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox.square(
              dimension: 36,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 16),
            Text('正在计算星历', style: theme.textTheme.titleMedium),
          ],
        ),
      );
    }
    if (_computeError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 40, color: colors.error),
            const SizedBox(height: 12),
            Text(
              _computeError!,
              style: theme.textTheme.titleMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _compute,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重新排盘'),
            ),
          ],
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.radar_rounded, size: 40, color: colors.outline),
          const SizedBox(height: 12),
          Text(
            '尚未排盘',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  void _showPlanetDegrees(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => _PlanetDegreesDialog(data: _data),
    );
  }

  Widget _buildInputPanel({bool sidebar = false}) {
    if (sidebar) {
      return Container(
        key: const Key('moira-sidebar'),
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 48, child: _buildDateTimeField()),
              const SizedBox(height: 12),
              _buildComputeButton(expanded: true),
              const SizedBox(height: 16),
              _buildLocRow(sidebar: true),
              const SizedBox(height: 12),
              _buildPickRow(sidebar: true),
              if (_chartReady) ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _buildInfoOverlay(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: SizedBox(height: 48, child: _buildDateTimeField()),
                  ),
                  const SizedBox(width: 12),
                  _buildComputeButton(),
                ],
              ),
              const SizedBox(height: 12),
              _buildLocRow(),
              const SizedBox(height: 12),
              _buildPickRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComputeButton({bool expanded = false}) {
    final button = FilledButton.icon(
      key: const Key('moira-compute-button'),
      onPressed: _isComputing ? null : _compute,
      icon: _isComputing
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.auto_awesome_rounded, size: 20),
      label: Text(_isComputing ? '计算中' : '排盘'),
    );
    return expanded ? SizedBox(height: 48, child: button) : button;
  }

  Widget _buildDateTimeField() {
    final colors = Theme.of(context).colorScheme;
    return OutlinedButton(
      onPressed: () => SimpleWheelDateTimePicker.show(
        context,
        initialYear: _y,
        initialMonth: _m,
        initialDay: _d,
        initialHour: _h,
        initialMinute: _min,
        title: '选择时间',
        onConfirm: (year, month, day, hour, minute) {
          setState(() {
            _y = year;
            _m = month;
            _d = day;
            _h = hour;
            _min = minute;
          });
        },
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: colors.surfaceContainerLowest,
        foregroundColor: colors.onSurface,
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule_rounded, color: colors.secondary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$_y-${_m.toString().padLeft(2, '0')}-${_d.toString().padLeft(2, '0')} ${_h.toString().padLeft(2, '0')}:${_min.toString().padLeft(2, '0')}',
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          Icon(Icons.arrow_drop_down_rounded, color: colors.onSurfaceVariant),
        ],
      ),
    );
  }

  Widget _buildLocRow({bool sidebar = false}) {
    final cities = _cityList(_prov);
    if (!cities.contains(_city) && cities.isNotEmpty) _city = cities.first;
    final pIdx = _provinceList().indexOf(_prov);
    final cIdx = cities.indexOf(_city).clamp(0, cities.length - 1);
    final regionFields = Row(
      children: [
        Expanded(
          flex: 4,
          child: _dd(
            _provinceList(),
            pIdx,
            '地区',
            (v) => setState(() {
              _prov = _provinceList()[v];
              _city = _cityList(_prov).first;
              _updLoc();
              _saveLocation();
            }),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 4,
          child: _dd(
            cities,
            cIdx,
            '城市',
            (v) => setState(() {
              _city = cities[v];
              _updLoc();
              _saveLocation();
            }),
          ),
        ),
        if (!sidebar) ...[
          const SizedBox(width: 8),
          Expanded(flex: 3, child: _buildZoneField()),
        ],
      ],
    );
    if (!sidebar) return regionFields;
    return Column(
      children: [regionFields, const SizedBox(height: 12), _buildZoneField()],
    );
  }

  Widget _buildZoneField() {
    return InputDecorator(
      decoration: _fieldDecoration('时区'),
      child: Text(
        _zoneLabel[_zone] ?? _zone,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  void _updLoc() {
    final c = _find(_prov, _city);
    if (c != null) {
      _lon = c.lon;
      _lat = c.lat;
      _zone = c.zone;
    }
    _updateMag();
  }

  Widget _buildPickRow({bool sidebar = false}) {
    final primaryFields = Row(
      children: [
        Expanded(
          child: TextField(
            controller: _mountainCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: _fieldDecoration('山度'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: _dayChoice,
            decoration: _fieldDecoration('昼夜'),
            items: const [
              DropdownMenuItem(value: 0, child: Text('昼')),
              DropdownMenuItem(value: 1, child: Text('夜')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _dayChoice = v);
            },
          ),
        ),
        if (!sidebar) ...[
          const SizedBox(width: 8),
          Expanded(child: _buildMagneticField()),
        ],
      ],
    );
    if (!sidebar) return primaryFields;
    return Column(
      children: [
        primaryFields,
        const SizedBox(height: 12),
        _buildMagneticField(),
      ],
    );
  }

  Widget _buildMagneticField() {
    return TextField(
      controller: _magCtrl,
      readOnly: true,
      decoration: _fieldDecoration('磁偏'),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    );
  }

  Widget _dd(List<String> items, int idx, String label, ValueChanged<int> cb) {
    return DropdownButtonFormField<int>(
      initialValue: idx.clamp(0, items.length - 1),
      isExpanded: true,
      decoration: _fieldDecoration(label),
      items: List.generate(
        items.length,
        (i) => DropdownMenuItem(
          value: i,
          child: Text(items[i], maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
      onChanged: (v) {
        if (v != null) cb(v);
      },
      menuMaxHeight: 320,
    );
  }
}

// ====================== 星宿度数弹窗 ======================

class _PlanetDegreesDialog extends StatefulWidget {
  final ChartData data;
  const _PlanetDegreesDialog({required this.data});
  @override
  State<_PlanetDegreesDialog> createState() => _PlanetDegreesDialogState();
}

class _PlanetDegreesDialogState extends State<_PlanetDegreesDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _planetNames = [
    '日',
    '月',
    '水',
    '金',
    '火',
    '木',
    '土',
    '罗',
    '计',
    '孛',
    '气',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Ecliptic longitude -> chart degree (same as ChartPainter)
  static double toChartDeg(double eclDeg) =>
      ((315.0 - eclDeg) % 360.0 + 360.0) % 360.0;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      title: Row(
        children: [
          Icon(Icons.format_list_numbered_rounded, color: colors.primary),
          const SizedBox(width: 10),
          const Text('星宿度数'),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      content: SizedBox(
        width: 420,
        height: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TabBar(
              controller: _tabController,
              dividerColor: colors.outlineVariant,
              tabs: const [
                Tab(text: '黄道静盘'),
                Tab(text: '地平动盘'),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: 黄道静盘
                  ListView.builder(
                    itemCount: 11,
                    itemBuilder: (ctx, i) {
                      if (data.planetLongitudes[i].isNaN)
                        return const SizedBox.shrink();
                      final name = i < _planetNames.length
                          ? _planetNames[i]
                          : '?';
                      final eclDeg = toChartDeg(data.planetLongitudes[i]);
                      final mtn = i < _planetNames.length
                          ? ChartPainter.computePlanetHits(data, Size(1, 1))
                                    .where(
                                      (h) =>
                                          h.planetIndex == i &&
                                          h.chartType == 'ecliptic',
                                    )
                                    .map((h) => h.mountainName)
                                    .firstOrNull ??
                                '?'
                          : '?';
                      return ListTile(
                        minTileHeight: 48,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        leading: Text(
                          name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        title: Text('$mtn山', style: theme.textTheme.bodyMedium),
                        trailing: Text(
                          '${eclDeg.toStringAsFixed(2)}?',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                  // Tab 2: 地平动盘
                  ListView.builder(
                    itemCount: 11,
                    itemBuilder: (ctx, i) {
                      if (data.planetAzimuths[i].isNaN)
                        return const SizedBox.shrink();
                      final name = i < _planetNames.length
                          ? _planetNames[i]
                          : '?';
                      final azDeg = data.planetAzimuths[i];
                      final mtn = i < _planetNames.length
                          ? ChartPainter.computePlanetHits(data, Size(1, 1))
                                    .where(
                                      (h) =>
                                          h.planetIndex == i &&
                                          h.chartType == 'horizon',
                                    )
                                    .map((h) => h.mountainName)
                                    .firstOrNull ??
                                '?'
                          : '?';
                      return ListTile(
                        minTileHeight: 48,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 8,
                        ),
                        leading: Text(
                          name,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colors.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        title: Text('$mtn山', style: theme.textTheme.bodyMedium),
                        trailing: Text(
                          '${azDeg.toStringAsFixed(2)}?',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colors.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
      ],
    );
  }
}
