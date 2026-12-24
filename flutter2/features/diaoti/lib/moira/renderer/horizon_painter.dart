// Horizon chart painter - 地平动盘
// Square frame with 二十四山 markers, matching Moira horiz.png
library horizon_painter;

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/chart_data.dart';

class HorizonPainter extends CustomPainter {
  final ChartData data;
  final List<double> planetLongitudes;
  final List<double> planetSpeeds;

  HorizonPainter({
    required this.data,
    required this.planetLongitudes,
    required this.planetSpeeds,
  });

  double _degToRad(double deg) => deg * math.pi / 180.0;

  @override
  void paint(Canvas canvas, Size size) {
    final margin = 16.0;
    final side = math.min(size.width, size.height) - margin * 2;
    final left = (size.width - side) / 2;
    final top = (size.height - side) / 2;
    final rect = Rect.fromLTWH(left, top, side, side);

    // Background
    canvas.drawRect(rect, Paint()..color = const Color(0xFF1a1a2e));

    // Outer border
    canvas.drawRect(rect, Paint()..color = const Color(0xFFc0a060)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // Inner border
    final inner = rect.deflate(4);
    canvas.drawRect(inner, Paint()..color = const Color(0xFFc0a060)..style = PaintingStyle.stroke..strokeWidth = 0.5);

    // 24 Mountain labels around the square frame
    // Each side has mountains covering 90 degrees (6 mountains at 15 degrees each)
    // Bottom: 子(0°) at center, right side gets larger angles
    // Angles 345,0,15,30,45,60,75 on bottom edge (left to right)
    // Actually: bottom edge spans angles -45 to +45 (centered on 0°=子)

    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final halfSide = side / 2;

    // Draw 24 mountain labels on the frame edges
    // Bottom: 亥(345), 壬(330), 子(0), 癸(15), 丑(30)
    // Right:  寅(60), 甲(75), 卯(90), 乙(105), 辰(120)
    // Top:    巽(135), 巳(150), 丙(165), 午(180), 丁(195)
    // Left:   未(210), 坤(225), 申(240), 庚(255), 酉(270), 辛(285)
    // Wait, let me recalculate. 24 mountains are 15° each.
    // On a square: each side spans 90° (6 mountains)
    // Bottom side: centered on 子(0°), spans -45° to +45° → 亥(345),壬(345→0),子(0),癸(0→15),丑(15→30),艮(30→45)
    // Hmm, this is getting complicated. Let me simplify:
    // Divide each side into equal segments, place mountain names at each segment.

    // Simplified approach: 24 mountains placed around the square perimeter
    // Starting from bottom-center (子=0°) going clockwise
    final mtStyle = TextStyle(color: const Color(0xFFc0a060), fontSize: 9, fontWeight: FontWeight.bold);
    final mtStyleCard = TextStyle(color: const Color(0xFFcc4444), fontSize: 10, fontWeight: FontWeight.bold);
    final perim = side * 4;

    for (int i = 0; i < 24; i++) {
      // mountainAngles[i] gives the angle in degrees (0=子, 15=癸, ...)
      // On the square, 0° is bottom-center, 90° right-center, 180° top-center, 270° left-center
      double a = mountainAngles[i];
      Offset pos = _angleToSquarePos(cx, cy, halfSide, a);

      // Draw tick mark outward from frame
      double dirX = pos.dx - cx;
      double dirY = pos.dy - cy;
      double len = math.sqrt(dirX * dirX + dirY * dirY);
      double nx = len > 0 ? dirX / len : 0;
      double ny = len > 0 ? dirY / len : 1;
      Offset outer = Offset(pos.dx + nx * 12, pos.dy + ny * 12);
      canvas.drawLine(pos, outer,
          Paint()..color = (a % 90 == 0) ? const Color(0xFFcc4444) : const Color(0xFF888866)..style = PaintingStyle.stroke..strokeWidth = (a % 90 == 0) ? 1.5 : 0.5);

      // Mountain name label
      Offset lbl = Offset(pos.dx + nx * 18, pos.dy + ny * 18);
      bool card = a % 90 == 0;
      var tp = TextPainter(text: TextSpan(text: mountainNames[i], style: card ? mtStyleCard : mtStyle), textDirection: TextDirection.ltr);
      tp.layout();
      tp.paint(canvas, lbl - Offset(tp.width / 2, tp.height / 2));
    }

    // Draw planet markers inside the square
    const planetNames = ['日', '月', '水', '金', '火', '木', '土', '罗', '计', '孛', '气'];
    for (int i = 0; i <= 10 && i < planetLongitudes.length; i++) {
      if (planetLongitudes[i].isNaN || planetLongitudes[i] == 0) continue;
      double a = planetLongitudes[i];
      // Map longitude to square position: use 0.7 of halfSide for inner radius
      double r = halfSide * 0.7;
      double aRad = _degToRad(a + 90);
      Offset pp = Offset(cx + math.cos(aRad) * r, cy + math.sin(aRad) * r);

      // Small dot
      canvas.drawCircle(pp, 3, Paint()..color = _planetColor(i)..style = PaintingStyle.fill);

      // Planet name
      var tp = TextPainter(text: TextSpan(text: planetNames[i], style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr);
      tp.layout();
      tp.paint(canvas, pp - Offset(tp.width / 2, tp.height / 2 + 8));
    }

    // Center cross
    canvas.drawLine(Offset(cx, cy - 8), Offset(cx, cy + 8), Paint()..color = const Color(0x33c0a060)..strokeWidth = 0.5);
    canvas.drawLine(Offset(cx - 8, cy), Offset(cx + 8, cy), Paint()..color = const Color(0x33c0a060)..strokeWidth = 0.5);
  }

  // Convert angle to position on square perimeter
  // 0° = bottom-center, 90° = right-center, 180° = top-center, 270° = left-center
  Offset _angleToSquarePos(double cx, double cy, double half, double angleDeg) {
    double a = angleDeg % 360;
    if (a < 0) a += 360;

    // Map angle to point on square perimeter
    if (a <= 45 || a > 315) {
      // Bottom edge: maps to x from -half to +half
      double frac = a <= 45 ? a / 45 : -(360 - a) / 45;
      return Offset(cx + half * frac, cy + half);
    } else if (a <= 135) {
      // Right edge: maps to y from +half to -half
      double frac = (a - 45) / 90;
      return Offset(cx + half, cy + half - 2 * half * frac);
    } else if (a <= 225) {
      // Top edge
      double frac = (a - 135) / 90;
      return Offset(cx + half - 2 * half * frac, cy - half);
    } else {
      // Left edge
      double frac = (a - 225) / 90;
      return Offset(cx - half, cy - half + 2 * half * frac);
    }
  }

  Color _planetColor(int id) {
    const c = [
      Color(0xFFffcc00), Color(0xFFcccccc), Color(0xFF88ccff),
      Color(0xFF88ff88), Color(0xFFff4444), Color(0xFFff8844),
      Color(0xFFaa8844), Color(0xFF44aaff), Color(0xFF4444ff),
      Color(0xFF8844ff), Color(0xFF44aa44),
    ];
    return c[id % c.length];
  }

  @override
  bool shouldRepaint(covariant HorizonPainter oldDelegate) => true;
}
