import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'tokens.dart';

/// Consistent reading surface, including the active theme's ornamental border.
class SuiyiPanel extends StatelessWidget {
  const SuiyiPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(SuiyiMetrics.gutter),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: padding, child: child),
  );
}

/// Keeps native wheel scrolling while inheriting the page's type and palette.
class SuiyiWheel extends StatelessWidget {
  const SuiyiWheel({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CupertinoTheme(
      data: CupertinoTheme.of(context).copyWith(
        brightness: theme.brightness,
        primaryColor: theme.colorScheme.primary,
        textTheme: CupertinoTextThemeData(
          pickerTextStyle: theme.textTheme.bodyLarge!.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
      child: child,
    );
  }
}
