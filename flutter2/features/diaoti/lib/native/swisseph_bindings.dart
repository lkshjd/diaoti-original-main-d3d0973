import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

typedef _DiaotiVersionNative = Pointer<Utf8> Function();
typedef _DiaotiVersionDart = Pointer<Utf8> Function();
typedef _DiaotiComputeBatchNative =
    Int32 Function(
      Pointer<Utf8> inputJson,
      Pointer<Utf8> outputJson,
      Int32 outputCapacity,
      Pointer<Utf8> errorJson,
      Int32 errorCapacity,
    );
typedef _DiaotiComputeBatchDart =
    int Function(
      Pointer<Utf8> inputJson,
      Pointer<Utf8> outputJson,
      int outputCapacity,
      Pointer<Utf8> errorJson,
      int errorCapacity,
    );
typedef _DiaotiInitNative =
    Int32 Function(
      Pointer<Utf8> ephePath,
      Pointer<Utf8> errorJson,
      Int32 errorCapacity,
    );
typedef _DiaotiInitDart =
    int Function(
      Pointer<Utf8> ephePath,
      Pointer<Utf8> errorJson,
      int errorCapacity,
    );

final class DiaotiSwissephBindings {
  DiaotiSwissephBindings._(DynamicLibrary library)
    : _diaotiVersion = library
          .lookupFunction<_DiaotiVersionNative, _DiaotiVersionDart>(
            'diaoti_version',
          ),
      _diaotiComputeBatch = library
          .lookupFunction<_DiaotiComputeBatchNative, _DiaotiComputeBatchDart>(
            'diaoti_compute_batch',
          ),
      _diaotiInit = library.lookupFunction<_DiaotiInitNative, _DiaotiInitDart>(
        'diaoti_init',
      );

  final _DiaotiVersionDart _diaotiVersion;
  final _DiaotiComputeBatchDart _diaotiComputeBatch;
  final _DiaotiInitDart _diaotiInit;

  static DiaotiSwissephBindings? _instance;

  static DiaotiSwissephBindings get instance {
    final cached = _instance;
    if (cached != null) {
      return cached;
    }

    final created = DiaotiSwissephBindings._(_openLibrary());
    _instance = created;
    return created;
  }

  String version() => _diaotiVersion().toDartString();

  NativeInitResult initialize(String ephePath, {int errorCapacity = 4096}) {
    final ephePathPtr = ephePath.toNativeUtf8();
    final errorPtr = calloc<Uint8>(errorCapacity).cast<Utf8>();

    try {
      final status = _diaotiInit(ephePathPtr, errorPtr, errorCapacity);
      final errorJson = errorPtr.cast<Utf8>().toDartString();
      return NativeInitResult(status: status, errorJson: errorJson);
    } finally {
      calloc.free(ephePathPtr);
      calloc.free(errorPtr);
    }
  }

  NativeBatchCallResult computeBatchJson(
    String inputJson, {
    int outputCapacity = 65536,
    int errorCapacity = 4096,
  }) {
    final inputPtr = inputJson.toNativeUtf8();
    final outputPtr = calloc<Uint8>(outputCapacity).cast<Utf8>();
    final errorPtr = calloc<Uint8>(errorCapacity).cast<Utf8>();

    try {
      final status = _diaotiComputeBatch(
        inputPtr,
        outputPtr,
        outputCapacity,
        errorPtr,
        errorCapacity,
      );
      final outputJson = outputPtr.cast<Utf8>().toDartString();
      final errorJson = errorPtr.cast<Utf8>().toDartString();
      return NativeBatchCallResult(
        status: status,
        outputJson: outputJson,
        errorJson: errorJson,
      );
    } finally {
      calloc.free(inputPtr);
      calloc.free(outputPtr);
      calloc.free(errorPtr);
    }
  }

  static DynamicLibrary _openLibrary() {
    if (Platform.isAndroid) {
      return DynamicLibrary.open('libdiaoti_swisseph.so');
    }
    if (Platform.isWindows) {
      return DynamicLibrary.open('diaoti_swisseph.dll');
    }

    if (Platform.isIOS) {
      return DynamicLibrary.process();
    }

    throw UnsupportedError(
      'diaoti_swisseph is only available on Android, iOS, and Windows.',
    );
  }
}

final class NativeBatchCallResult {
  const NativeBatchCallResult({
    required this.status,
    required this.outputJson,
    required this.errorJson,
  });

  final int status;
  final String outputJson;
  final String errorJson;
}

final class NativeInitResult {
  const NativeInitResult({required this.status, required this.errorJson});

  final int status;
  final String errorJson;
}
