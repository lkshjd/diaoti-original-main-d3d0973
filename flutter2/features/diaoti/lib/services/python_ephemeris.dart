/// Python Ephemeris service - shares the same ephemeris engine as moira
///
/// Android and Windows use the bundled native Swiss Ephemeris implementation.
/// Other desktop platforms retain the Python bridge for compatibility.
///
/// Usage:
///   final svc = PythonEphemeris();
///   final results = await svc.computeBatch([
///     BatchRequest(jdUt: 2461210.74, lat: 39.9, lon: 116.4),
///     ...
///   ]);
library python_ephemeris;

import 'dart:convert';
import 'dart:io' show File, Platform, Process;
import 'package:flutter/foundation.dart' show debugPrint;
import '../moira/core/calculate.dart' as moira_calc;
import 'native_ephemeris.dart';
// import '../moira/core/swisseph.dart';  // Dart fallback disabled for testing

/// Single batch request
class BatchRequest {
  final double jdUt;
  final double lat;
  final double lon;
  final double magShift;
  final double ayanamsha;

  const BatchRequest({
    required this.jdUt,
    required this.lat,
    required this.lon,
    this.magShift = 0.0,
    this.ayanamsha = 0.0,
  });

  Map<String, dynamic> toJson() => {
    'jd_ut': jdUt,
    'lat': lat,
    'lon': lon,
    'mag_shift': magShift,
    'ayanamsha': ayanamsha,
  };
}

/// Batch computation result for one time slice.
///
/// Indices match moira ChartData.planetLongitudes/planetAzimuths:
///   0-6: seven luminaries (Sun Moon Mercury Venus Mars Jupiter Saturn)
///   7: Rahu, 8: Ketu, 9: Bo, 10: Qi
class MoiraPlanetResult {
  /// Ecliptic longitudes (index 0-10, 7=Rahu 8=Ketu 9=Bo 10=Qi)
  final List<double> longitudes;

  /// Ecliptic latitudes
  final List<double> latitudes;

  /// Speeds (deg/day)
  final List<double> speeds;

  /// Horizontal azimuth (0=North, matching moira compass)
  final List<double> azimuths;

  /// Ascendant degree
  final double ascendant;

  /// MC degree
  final double mc;

  /// Twelve house cusps (index 0-11 corresponds to houses 1-12)
  final List<double> houses;

  const MoiraPlanetResult({
    required this.longitudes,
    required this.latitudes,
    required this.speeds,
    required this.azimuths,
    required this.ascendant,
    required this.mc,
    required this.houses,
  });

  /// Seven luminary name -> index
  static const Map<String, int> bodyIndex = {
    '日': 0,
    '月': 1,
    '水': 2,
    '金': 3,
    '火': 4,
    '木': 5,
    '土': 6,
  };

  /// Get 24-mountain name for a body (matching moira hover display)
  String getMountain(String body) {
    final i = bodyIndex[body];
    if (i == null || i >= longitudes.length) return '?';
    return moira_calc.getMountain(longitudes[i]);
  }

  /// Format mountain degree for a body (matching moira hover display)
  /// e.g. "03子5'" means Zi mountain 3deg15'
  String formatMountain(String body) {
    final i = bodyIndex[body];
    if (i == null || i >= longitudes.length) return '?';
    return moira_calc.formatDegree(longitudes[i], false, true);
  }

  /// Format zodiac degree for a body
  /// e.g. "00Ari 03deg15'"
  String formatZodiac(String body) {
    final i = bodyIndex[body];
    if (i == null || i >= longitudes.length) return '?';
    return moira_calc.formatDegree(longitudes[i], true, true);
  }

  /// Get 24-mountain name from azimuth
  String getAzimuthMountain(String body) {
    final i = bodyIndex[body];
    if (i == null || i >= azimuths.length) return '?';
    return moira_calc.getMountain(azimuths[i]);
  }
}

double _norm(double d) => ((d % 360.0) + 360.0) % 360.0;

/// Python ephemeris batch service.
///
/// Android and Windows route to NativeEphemeris via FFI.
/// Other desktop platforms run Python with pyswisseph.
class PythonEphemeris {
  final String _scriptPath;
  final String? _desktopEphePath;
  final NativeEphemeris? _nativeEphemeris;
  // final SwissEph _dartEph = SwissEph();  // Dart fallback disabled for testing

  PythonEphemeris({
    String? scriptPath,
    String? desktopEphePath,
    NativeEphemeris? nativeEphemeris,
  }) : _scriptPath =
           scriptPath ?? 'python${Platform.pathSeparator}compute_chart.py',
       _desktopEphePath = desktopEphePath,
       _nativeEphemeris = nativeEphemeris;

  /// Compute planet positions for multiple time slices.
  ///
  /// Priority: bundled native FFI on Android, iOS, and Windows; system Python elsewhere.
  Future<List<MoiraPlanetResult>> computeBatch(
    List<BatchRequest> requests,
  ) async {
    if (requests.isEmpty) return [];

    if (Platform.isAndroid || Platform.isIOS || Platform.isWindows) {
      try {
        final nativeEphemeris = _nativeEphemeris ?? NativeEphemeris();
        return await nativeEphemeris.computeBatch(requests);
      } catch (e, st) {
        debugPrint('[PythonEphemeris] NativeEphemeris failed: $e');
        debugPrint('[PythonEphemeris] Stack: $st');
        rethrow;
      }
    }

    try {
      return await _computeBatchPython(requests);
    } catch (_) {
      debugPrint(
        '[PythonEphemeris] system Python failed, no fallback available',
      );
      rethrow;
    }
  }

  /// Desktop system Python process
  Future<List<MoiraPlanetResult>> _computeBatchPython(
    List<BatchRequest> requests,
  ) async {
    final input = jsonEncode(requests.map((r) => r.toJson()).toList());
    final environment = <String, String>{};
    final pythonExe = _resolveDesktopPython();
    final ephePath = _desktopEphePath;
    if (ephePath != null && ephePath.isNotEmpty) {
      environment['DIAOTI_SWISSEPH_EPHE_PATH'] = ephePath;
    }
    final process = await Process.start(pythonExe, [
      _scriptPath,
    ], environment: environment);
    process.stdin.write(input);
    await process.stdin.flush();
    await process.stdin.close();

    final output = await process.stdout.transform(utf8.decoder).join();
    final errOutput = await process.stderr.transform(utf8.decoder).join();
    final exitCode = await process.exitCode;

    if (exitCode != 0) {
      throw Exception(
        'Python ephemeris failed via $pythonExe (exit=$exitCode): $errOutput',
      );
    }

    return _parseResults(jsonDecode(output) as List<dynamic>);
  }

  String _resolveDesktopPython() {
    const envKeys = ['DIAOTI_PYTHON', 'DIAOTI_PYTHON_EXE'];
    for (final key in envKeys) {
      final candidate = Platform.environment[key]?.trim();
      if (candidate != null &&
          candidate.isNotEmpty &&
          File(candidate).existsSync()) {
        return candidate;
      }
    }

    const projectVenvPython =
        'E:\\Program_Project\\Addtwo\\flutter2\\dart\\.venv\\Scripts\\python.exe';
    if (File(projectVenvPython).existsSync()) {
      return projectVenvPython;
    }

    return 'python';
  }

  List<MoiraPlanetResult> _parseResults(List<dynamic> results) {
    return results.map((r) {
      final m = r as Map<String, dynamic>;
      return MoiraPlanetResult(
        longitudes: _toDoubleList(m['longitudes']),
        latitudes: _toDoubleList(m['latitudes']),
        speeds: _toDoubleList(m['speeds']),
        azimuths: _toDoubleList(m['azimuths']),
        ascendant: (m['ascendant'] as num).toDouble(),
        mc: (m['mc'] as num).toDouble(),
        houses: _toDoubleList(m['houses']),
      );
    }).toList();
  }

  /// Dart SwissEph fallback (mobile final fallback)
  MoiraPlanetResult _computeOneDart(BatchRequest req) {
    throw UnimplementedError('Dart SwissEph fallback disabled for testing');
  }

  static List<double> _toDoubleList(dynamic list) {
    return (list as List)
        .map((e) => (e as num?)?.toDouble() ?? double.nan)
        .toList();
  }
}
