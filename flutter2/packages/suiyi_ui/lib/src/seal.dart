import 'dart:math' as math;
import 'package:flutter/material.dart';

/// All tool seals use the same 32-unit grid and stroke weight.
class SuiyiSeal extends CustomPainter {
  const SuiyiSeal(this.symbol, {this.color = const Color(0xffad341f)});

  final IconData symbol;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 32, size.height / 32);
    final brush = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    void line(double x, double y, double x2, double y2) =>
        canvas.drawLine(Offset(x, y), Offset(x2, y2), brush);
    void frame(double x, double y, double w, double h) =>
        canvas.drawRect(Rect.fromLTWH(x, y, w, h), brush);
    void ring(double x, double y, double r) =>
        canvas.drawCircle(Offset(x, y), r, brush);
    switch (symbol) {
      case Icons.numbers_rounded:
        line(12, 6, 9, 26);
        line(23, 6, 20, 26);
        for (final y in [10.0, 16.0, 22.0]) {
          line(6, y, 26, y);
        }
      case Icons.grid_on_rounded:
        frame(5.5, 5.5, 21, 21);
        for (final i in [12.5, 19.5]) {
          line(i, 5.5, i, 26.5);
          line(5.5, i, 26.5, i);
        }
        ring(16, 16, 1.2);
      case Icons.calendar_today_outlined:
        frame(6, 8, 20, 18);
        line(6, 13, 26, 13);
        line(11, 5, 11, 10);
        line(21, 5, 21, 10);
        ring(16, 19.5, 3);
      case Icons.explore_outlined:
        ring(16, 16, 10.5);
        canvas.drawPath(
          Path()
            ..moveTo(22, 9)
            ..lineTo(18.5, 18)
            ..lineTo(10, 23)
            ..lineTo(13.5, 14)
            ..close(),
          brush,
        );
      case Icons.style_outlined:
        frame(12, 6, 13, 20);
        line(9, 9, 5, 10);
        line(5, 10, 9, 25);
        canvas.drawPath(
          Path()
            ..moveTo(18.5, 11)
            ..relativeLineTo(3, 5)
            ..relativeLineTo(-3, 5)
            ..relativeLineTo(-3, -5)
            ..close(),
          brush,
        );
      case Icons.local_florist_outlined:
      case Icons.bubble_chart_outlined:
        final flower = symbol == Icons.local_florist_outlined;
        canvas.translate(16, 16);
        if (flower) ring(0, 0, 1.25);
        for (var i = 0; i < 5; i++) {
          ring(0, -7.2, flower ? 4.1 : 2.9);
          canvas.rotate(math.pi * 2 / 5);
        }
      case Icons.dashboard_outlined:
        for (final x in [6.0, 18.0]) {
          for (final y in [6.0, 18.0]) {
            frame(x, y, 8, 8);
          }
        }
      case Icons.segment_rounded:
        for (var i = 0; i < 6; i++) {
          final y = 6.0 + i * 4;
          if (i == 1 || i == 3 || i == 4) {
            line(6, y, 13, y);
            line(19, y, 26, y);
          } else {
            line(6, y, 26, y);
          }
        }
      case Icons.view_week_outlined:
        for (final x in [5.0, 11.0, 17.0, 23.0]) {
          frame(x, 7, 4, 18);
          line(x, 16, x + 4, 16);
        }
      default:
        frame(6, 7, 20, 18);
        line(16, 7, 16, 25);
        line(10, 11, 10, 18);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(SuiyiSeal oldDelegate) =>
      symbol != oldDelegate.symbol || color != oldDelegate.color;
}
