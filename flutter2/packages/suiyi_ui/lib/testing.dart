import 'dart:convert';

import 'suiyi_ui.dart';
import 'package:flutter/services.dart';

Future<void> loadSuiyiFonts() async {
  final manifest =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in [
    SuiyiTheme.fontFamily,
    SuiyiTheme.trigrams,
    'MaterialIcons',
  ]) {
    final entry = manifest.singleWhere((item) => item['family'] == family);
    final loader = FontLoader(family);
    for (final face in entry['fonts']) {
      loader.addFont(rootBundle.load(face['asset'] as String));
    }
    await loader.load();
  }
}
