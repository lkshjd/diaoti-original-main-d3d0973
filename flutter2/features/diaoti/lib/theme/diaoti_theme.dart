import 'package:suiyi_ui/suiyi_ui.dart';
import 'package:flutter/material.dart';

abstract final class DiaotiTheme {
  static const fontFamily = SuiyiTheme.fontFamily;
  static const fontFamilyFallback = SuiyiTheme.fallback;
  static final ThemeData lightTheme = SuiyiTheme.light;
  static final ThemeData nightTheme = SuiyiTheme.night;
}
