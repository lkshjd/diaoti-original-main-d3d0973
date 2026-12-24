import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import 'python_ephemeris.dart';

final class NativeEphemerisDiagnostics {
  NativeEphemerisDiagnostics._();

  static bool _ran = false;

  static const List<_DiagnosticCase> _cases = [
    _DiagnosticCase(
      name: 'beijing_current',
      request: BatchRequest(
        jdUt: 2461212.25,
        lat: 39.9,
        lon: 116.4,
        magShift: 0.0,
        ayanamsha: 0.0,
      ),
      expected: MoiraPlanetResult(
        longitudes: [
          89.42697389102017,
          165.39900722838672,
          113.22652506749625,
          128.46583892699272,
          54.21416778807304,
          117.9974476308924,
          13.665793986009362,
          151.91363405495883,
          331.91363405495883,
          260.3859002662971,
          169.69936162652027,
        ],
        latitudes: [
          -2.2666598574539025e-05,
          -1.1890252954764347,
          0.060089834306971776,
          1.9921819194957642,
          -0.4182773913097463,
          0.42884180138836636,
          -2.33788120161314,
          0.0,
          0.0,
          0.0,
          0.0,
        ],
        speeds: [
          0.9545415987654129,
          13.243690108518788,
          0.6574089863505039,
          1.1536454389716484,
          0.7219218035495154,
          0.20773646287516487,
          0.05844029821259319,
          0.010505672976916002,
          0.010505672976916002,
          0.1119361406813743,
          0.035200321903032655,
        ],
        azimuths: [
          25.731307811032536,
          301.178545468264,
          0.3007595994438361,
          342.8336917501874,
          58.751568825425124,
          354.8557499586984,
          95.17541236438865,
          316.1127791572279,
          136.11277915722798,
          214.6391194120356,
          297.1550959704517,
        ],
        ascendant: 190.67573693905695,
        mc: 295.3601473122835,
        houses: [
          190.67573693905695,
          220.67573693905695,
          250.67573693905695,
          280.67573693905695,
          310.67573693905695,
          340.67573693905695,
          10.675736939056947,
          40.67573693905695,
          70.67573693905695,
          100.67573693905695,
          130.67573693905695,
          160.67573693905695,
        ],
      ),
    ),
    _DiagnosticCase(
      name: 'beijing_j2000',
      request: BatchRequest(
        jdUt: 2451545.0,
        lat: 39.9,
        lon: 116.4,
        magShift: 0.0,
        ayanamsha: 0.0,
      ),
      expected: MoiraPlanetResult(
        longitudes: [
          280.3689186698997,
          223.3237514463508,
          271.8892770461666,
          241.5657883828867,
          327.96330252578866,
          25.25308717895183,
          40.395663495199415,
          303.9540228385779,
          123.95402283857794,
          263.4643327235822,
          189.4090497094279,
        ],
        latitudes: [
          0.0002273534758712041,
          5.170740538574795,
          -0.9948286189524794,
          2.066349047943721,
          -1.0677854415484664,
          -1.2621878488453626,
          -2.4448547294933247,
          0.0,
          0.0,
          0.0,
          0.0,
        ],
        speeds: [
          1.0194341629435535,
          12.021303766986243,
          1.5562581213025497,
          1.2090430193895234,
          0.775673948583222,
          0.04076115422780221,
          -0.019945141884677005,
          -0.054738482684247906,
          -0.054738482684247906,
          0.11132769202375872,
          0.035200321903032655,
        ],
        azimuths: [
          266.8772862827724,
          348.7611256775708,
          271.2286866075872,
          310.51405248930564,
          244.48865120912865,
          203.8217840082591,
          175.94209730456146,
          255.33903871402367,
          75.33903871402362,
          279.1075688004746,
          42.53568214077001,
        ],
        ascendant: 332.0518797908669,
        mc: 36.86061837,
        houses: [
          332.0518797908669,
          2.0518797908669058,
          32.051879790866906,
          62.051879790866906,
          92.0518797908669,
          122.0518797908669,
          152.0518797908669,
          182.0518797908669,
          212.0518797908669,
          242.0518797908669,
          272.0518797908669,
          302.0518797908669,
        ],
      ),
    ),
    _DiagnosticCase(
      name: 'sydney',
      request: BatchRequest(
        jdUt: 2460300.125,
        lat: -33.8688,
        lon: 151.2093,
        magShift: 0.0,
        ayanamsha: 0.0,
      ),
      expected: MoiraPlanetResult(
        longitudes: [
          269.47157920634845,
          23.246192418068688,
          272.2453359445649,
          230.0560077486374,
          259.65701502331785,
          35.7366951785699,
          332.38953311417504,
          202.61280189215415,
          22.612801892154152,
          158.81801659916357,
          137.59226801071668,
        ],
        latitudes: [
          6.137250342083721e-05,
          0.05619728711628608,
          1.8116524212882996,
          2.186743380473322,
          -0.4486708671696907,
          -1.2382459913376795,
          -1.6481178770820266,
          0.0,
          0.0,
          0.0,
          0.0,
        ],
        speeds: [
          1.0181237032587889,
          13.735193890918161,
          -1.3441239881809017,
          1.2039359875474493,
          0.7335202845456645,
          -0.03282727571516968,
          0.0758013608646579,
          -0.000883595210747815,
          -0.000883595210747815,
          0.11134270624161305,
          0.035200321903032655,
        ],
        azimuths: [
          162.16565378325708,
          280.5134065927666,
          164.75494870649197,
          121.9605332036146,
          151.70205108192022,
          290.180801673474,
          234.06024754465932,
          99.95703475579245,
          279.9570347557924,
          61.23076242106515,
          38.79939866976679,
        ],
        ascendant: 6.564020202216511,
        mc: 106.13583844900131,
        houses: [
          6.564020202216511,
          36.56402020221651,
          66.56402020221651,
          96.56402020221651,
          126.56402020221651,
          156.5640202022165,
          186.5640202022165,
          216.5640202022165,
          246.5640202022165,
          276.5640202022165,
          306.5640202022165,
          336.5640202022165,
        ],
      ),
    ),
    _DiagnosticCase(
      name: 'reykjavik',
      request: BatchRequest(
        jdUt: 2460300.5,
        lat: 64.1466,
        lon: -21.9426,
        magShift: 0.0,
        ayanamsha: 0.0,
      ),
      expected: MoiraPlanetResult(
        longitudes: [
          269.8533810486082,
          28.385705800158746,
          271.73756735481174,
          230.50757555428333,
          259.9321383694362,
          35.72462744738118,
          332.41805146369666,
          202.61086908972857,
          22.61086908972851,
          158.85977094392877,
          137.60546813143026,
        ],
        latitudes: [
          7.489575522161098e-05,
          0.511196984253696,
          1.9236434669904716,
          2.180809185161485,
          -0.45237553136523895,
          -1.2363622850055187,
          -1.6475636684868298,
          0.0,
          0.0,
          0.0,
          0.0,
        ],
        speeds: [
          1.0181518416932391,
          13.6756714381417,
          -1.3629096301051027,
          1.2044260947828038,
          0.7338051861947223,
          -0.03153398236144757,
          0.07629558300483226,
          -0.009882882949601636,
          -0.009882882949601636,
          0.11134603644907315,
          0.035200321903032655,
        ],
        azimuths: [
          330.53259361306255,
          229.20824068116667,
          328.58986099355,
          24.941027783863206,
          345.09172796646567,
          221.21944673932558,
          267.6356928071492,
          53.69302090189382,
          233.69302090189387,
          84.48882102718761,
          99.63655451615756,
        ],
        ascendant: 351.0301869147429,
        mc: 68.35355621296912,
        houses: [
          351.0301869147429,
          21.0301869147429,
          51.0301869147429,
          81.0301869147429,
          111.0301869147429,
          141.0301869147429,
          171.0301869147429,
          201.0301869147429,
          231.0301869147429,
          261.0301869147429,
          291.0301869147429,
          321.0301869147429,
        ],
      ),
    ),
    _DiagnosticCase(
      name: 'shanghai_shifted',
      request: BatchRequest(
        jdUt: 2460400.75,
        lat: 31.2304,
        lon: 121.4737,
        magShift: 7.25,
        ayanamsha: 23.5,
      ),
      expected: MoiraPlanetResult(
        longitudes: [
          34.512042422730474,
          281.52109651491173,
          50.54983196115268,
          17.422873474590233,
          359.9270504383484,
          70.69277895893072,
          7.0144245786424335,
          219.11847642751786,
          39.11847642751792,
          193.50450611318672,
          164.6343004022093,
        ],
        latitudes: [
          -0.0002116650140393581,
          -4.69486529297576,
          3.202981488099108,
          -1.4598021224250806,
          -1.2196714433980673,
          -0.8223316370189957,
          -1.6657275176637116,
          0.0,
          0.0,
          0.0,
          0.0,
        ],
        speeds: [
          0.9873046175283348,
          12.869810174880017,
          0.20264795541762365,
          1.236180316903517,
          0.7783034321680443,
          0.21361180115616887,
          0.1131532076479196,
          0.006321636084296742,
          0.006321636084296742,
          0.11101831680481884,
          0.035200321903032655,
        ],
        azimuths: [
          211.94331738935693,
          264.0941339431381,
          155.62448336294153,
          233.28642069286036,
          244.59224544789026,
          111.6120470657109,
          240.38051946097028,
          20.05491488910974,
          200.05491488910957,
          58.59763934648777,
          71.7163366082084,
        ],
        ascendant: 335.09233671877723,
        mc: 40.581005197018385,
        houses: [
          335.09233671877723,
          5.092336718777233,
          35.09233671877723,
          65.09233671877723,
          95.09233671877723,
          125.09233671877723,
          155.09233671877723,
          185.09233671877723,
          215.09233671877723,
          245.09233671877723,
          275.09233671877723,
          305.09233671877723,
        ],
      ),
    ),
  ];

  static Future<void> maybeRun() async {
    if (!kDebugMode || !Platform.isAndroid || _ran) {
      return;
    }
    _ran = true;

    try {
      final ephemeris = PythonEphemeris();
      final results = await ephemeris.computeBatch(
        _cases.map((item) => item.request).toList(growable: false),
      );
      if (results.length != _cases.length) {
        debugPrint(
          '[NativeEphemerisDiagnostics] result count mismatch: expected=${_cases.length} actual=${results.length}',
        );
        return;
      }

      var maxLongitudeDiff = 0.0;
      var maxLatitudeDiff = 0.0;
      var maxSpeedDiff = 0.0;
      var maxAzimuthDiff = 0.0;
      var maxAscDiff = 0.0;
      var maxMcDiff = 0.0;
      var maxHouseDiff = 0.0;
      String maxLongitudeCase = '';
      String maxLatitudeCase = '';
      String maxSpeedCase = '';
      String maxAzimuthCase = '';
      String maxAscCase = '';
      String maxMcCase = '';
      String maxHouseCase = '';

      for (var i = 0; i < _cases.length; i++) {
        final diagnosticCase = _cases[i];
        final actual = results[i];
        final expected = diagnosticCase.expected;

        final longitudeDiff = _maxListDiff(
          actual.longitudes,
          expected.longitudes,
        );
        final latitudeDiff = _maxListDiff(actual.latitudes, expected.latitudes);
        final speedDiff = _maxListDiff(actual.speeds, expected.speeds);
        final azimuthDiff = _maxListDiff(actual.azimuths, expected.azimuths);
        final houseDiff = _maxListDiff(actual.houses, expected.houses);
        final ascDiff = (actual.ascendant - expected.ascendant).abs();
        final mcDiff = (actual.mc - expected.mc).abs();

        if (longitudeDiff > maxLongitudeDiff) {
          maxLongitudeDiff = longitudeDiff;
          maxLongitudeCase = diagnosticCase.name;
        }
        if (latitudeDiff > maxLatitudeDiff) {
          maxLatitudeDiff = latitudeDiff;
          maxLatitudeCase = diagnosticCase.name;
        }
        if (speedDiff > maxSpeedDiff) {
          maxSpeedDiff = speedDiff;
          maxSpeedCase = diagnosticCase.name;
        }
        if (azimuthDiff > maxAzimuthDiff) {
          maxAzimuthDiff = azimuthDiff;
          maxAzimuthCase = diagnosticCase.name;
        }
        if (ascDiff > maxAscDiff) {
          maxAscDiff = ascDiff;
          maxAscCase = diagnosticCase.name;
        }
        if (mcDiff > maxMcDiff) {
          maxMcDiff = mcDiff;
          maxMcCase = diagnosticCase.name;
        }
        if (houseDiff > maxHouseDiff) {
          maxHouseDiff = houseDiff;
          maxHouseCase = diagnosticCase.name;
        }

        debugPrint(
          '[NativeEphemerisDiagnostics] case=${diagnosticCase.name} sunDiff=${(actual.longitudes.first - expected.longitudes.first).abs()} azDiff=${(actual.azimuths.first - expected.azimuths.first).abs()} ascDiff=$ascDiff mcDiff=$mcDiff houseDiff=$houseDiff',
        );
      }

      debugPrint(
        '[NativeEphemerisDiagnostics] matrix ok; '
        'maxLongitudeDiff=$maxLongitudeDiff case=$maxLongitudeCase '
        'maxLatitudeDiff=$maxLatitudeDiff case=$maxLatitudeCase '
        'maxSpeedDiff=$maxSpeedDiff case=$maxSpeedCase '
        'maxAzimuthDiff=$maxAzimuthDiff case=$maxAzimuthCase '
        'maxAscDiff=$maxAscDiff case=$maxAscCase '
        'maxMcDiff=$maxMcDiff case=$maxMcCase '
        'maxHouseDiff=$maxHouseDiff case=$maxHouseCase',
      );
    } catch (e, st) {
      debugPrint('[NativeEphemerisDiagnostics] failed: $e');
      debugPrint('[NativeEphemerisDiagnostics] stack: $st');
    }
  }

  static double _maxListDiff(List<double> actual, List<double> expected) {
    var maxDiff = 0.0;
    final count = actual.length < expected.length ? actual.length : expected.length;
    for (var i = 0; i < count; i++) {
      final diff = (actual[i] - expected[i]).abs();
      if (diff > maxDiff) {
        maxDiff = diff;
      }
    }
    return maxDiff;
  }
}

final class _DiagnosticCase {
  const _DiagnosticCase({
    required this.name,
    required this.request,
    required this.expected,
  });

  final String name;
  final BatchRequest request;
  final MoiraPlanetResult expected;
}
