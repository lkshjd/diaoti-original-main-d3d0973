import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../native/swisseph_bindings.dart';
import 'python_ephemeris.dart';

typedef NativeBatchInvoker =
    NativeBatchCallResult Function(
      String inputJson, {
      int outputCapacity,
      int errorCapacity,
    });
typedef NativeInitInvoker =
    NativeInitResult Function(String ephePath, {int errorCapacity});
typedef NativePlatformCheck = bool Function();
typedef NativeVersionProbe = Future<String?> Function();
typedef NativeRuntimeInitializer = Future<void> Function();

final class NativeEphemerisProbe {
  NativeEphemerisProbe._();

  static bool _attempted = false;
  static String? _cachedVersion;

  static Future<String?> probeVersion() async {
    if (!Platform.isAndroid && !Platform.isIOS && !Platform.isWindows) {
      return null;
    }

    if (_attempted) {
      return _cachedVersion;
    }

    _attempted = true;
    try {
      final version = DiaotiSwissephBindings.instance.version();
      _cachedVersion = version;
      return version;
    } catch (e, st) {
      debugPrint('[NativeEphemerisProbe] failed to load native library: $e');
      debugPrint('[NativeEphemerisProbe] stack: $st');
      return null;
    }
  }
}

final class NativeEphemeris {
  static const int _defaultChunkSize = 32;
  static const int _baseOutputCapacity = 65536;
  static const int _maxOutputCapacity = 1048576;

  NativeEphemeris({
    NativeBatchInvoker? batchInvoker,
    NativePlatformCheck? isAndroid,
    NativeVersionProbe? probeVersion,
    NativeRuntimeInitializer? initializeRuntime,
  }) : _batchInvoker =
           batchInvoker ?? DiaotiSwissephBindings.instance.computeBatchJson,
       _isAndroid = isAndroid ?? _defaultIsSupportedPlatform,
       _probeVersion = probeVersion ?? NativeEphemerisProbe.probeVersion,
       _initializeRuntime =
           initializeRuntime ?? NativeEphemerisRuntime.ensureInitialized;

  final NativeBatchInvoker _batchInvoker;
  final NativePlatformCheck _isAndroid;
  final NativeVersionProbe _probeVersion;
  final NativeRuntimeInitializer _initializeRuntime;

  Future<List<MoiraPlanetResult>> computeBatch(
    List<BatchRequest> requests,
  ) async {
    if (requests.isEmpty) {
      return const [];
    }

    if (!_isAndroid()) {
      throw UnsupportedError(
        'NativeEphemeris is only available on Android and Windows.',
      );
    }

    final version = await _probeVersion();
    if (version == null) {
      throw StateError(
        'High-precision native ephemeris library failed to load on Android.',
      );
    }

    await _initializeRuntime();

    final chunkSize = requests.length > _defaultChunkSize
        ? _defaultChunkSize
        : requests.length;
    final results = <MoiraPlanetResult>[];

    for (var start = 0; start < requests.length; start += chunkSize) {
      final end = (start + chunkSize < requests.length)
          ? start + chunkSize
          : requests.length;
      final chunk = requests.sublist(start, end);
      final chunkResults = _computeChunk(chunk, version);
      results.addAll(chunkResults);
    }

    return results;
  }

  List<MoiraPlanetResult> _computeChunk(
    List<BatchRequest> requests,
    String version,
  ) {
    final inputJson = jsonEncode(requests.map((r) => r.toJson()).toList());
    var outputCapacity = _suggestOutputCapacity(requests.length);

    while (true) {
      final nativeResult = _batchInvoker(
        inputJson,
        outputCapacity: outputCapacity,
      );

      if (nativeResult.status == 0) {
        if (nativeResult.outputJson.isEmpty) {
          throw StateError(
            'Native computeBatch returned success but no output (version=$version).',
          );
        }

        final decoded = jsonDecode(nativeResult.outputJson);
        if (decoded is! List<dynamic>) {
          throw StateError(
            'Native computeBatch returned non-list JSON (version=$version): ${nativeResult.outputJson}',
          );
        }

        return _parseResults(decoded);
      }

      final bufferTooSmall = nativeResult.errorJson.contains(
        'OUTPUT_BUFFER_TOO_SMALL',
      );
      if (bufferTooSmall && outputCapacity < _maxOutputCapacity) {
        final nextCapacity = outputCapacity * 2;
        outputCapacity = nextCapacity > _maxOutputCapacity
            ? _maxOutputCapacity
            : nextCapacity;
        continue;
      }

      debugPrint(
        '[NativeEphemeris] native computeBatch failed: status=${nativeResult.status}, error=${nativeResult.errorJson}',
      );
      throw StateError(
        'Native computeBatch failed (version=$version): ${nativeResult.errorJson.isEmpty ? 'unknown native error' : nativeResult.errorJson}',
      );
    }
  }

  int _suggestOutputCapacity(int requestCount) {
    final scaled =
        _baseOutputCapacity * ((requestCount / 8).ceil().clamp(1, 8));
    return scaled > _maxOutputCapacity ? _maxOutputCapacity : scaled;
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

  List<double> _toDoubleList(dynamic list) {
    return (list as List)
        .map((e) => (e as num?)?.toDouble() ?? double.nan)
        .toList();
  }

  static bool _defaultIsSupportedPlatform() =>
      Platform.isAndroid || Platform.isIOS || Platform.isWindows;
}

final class NativeEphemerisRuntime {
  NativeEphemerisRuntime._();

  static const List<String> _epheFiles = [
    'sepl_24.se1',
    'sepl_18.se1',
    'sepl_12.se1',
    'sepl_06.se1',
    'sepl_00.se1',
    'semo_24.se1',
    'semo_18.se1',
    'semo_12.se1',
    'semo_06.se1',
    'semo_00.se1',
    'seas_24.se1',
    'seas_18.se1',
    'seas_12.se1',
    'seas_06.se1',
    'seas_00.se1',
    'seleapsec.txt',
  ];
  static Future<void>? _initializing;
  static bool _initialized = false;

  static NativeSupportDirProvider supportDirProvider =
      getApplicationSupportDirectory;
  static NativeAssetLoader assetLoader = rootBundle.load;
  static NativeFileExists fileExists = _defaultFileExists;
  static NativeFileWriter fileWriter = _defaultFileWriter;
  static NativeInitInvoker initInvoker = _defaultInitInvoker;

  static Future<void> ensureInitialized() {
    if (_initialized) {
      return Future.value();
    }
    final current = _initializing;
    if (current != null) {
      return current;
    }

    final future = _initialize();
    _initializing = future;
    return future;
  }

  static Future<void> _initialize() async {
    final supportDir = await supportDirProvider();
    final epheDir = Directory(
      '${supportDir.path}${Platform.pathSeparator}swisseph_ephe',
    );
    await epheDir.create(recursive: true);

    for (final fileName in _epheFiles) {
      final targetFile = File(
        '${epheDir.path}${Platform.pathSeparator}$fileName',
      );
      if (!await fileExists(targetFile.path)) {
        final data = await _loadEpheAsset(fileName);
        await fileWriter(
          targetFile.path,
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
      }
    }

    final initResult = initInvoker(epheDir.path);
    if (initResult.status != 0) {
      _initializing = null;
      throw StateError(
        'Native ephemeris initialization failed: ${initResult.errorJson}',
      );
    }

    _initialized = true;
    _initializing = null;
  }

  static Future<ByteData> _loadEpheAsset(String fileName) async {
    final candidateKeys = [
      'native/swisseph/ephe/$fileName',
      'packages/diaoti_flutter/native/swisseph/ephe/$fileName',
    ];

    Object? lastError;
    for (final key in candidateKeys) {
      try {
        return await assetLoader(key);
      } catch (e) {
        lastError = e;
      }
    }

    throw StateError(
      'Failed to load Swiss ephemeris asset $fileName from any known asset key. Last error: $lastError',
    );
  }

  static void resetForTests() {
    _initializing = null;
    _initialized = false;
    supportDirProvider = getApplicationSupportDirectory;
    assetLoader = rootBundle.load;
    fileExists = _defaultFileExists;
    fileWriter = _defaultFileWriter;
    initInvoker = _defaultInitInvoker;
  }

  static Future<bool> _defaultFileExists(String path) => File(path).exists();

  static Future<void> _defaultFileWriter(String path, List<int> bytes) {
    return File(path).writeAsBytes(bytes, flush: true);
  }

  static NativeInitResult _defaultInitInvoker(
    String ephePath, {
    int errorCapacity = 4096,
  }) {
    return DiaotiSwissephBindings.instance.initialize(
      ephePath,
      errorCapacity: errorCapacity,
    );
  }
}

typedef NativeSupportDirProvider = Future<Directory> Function();
typedef NativeAssetLoader = Future<ByteData> Function(String key);
typedef NativeFileExists = Future<bool> Function(String path);
typedef NativeFileWriter = Future<void> Function(String path, List<int> bytes);
