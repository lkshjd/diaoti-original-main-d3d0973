// Chart rendering engine - 天星择日 地平罗盘
// Ring positions aligned with Moira pick_ring_pos

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/chart_data.dart';

/// Color constants for 天星择日 display
class ChartColors {
  static const bg = Color(0xFFFFFFFF);
  static const ringOutline = Color(0xFF337744);
  static const ringThin = Color(0xFFC0B8A8);
  static const cardMountain = Color(0xFFCC5500);
  static const otherMountain = Color(0xFF999999);
  static const mountainText = Color(0xFF333333);
  static const mansionDivider = Color(0xFF886633);
  static const mansionMinor = Color(0x22886633);
  static const mansionText = Color(0xFF664400);
  static const houseLine = Color(0xFF886644);
  static const houseNum = Color(0xFF886644);
  static const ascLine = Color(0xFF44aaff);
  static const mcLine = Color(0xFFff8844);
  static const compassN = Color(0xFFff4444);
  static const compassS = Color(0x88ffffff);
  static const compassCross = Color(0x22AAAAAA);
  static const dividerBold = Color(0xFF997744);
  static const centerDot = Color(0xFF333333);
}

/// Ring position constants per Moira pick_ring_pos
class RingPos {
  static const double centerOuter = 0.20;
  static const double ring1 = 0.33;
  static const double ring2 = 0.39;
  static const double ring3 = 0.46;
  static const double tickInner = 0.54;
  static const double dividerInner = 0.57;
  static const double stellarInner = 0.64;
  static const double stellarOuter = 0.72;
  static const double dividerOuter = 0.79;
  static const double mountainRing = 0.865;
  static const double ringOuter = 0.88;
  static const double outerLine = 0.95;
  static const double outermost = 1.0;
}

/// Hit-test info for planet label hover detection
class PlanetHitInfo {
  final String name;
  final double degree;
  final int planetIndex;
  final String chartType; // 'ecliptic' or 'horizon'
  final String mountainName;
  final Rect hitRect;

  PlanetHitInfo({
    required this.name,
    required this.degree,
    required this.planetIndex,
    required this.chartType,
    required this.mountainName,
    required this.hitRect,
  });
}

class ChartPainter extends CustomPainter {
  final ChartData data;
  final bool useMountain;

  ChartPainter({
    required this.data,
    this.useMountain = true,
  });

  double _degToRad(double deg) => deg * math.pi / 180.0;

  /// Compute hit-test areas for all planet labels (for hover detection outside paint)
  static List<PlanetHitInfo> computePlanetHits(ChartData data, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final R = math.min(cx, cy) - 20;
    final List<PlanetHitInfo> hits = [];
    const names = ['日', '月', '水', '金', '火', '木', '土', '罗', '计', '孛', '气'];

    // Helper: degree to mountain name (each mountain spans +/-7.5 deg)
    String mtName(double d) {
      if (d.isNaN) return '?';
      int idx = ((d + 7.5) ~/ 15) % 24;
      return mountainNames[idx];
    }

    // ---- 黄道静盘 (Ecliptic) - Moira mapping ecliptic -> compass ----
    // Ecliptic 0 deg (Aries) maps to 315 deg on compass (Xu direction)
    final double rA = R * 0.365;
    final double rB = R * 0.335;
    List<int> order = [];
    for (int i = 0; i <= 10; i++) {
      if (!data.planetLongitudes[i].isNaN && data.planetLongitudes[i] != 0) {
        order.add(i);
      }
    }
    order.sort((a, b) => data.planetLongitudes[a].compareTo(data.planetLongitudes[b]));

    for (int idx = 0; idx < order.length; idx++) {
      int i = order[idx];
      double eclDeg = data.planetLongitudes[i];
      double chartDeg = (315.0 - eclDeg) % 360.0;
      if (chartDeg < 0) chartDeg += 360.0;
      double aRad = (chartDeg + 90) * math.pi / 180.0;
      double ca = math.cos(aRad), sa = math.sin(aRad);
      double labelR = (idx % 2 == 0) ? rA : rB;
      Offset labelPos = Offset(cx + ca * labelR, cy + sa * labelR);

      var tp = TextPainter(
        text: TextSpan(text: names[i], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      Rect hitRect = Rect.fromCenter(center: labelPos, width: tp.width + 8, height: tp.height + 8);
      hits.add(PlanetHitInfo(
        name: names[i],
        degree: chartDeg,
        planetIndex: i,
        chartType: 'ecliptic',
        mountainName: mtName(chartDeg),
        hitRect: hitRect,
      ));
    }

    // ---- 地平动盘 (Horizon) - positioned by compass azimuth ----
    List<int> hOrder = [];
    for (int i = 0; i <= 10; i++) {
      if (!data.planetAzimuths[i].isNaN && data.planetAzimuths[i] != 0) {
        hOrder.add(i);
      }
    }
    if (hOrder.isNotEmpty) {
      hOrder.sort((a, b) => data.planetAzimuths[a].compareTo(data.planetAzimuths[b]));
      double hR = R * 0.47;
      for (int idx = 0; idx < hOrder.length; idx++) {
        int i = hOrder[idx];
        double azDeg = data.planetAzimuths[i];
        double aRad = (azDeg + 90) * math.pi / 180.0;
        double ca = math.cos(aRad), sa = math.sin(aRad);
        Offset labelPos = Offset(cx + ca * hR, cy + sa * hR);

        var tp = TextPainter(
          text: TextSpan(text: names[i], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        Rect hitRect = Rect.fromCenter(center: labelPos, width: tp.width + 8, height: tp.height + 8);
        hits.add(PlanetHitInfo(
          name: names[i],
          degree: azDeg,
          planetIndex: i,
          chartType: 'horizon',
          mountainName: mtName(azDeg),
          hitRect: hitRect,
        ));
      }
    }

    return hits;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2, cy = size.height / 2;
    final radius = math.min(cx, cy) - 20;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..color = ChartColors.bg,
    );

    _drawOuterRing(canvas, Offset(cx, cy), radius);
    _drawOuterDegrees(canvas, Offset(cx, cy), radius);
    _drawDegreeTicks(canvas, Offset(cx, cy), radius);
    _drawMountainRing(canvas, Offset(cx, cy), radius);
    _drawMountainArrow(canvas, Offset(cx, cy), radius);
    _drawMansionRing(canvas, Offset(cx, cy), radius);
    _drawPlanets(canvas, Offset(cx, cy), radius);
    _drawCenterCompass(canvas, Offset(cx, cy), radius);
  }

  // ===== Outer ring lines =====
  void _drawOuterRing(Canvas canvas, Offset c, double R) {
    var p = Paint()..style = PaintingStyle.stroke;
    
    // Outermost edge
    p..strokeWidth = 1.5..color = ChartColors.ringOutline;
    canvas.drawCircle(c, R * RingPos.outermost, p);
    
    // Outer line
    p..strokeWidth = 1.0..color = ChartColors.ringOutline;
    canvas.drawCircle(c, R * RingPos.outerLine, p);
    
    // Ring edge (outer boundary of mountain ring)
    p..strokeWidth = 0.5..color = ChartColors.ringThin;
    canvas.drawCircle(c, R * RingPos.ringOuter, p);
    
    // Bold dividers
    p..strokeWidth = 1.5..color = ChartColors.dividerBold;
    canvas.drawCircle(c, R * RingPos.dividerOuter, p);
    canvas.drawCircle(c, R * RingPos.dividerInner, p);
    
    // Inner thin rings
    p..strokeWidth = 0.5..color = ChartColors.ringThin;
    canvas.drawCircle(c, R * RingPos.stellarOuter, p);
    canvas.drawCircle(c, R * RingPos.stellarInner, p);
    canvas.drawCircle(c, R * RingPos.tickInner, p);
    canvas.drawCircle(c, R * RingPos.ring3, p);
    canvas.drawCircle(c, R * RingPos.ring2, p);
    canvas.drawCircle(c, R * RingPos.ring1, p);
    
    // Center compass outer boundary
    p..strokeWidth = 1.0..color = ChartColors.ringOutline;
    canvas.drawCircle(c, R * RingPos.centerOuter, p);
  }

  // ===== Outer 360-degree ticks =====
  void _drawOuterDegrees(Canvas canvas, Offset c, double R) {
    double outerR = R * RingPos.outermost;
    var lp = Paint()..style = PaintingStyle.stroke;
    var lblStyle = TextStyle(
      color: ChartColors.ringOutline, fontSize: 7, fontWeight: FontWeight.bold);
    for (int deg = 0; deg < 360; deg++) {
      double aRad = _degToRad(deg + 90.0 + data.trueNorthMagneticShift);
      double ca = math.cos(aRad), sa = math.sin(aRad);
      if (deg % 15 == 0) {
        // 15-degree tick + label outside ring
        lp..color = ChartColors.ringOutline..strokeWidth = 0.6;
        Offset o = Offset(c.dx + ca * outerR, c.dy + sa * outerR);
        Offset n = Offset(c.dx + ca * (outerR - 12), c.dy + sa * (outerR - 12));
        canvas.drawLine(n, o, lp);
        Offset lbl = Offset(c.dx + ca * (outerR + 11), c.dy + sa * (outerR + 11));
        var tp = TextPainter(
          text: TextSpan(text: deg.toString(), style: lblStyle),
          textDirection: TextDirection.ltr);
        tp.layout();
        tp.paint(canvas, lbl - Offset(tp.width / 2, tp.height / 2));
      } else if (deg % 5 == 0) {
        // 5-degree tick
        lp..color = ChartColors.ringOutline..strokeWidth = 0.3;
        Offset o = Offset(c.dx + ca * outerR, c.dy + sa * outerR);
        Offset n = Offset(c.dx + ca * (outerR - 6), c.dy + sa * (outerR - 6));
        canvas.drawLine(n, o, lp);
      } else {
        // 1-degree tick
        lp..color = Color(0xFF999999)..strokeWidth = 0.35;
        Offset o = Offset(c.dx + ca * outerR, c.dy + sa * outerR);
        Offset n = Offset(c.dx + ca * (outerR - 3), c.dy + sa * (outerR - 3));
        canvas.drawLine(n, o, lp);
      }
    }
  }

  // ===== 二十八宿 =====
  void _drawMansionRing(Canvas canvas, Offset c, double R) {
    double innerR = R * RingPos.stellarInner;
    double outerR = R * RingPos.stellarOuter;
    double textR = (innerR + outerR) / 2;
    
    var segPaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 0.5;
    var lblStyle = TextStyle(
      color: ChartColors.mansionText,
      fontSize: 7,
      fontWeight: FontWeight.bold,
    );
    double cumulative = 0.0;
    for (int i = 0; i < lunarMansions.length; i++) {
      double wDeg = lunarMansions[i].width;
      double sRad = _degToRad(cumulative + 90);
      bool isMajor = (i % 7 == 0);
      segPaint..color = isMajor ? ChartColors.mansionDivider : ChartColors.mansionMinor
              ..strokeWidth = isMajor ? 1.0 : 0.3;
      Offset o = Offset(c.dx + math.cos(sRad) * outerR, c.dy + math.sin(sRad) * outerR);
      Offset n = Offset(c.dx + math.cos(sRad) * innerR, c.dy + math.sin(sRad) * innerR);
      canvas.drawLine(n, o, segPaint);
      double mRad = _degToRad(cumulative + wDeg / 2 + 90);
      Offset tp = Offset(c.dx + math.cos(mRad) * textR, c.dy + math.sin(mRad) * textR);
      var t = TextPainter(
        text: TextSpan(text: lunarMansions[i].name, style: lblStyle),
        textDirection: TextDirection.ltr,
      );
      t.layout();
      t.paint(canvas, tp - Offset(t.width / 2, t.height / 2));
      cumulative += wDeg;
    }
  }

  // ===== 二十四山 =====
  void _drawMountainRing(Canvas canvas, Offset c, double R) {
    final double mR = R * RingPos.mountainRing;
    final double sectorInner = R * RingPos.dividerOuter;
    final double sectorOuter = R * RingPos.ringOuter;
    
    var lp = Paint()..style = PaintingStyle.stroke;
    var nameStyle = TextStyle(
      color: ChartColors.mountainText,
      fontSize: 12,
      fontWeight: FontWeight.bold,
    );
    for (int i = 0; i < 24; i++) {
      // Sector boundary line
      double bRad = _degToRad(mountainAngles[i] - 7.5 + 90);
      double ca = math.cos(bRad), sa = math.sin(bRad);
      lp..color = ChartColors.otherMountain..strokeWidth = 0.6;
      Offset o = Offset(c.dx + ca * sectorOuter, c.dy + sa * sectorOuter);
      Offset n = Offset(c.dx + ca * sectorInner, c.dy + sa * sectorInner);
      canvas.drawLine(n, o, lp);
      
      // Mountain name at sector center
      double cRad = _degToRad(mountainAngles[i] + 90);
      Offset namePos = Offset(c.dx + math.cos(cRad) * mR, c.dy + math.sin(cRad) * mR);
      var nt = TextPainter(
        text: TextSpan(text: mountainNames[i], style: nameStyle),
        textDirection: TextDirection.ltr,
      );
      nt.layout();
      nt.paint(canvas, namePos - Offset(nt.width / 2, nt.height / 2));
    }
  }

  // ===== Center compass crosshair =====
  void _drawCenterCompass(Canvas canvas, Offset c, double R) {
    double compassR = R * RingPos.centerOuter - 2;
    var crossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5
      ..color = ChartColors.compassCross;
    canvas.drawLine(Offset(c.dx, c.dy - compassR), Offset(c.dx, c.dy + compassR), crossPaint);
    canvas.drawLine(Offset(c.dx - compassR, c.dy), Offset(c.dx + compassR, c.dy), crossPaint);
    canvas.drawCircle(c, 2.5, Paint()..color = ChartColors.centerDot..style = PaintingStyle.fill);
  }

  // ===== 星宿 labels =====
  void _drawPlanets(Canvas canvas, Offset c, double R) {
    const names = ['日', '月', '水', '金', '火', '木', '土', '罗', '计', '孛', '气'];
    const Color labelBlue = Color(0xFF4499dd);
    double outerR = R * RingPos.outermost;
    double rA = R * 0.365;
    double rB = R * 0.335;

    // ---- 黄道静盘 (Ecliptic) - Moira mapping: ecl 0 -> compass 315 ----
    List<int> order = [];
    for (int i = 0; i <= 10; i++) {
      if (!data.planetLongitudes[i].isNaN && data.planetLongitudes[i] != 0) {
        order.add(i);
      }
    }
    order.sort((a, b) => data.planetLongitudes[a].compareTo(data.planetLongitudes[b]));

    for (int idx = 0; idx < order.length; idx++) {
      int i = order[idx];
      double chartDeg = (315.0 - data.planetLongitudes[i]) % 360.0;
      if (chartDeg < 0) chartDeg += 360.0;
      double aRad = _degToRad(chartDeg + 90);
      double ca = math.cos(aRad), sa = math.sin(aRad);
      double labelR = (idx % 2 == 0) ? rA : rB;
      Offset labelPos = Offset(c.dx + ca * labelR, c.dy + sa * labelR);
      Offset outerPos = Offset(c.dx + ca * outerR, c.dy + sa * outerR);
      canvas.drawLine(labelPos, outerPos, Paint()
        ..color = labelBlue.withAlpha(60)
        ..style = PaintingStyle.stroke..strokeWidth = 0.5);
      var tp = TextPainter(
        text: TextSpan(text: names[i], style: TextStyle(color: labelBlue, fontSize: 10, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr);
      tp.layout();
      tp.paint(canvas, labelPos - Offset(tp.width / 2, tp.height / 2));
    }

    // ---- 地平动盘 (Horizon) - positioned by compass azimuth ----
    const Color labelGreen = Color(0xFF44aa44);
    List<int> hOrder = [];
    for (int i = 0; i <= 10; i++) {
      if (!data.planetAzimuths[i].isNaN && data.planetAzimuths[i] != 0) {
        hOrder.add(i);
      }
    }
    if (hOrder.isNotEmpty) {
      hOrder.sort((a, b) => data.planetAzimuths[a].compareTo(data.planetAzimuths[b]));
      double hR = R * 0.47;
      for (int idx = 0; idx < hOrder.length; idx++) {
        int i = hOrder[idx];
        double aRad = _degToRad(data.planetAzimuths[i] + 90);
        double ca = math.cos(aRad), sa = math.sin(aRad);
        Offset labelPos = Offset(c.dx + ca * hR, c.dy + sa * hR);
        Offset outerPos = Offset(c.dx + ca * outerR, c.dy + sa * outerR);
        canvas.drawLine(labelPos, outerPos, Paint()
          ..color = labelGreen.withAlpha(60)
          ..style = PaintingStyle.stroke..strokeWidth = 0.5);
        var tp = TextPainter(
          text: TextSpan(text: names[i], style: TextStyle(color: labelGreen, fontSize: 10, fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr);
        tp.layout();
        tp.paint(canvas, labelPos - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  // ===== Internal degree ticks (30-deg and 5-deg) =====
  void _drawDegreeTicks(Canvas canvas, Offset c, double R) {
    double tickOuter = R * RingPos.dividerInner;
    double tick30 = R * RingPos.tickInner;
    double tick5 = (tickOuter + tick30) / 2;
    var lp = Paint()..style = PaintingStyle.stroke;
    for (int deg = 0; deg < 360; deg++) {
      double aRad = _degToRad(deg + 90.0 + data.trueNorthMagneticShift);
      if (deg % 30 == 0) {
        lp..color = ChartColors.mountainText..strokeWidth = 1.0;
      } else if (deg % 5 == 0) {
        lp..color = ChartColors.ringThin..strokeWidth = 0.3;
      } else {
        continue;
      }
      double inner = (deg % 30 == 0) ? tick30 : tick5;
      Offset o = Offset(c.dx + math.cos(aRad) * tickOuter, c.dy + math.sin(aRad) * tickOuter);
      Offset n = Offset(c.dx + math.cos(aRad) * inner, c.dy + math.sin(aRad) * inner);
      canvas.drawLine(n, o, lp);
    }
  }

  // ===== Mountain direction arrow =====
  void _drawMountainArrow(Canvas canvas, Offset c, double R) {
    if (data.mountainPos.isNaN) return;
    double tipAngleRad = _degToRad(90.0 + data.trueNorthMagneticShift);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(tipAngleRad);
    double dist = R * RingPos.centerOuter * 0.85;
    double len = dist * 0.35;
    var arrowPaint = Paint()
      ..color = const Color(0xFFCC5500)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-dist, 0), Offset(dist, 0), arrowPaint);
    canvas.drawLine(Offset(-dist, 0), Offset(-dist + len, -len), arrowPaint);
    canvas.drawLine(Offset(-dist, 0), Offset(-dist + len, len), arrowPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ChartPainter oldDelegate) => true;
}
