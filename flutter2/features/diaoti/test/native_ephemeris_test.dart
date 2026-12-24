import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:diaoti_flutter/native/swisseph_bindings.dart';
import 'package:diaoti_flutter/services/native_ephemeris.dart';
import 'package:diaoti_flutter/services/python_ephemeris.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NativeEphemeris', () {
    setUp(() {
      NativeEphemerisRuntime.resetForTests();
    });

    test(
      'returns empty list for empty requests without touching native code',
      () async {
        var invoked = false;
        final ephemeris = NativeEphemeris(
          isAndroid: () => true,
          probeVersion: () async => 'test',
          initializeRuntime: () async {},
          batchInvoker:
              (
                String inputJson, {
                int outputCapacity = 65536,
                int errorCapacity = 4096,
              }) {
                invoked = true;
                return const NativeBatchCallResult(
                  status: 0,
                  outputJson: '[]',
                  errorJson: '',
                );
              },
        );

        final results = await ephemeris.computeBatch(const []);

        expect(results, isEmpty);
        expect(invoked, isFalse);
      },
    );

    test('throws native error json when native batch call fails', () async {
      final ephemeris = NativeEphemeris(
        isAndroid: () => true,
        probeVersion: () async => '0.1.0-test',
        initializeRuntime: () async {},
        batchInvoker:
            (
              String inputJson, {
              int outputCapacity = 65536,
              int errorCapacity = 4096,
            }) {
              final payload = jsonDecode(inputJson) as List<dynamic>;
              expect(payload, hasLength(1));
              return const NativeBatchCallResult(
                status: 12,
                outputJson: '',
                errorJson:
                    '{"code":"NOT_IMPLEMENTED","message":"native batch not ready"}',
              );
            },
      );

      expect(
        () => ephemeris.computeBatch([
          const BatchRequest(jdUt: 2461212.25, lat: 39.9, lon: 116.4),
        ]),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('NOT_IMPLEMENTED'),
          ),
        ),
      );
    });

    test('parses native json result into MoiraPlanetResult objects', () async {
      final ephemeris = NativeEphemeris(
        isAndroid: () => true,
        probeVersion: () async => '0.1.0-test',
        initializeRuntime: () async {},
        batchInvoker:
            (
              String inputJson, {
              int outputCapacity = 65536,
              int errorCapacity = 4096,
            }) {
              final payload = jsonDecode(inputJson) as List<dynamic>;
              expect(payload, hasLength(1));
              return const NativeBatchCallResult(
                status: 0,
                outputJson:
                    '[{"longitudes":[1,2,3,4,5,6,7,8,9,10,11],"latitudes":[0,0,0,0,0,0,0,0,0,0,0],"speeds":[1,1,1,1,1,1,1,1,1,1,1],"azimuths":[11,12,13,14,15,16,17,18,19,20,21],"ascendant":22.5,"mc":33.5,"houses":[1,31,61,91,121,151,181,211,241,271,301,331]}]',
                errorJson: '',
              );
            },
      );

      final results = await ephemeris.computeBatch([
        const BatchRequest(jdUt: 2461212.25, lat: 39.9, lon: 116.4),
      ]);

      expect(results, hasLength(1));
      expect(results.first.longitudes[0], 1);
      expect(results.first.azimuths[10], 21);
      expect(results.first.ascendant, 22.5);
      expect(results.first.houses[11], 331);
    });

    test(
      'runtime initialization writes assets then calls native init',
      () async {
        final writes = <String>[];
        String? initializedPath;

        NativeEphemerisRuntime.supportDirProvider = () async =>
            Directory.systemTemp;
        NativeEphemerisRuntime.assetLoader = (key) async {
          final bytes = Uint8List.fromList([1, 2, 3]);
          return ByteData.sublistView(bytes);
        };
        NativeEphemerisRuntime.fileExists = (path) async => false;
        NativeEphemerisRuntime.fileWriter = (path, bytes) async {
          writes.add(path);
        };
        NativeEphemerisRuntime.initInvoker =
            (String ephePath, {int errorCapacity = 4096}) {
              initializedPath = ephePath;
              return const NativeInitResult(status: 0, errorJson: '');
            };

        await NativeEphemerisRuntime.ensureInitialized();

        expect(writes, hasLength(16));
        expect(initializedPath, contains('swisseph_ephe'));
      },
    );

    test('runtime initialization surfaces native init error', () async {
      NativeEphemerisRuntime.supportDirProvider = () async =>
          Directory.systemTemp;
      NativeEphemerisRuntime.assetLoader = (key) async {
        final bytes = Uint8List.fromList([1]);
        return ByteData.sublistView(bytes);
      };
      NativeEphemerisRuntime.fileExists = (path) async => true;
      NativeEphemerisRuntime.fileWriter = (path, bytes) async {};
      NativeEphemerisRuntime.initInvoker =
          (String ephePath, {int errorCapacity = 4096}) {
            return const NativeInitResult(
              status: 7,
              errorJson: '{"code":"INIT_FAILED","message":"bad ephe path"}',
            );
          };

      await expectLater(
        NativeEphemerisRuntime.ensureInitialized(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('INIT_FAILED'),
          ),
        ),
      );
    });
  });
}
