import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:diaoti_flutter/utils/star_mansions_calc.dart';

/// 五主度标注数据
class WuZhuDuMarker {
  final String label;
  final double degree;
  final Color color;
  WuZhuDuMarker({
    required this.label,
    required this.degree,
    required this.color,
  });
}

/// 二十八宿黄道分布极坐标图 - 全局响应式
class MansionsChartPainter extends CustomPainter {
  final List<MansionResult> data;
  final String timeStr;
  final List<WuZhuDuMarker> markers;

  static const Map<String, _SiXiang> _siXiangMap = {
    '角': _SiXiang.qingLong,
    '亢': _SiXiang.qingLong,
    '氐': _SiXiang.qingLong,
    '房': _SiXiang.qingLong,
    '心': _SiXiang.qingLong,
    '尾': _SiXiang.qingLong,
    '箕': _SiXiang.qingLong,
    '斗': _SiXiang.xuanWu,
    '牛': _SiXiang.xuanWu,
    '女': _SiXiang.xuanWu,
    '虚': _SiXiang.xuanWu,
    '危': _SiXiang.xuanWu,
    '室': _SiXiang.xuanWu,
    '壁': _SiXiang.xuanWu,
    '奎': _SiXiang.baiHu,
    '娄': _SiXiang.baiHu,
    '胃': _SiXiang.baiHu,
    '昴': _SiXiang.baiHu,
    '毕': _SiXiang.baiHu,
    '觜': _SiXiang.baiHu,
    '参': _SiXiang.baiHu,
    '井': _SiXiang.zhuQue,
    '鬼': _SiXiang.zhuQue,
    '柳': _SiXiang.zhuQue,
    '星': _SiXiang.zhuQue,
    '张': _SiXiang.zhuQue,
    '翼': _SiXiang.zhuQue,
    '轸': _SiXiang.zhuQue,
  };

  static const Map<_SiXiang, List<Color>> _siXiangColors = {
    _SiXiang.qingLong: [Color(0xFF4A7FB5), Color(0xFF8BB8E0)],
    _SiXiang.xuanWu: [Color(0xFF5A5A6A), Color(0xFF9A9AAA)],
    _SiXiang.baiHu: [Color(0xFFD4C4A0), Color(0xFFF0E8D0)],
    _SiXiang.zhuQue: [Color(0xFFC05040), Color(0xFFE89888)],
  };

  static const Map<_SiXiang, String> _siXiangNames = {
    _SiXiang.qingLong: '东方青龙',
    _SiXiang.xuanWu: '北方玄武',
    _SiXiang.baiHu: '西方白虎',
    _SiXiang.zhuQue: '南方朱雀',
  };

  final Map<_SiXiang, int> _siXiangCounter = {};

  MansionsChartPainter({
    required this.data,
    required this.timeStr,
    this.markers = const [],
  });

  Color _getColor(String name) {
    final sx = _siXiangMap[name] ?? _SiXiang.qingLong;
    final count = _siXiangCounter[sx] ?? 0;
    _siXiangCounter[sx] = count + 1;
    return _siXiangColors[sx]![count % 2];
  }

  @override
  void paint(Canvas canvas, Size size) {
    _siXiangCounter.clear();

    final w = size.width;
    final h = size.height;
    final s = math.min(w, h) / 400.0;

    // 圆心略微下移，给标题和图例留空间
    final centerY = h * 0.52;
    final center = Offset(w / 2, centerY);

    final padding = 52.0 * s;
    final radius = math.min(w / 2, centerY) - padding;

    final tickR = radius * 0.58;
    final innerR = radius * 0.63;
    final outerR = radius * 0.78;
    // 外圈标签：两层半径，防重叠
    final textR1 = radius * 0.88;
    final textR2 = radius * 0.98;

    final fsMansion = 8.5 * s;
    final fsTick = 7.5 * s;
    final fsLegend = 9.0 * s;
    final fsTitle = 13.0 * s;

    // 背景
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFFFDFCF5),
    );

    _drawTicks(canvas, center, tickR, innerR, fsTick, s);
    _drawGrid(canvas, center, innerR, outerR, s);

    for (int i = 0; i < data.length; i++) {
      final d = data[i];
      final color = _getColor(d.name);
      final startAngle = _lonToAngle(d.lonDeg);
      final sweepAngle = -d.width * math.pi / 180.0;
      _drawSector(
        canvas,
        center,
        innerR,
        outerR,
        startAngle,
        sweepAngle,
        color,
        s,
      );
    }

    // 外圈标签（防重叠）
    _drawMansionLabels(canvas, center, textR1, textR2, fsMansion);

    // 五主度：只画指针，不画文字
    _drawMarkerPointers(canvas, center, tickR, innerR, s);

    // 左上角：五主度图例
    _drawMarkerLegend(canvas, fsLegend, s);

    // 四象图例（圆心区域）
    _drawSiXiangLegend(canvas, center, fsLegend, s);

    // 标题
    _drawTitle(canvas, size, fsTitle);
  }

  double _lonToAngle(double lon) {
    return -(lon * math.pi / 180.0) - math.pi / 2;
  }

  // ========== 内圆刻度 ==========
  void _drawTicks(
    Canvas canvas,
    Offset center,
    double tickR,
    double innerR,
    double fontSize,
    double s,
  ) {
    canvas.drawCircle(
      center,
      tickR,
      Paint()
        ..color = Colors.grey.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5 * s,
    );

    final gap = innerR - tickR;
    final shortLen = gap * 0.30;
    final longLen = gap * 0.65;

    for (int deg = 0; deg < 360; deg++) {
      final angle = _lonToAngle(deg.toDouble());
      final isLong = (deg % 5 == 0);
      final len = isLong ? longLen : shortLen;
      final x1 = center.dx + tickR * math.cos(angle);
      final y1 = center.dy - tickR * math.sin(angle);
      final x2 = center.dx + (tickR + len) * math.cos(angle);
      final y2 = center.dy - (tickR + len) * math.sin(angle);
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = isLong
              ? Colors.black.withOpacity(0.45)
              : Colors.grey.withOpacity(0.25)
          ..strokeWidth = (isLong ? 0.8 : 0.4) * s,
      );

      if (deg % 30 == 0) {
        final numR = tickR - 10 * s;
        final nx = center.dx + numR * math.cos(angle);
        final ny = center.dy - numR * math.sin(angle);
        final tp = TextPainter(
          text: TextSpan(
            text: '$deg',
            style: TextStyle(color: Colors.grey[600], fontSize: fontSize),
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        );
        tp.layout();
        tp.paint(canvas, Offset(nx - tp.width / 2, ny - tp.height / 2));
      }
    }
  }

  // ========== 五主度：只画指针（重叠时错开长度） ==========
  void _drawMarkerPointers(
    Canvas canvas,
    Offset center,
    double tickR,
    double innerR,
    double s,
  ) {
    if (markers.isEmpty) return;

    // 按度数排序，检测重叠后逐级加长
    final sorted = List<int>.generate(markers.length, (i) => i);
    sorted.sort((a, b) => markers[a].degree.compareTo(markers[b].degree));

    // 计算每个 marker 的指针长度级别
    final baseLen = 10.0 * s;
    final stepLen = 5.0 * s; // 每级多出的长度
    const overlapThreshold = 3.0; // 度数差<3°视为重叠
    final Map<int, int> levelMap = {}; // index -> level (0基础, 1加长, 2更长...)

    int currentLevel = 0;
    levelMap[sorted[0]] = 0;
    for (int i = 1; i < sorted.length; i++) {
      final prevDeg = markers[sorted[i - 1]].degree;
      final curDeg = markers[sorted[i]].degree;
      double diff = (curDeg - prevDeg).abs();
      if (diff > 180) diff = 360 - diff;

      if (diff < overlapThreshold) {
        currentLevel++;
      } else {
        currentLevel = 0;
      }
      levelMap[sorted[i]] = currentLevel;
    }

    // 绘制：先画长的（level高），后画短的（level低）
    // 这样短指针覆盖在长指针上，长指针从底下露出来
    final drawOrder = List<int>.generate(markers.length, (i) => i);
    drawOrder.sort((a, b) => (levelMap[b] ?? 0).compareTo(levelMap[a] ?? 0));

    for (final i in drawOrder) {
      final m = markers[i];
      final level = levelMap[i] ?? 0;
      final pointerLen = baseLen + level * stepLen;
      final angle = _lonToAngle(m.degree);

      // 指针线（从刻度圆向内）
      final x1 = center.dx + tickR * math.cos(angle);
      final y1 = center.dy - tickR * math.sin(angle);
      final x2 = center.dx + (tickR - pointerLen) * math.cos(angle);
      final y2 = center.dy - (tickR - pointerLen) * math.sin(angle);
      canvas.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = m.color
          ..strokeWidth = 1.2 * s,
      );

      // 小圆点标记
      final dotR = tickR + 3 * s;
      canvas.drawCircle(
        Offset(
          center.dx + dotR * math.cos(angle),
          center.dy - dotR * math.sin(angle),
        ),
        2.2 * s,
        Paint()..color = m.color,
      );
    }
  }

  // ========== 左上角：五主度图例 ==========
  void _drawMarkerLegend(Canvas canvas, double fontSize, double s) {
    if (markers.isEmpty) return;

    final x0 = 8.0 * s;
    final y0 = 8.0 * s;
    final lineH = 14.0 * s;
    final barW = 14.0 * s;
    final barH = 3.0 * s;

    // 半透明背景
    final bgH = lineH * markers.length + 8 * s;
    final bgW = 120.0 * s;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x0 - 2 * s, y0 - 2 * s, bgW, bgH),
        Radius.circular(4 * s),
      ),
      Paint()..color = Colors.white.withOpacity(0.85),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x0 - 2 * s, y0 - 2 * s, bgW, bgH),
        Radius.circular(4 * s),
      ),
      Paint()
        ..color = Colors.grey.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5 * s,
    );

    for (int i = 0; i < markers.length; i++) {
      final m = markers[i];
      final y = y0 + i * lineH;

      // 色条
      canvas.drawRect(
        Rect.fromLTWH(x0, y + (lineH - barH) / 2, barW, barH),
        Paint()..color = m.color,
      );

      // 文字
      final tp = TextPainter(
        text: TextSpan(
          text: '${m.label} ${m.degree.toStringAsFixed(1)}°',
          style: TextStyle(
            color: m.color,
            fontSize: fontSize,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(x0 + barW + 4 * s, y + (lineH - tp.height) / 2));
    }
  }

  // ========== 网格 ==========
  void _drawGrid(
    Canvas canvas,
    Offset center,
    double innerR,
    double outerR,
    double s,
  ) {
    final gridPaint = Paint()
      ..color = Colors.grey.withOpacity(0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5 * s;
    canvas.drawCircle(center, innerR, gridPaint);
    canvas.drawCircle(center, outerR, gridPaint);

    for (int i = 0; i < 12; i++) {
      final angle = _lonToAngle(i * 30.0);
      canvas.drawLine(
        Offset(
          center.dx + innerR * math.cos(angle),
          center.dy - innerR * math.sin(angle),
        ),
        Offset(
          center.dx + outerR * 1.02 * math.cos(angle),
          center.dy - outerR * 1.02 * math.sin(angle),
        ),
        gridPaint,
      );
    }
  }

  // ========== 扇形 ==========
  void _drawSector(
    Canvas canvas,
    Offset center,
    double innerR,
    double outerR,
    double startAngle,
    double sweepAngle,
    Color color,
    double s,
  ) {
    final path = Path();
    path.moveTo(
      center.dx + outerR * math.cos(startAngle),
      center.dy - outerR * math.sin(startAngle),
    );
    const steps = 20;
    for (int i = 1; i <= steps; i++) {
      final a = startAngle + sweepAngle * i / steps;
      path.lineTo(
        center.dx + outerR * math.cos(a),
        center.dy - outerR * math.sin(a),
      );
    }
    final endAngle = startAngle + sweepAngle;
    path.lineTo(
      center.dx + innerR * math.cos(endAngle),
      center.dy - innerR * math.sin(endAngle),
    );
    for (int i = steps - 1; i >= 0; i--) {
      final a = startAngle + sweepAngle * i / steps;
      path.lineTo(
        center.dx + innerR * math.cos(a),
        center.dy - innerR * math.sin(a),
      );
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.black.withOpacity(0.4)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7 * s,
    );
  }

  // ========== 外圈标签（防重叠：双层交错） ==========
  void _drawMansionLabels(
    Canvas canvas,
    Offset center,
    double textR1,
    double textR2,
    double fontSize,
  ) {
    if (data.isEmpty) return;

    // 收集每个标签的中心角度
    final List<double> midAngles = [];
    for (final d in data) {
      final startAngle = _lonToAngle(d.lonDeg);
      final sweepAngle = -d.width * math.pi / 180.0;
      midAngles.add(startAngle + sweepAngle / 2);
    }

    // 判断相邻标签是否太近（角度差小于阈值）
    // 如果太近则推到外层，形成内外交错
    final minAngleSep = 10.0 * math.pi / 180.0; // 约10度
    final List<bool> useOuter = List.filled(data.length, false);

    for (int i = 0; i < data.length; i++) {
      final prev = (i - 1 + data.length) % data.length;
      double diff = (midAngles[i] - midAngles[prev]).abs();
      if (diff > math.pi) diff = 2 * math.pi - diff;

      if (diff < minAngleSep) {
        // 与前一个太近，交错：如果前一个在内层，这个去外层，反之亦然
        useOuter[i] = !useOuter[prev];
      }
    }

    for (int i = 0; i < data.length; i++) {
      final d = data[i];
      final r = useOuter[i] ? textR2 : textR1;
      final x = center.dx + r * math.cos(midAngles[i]);
      final y = center.dy - r * math.sin(midAngles[i]);
      final tp = TextPainter(
        text: TextSpan(
          text: '${d.name}\n${d.width.toStringAsFixed(1)}°',
          style: TextStyle(
            color: Colors.black87,
            fontSize: fontSize,
            height: 1.2,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }

  // ========== 四象图例（圆心） ==========
  void _drawSiXiangLegend(
    Canvas canvas,
    Offset center,
    double fontSize,
    double s,
  ) {
    final legends = [
      _SiXiang.qingLong,
      _SiXiang.xuanWu,
      _SiXiang.baiHu,
      _SiXiang.zhuQue,
    ];
    final boxSize = 9.0 * s;
    final lineH = 14.0 * s;
    final startY = center.dy - (legends.length * lineH) / 2;
    final startX = center.dx - 38 * s;

    for (int i = 0; i < legends.length; i++) {
      final sx = legends[i];
      final colors = _siXiangColors[sx]!;
      final name = _siXiangNames[sx]!;
      final y = startY + i * lineH;
      canvas.drawRect(
        Rect.fromLTWH(startX, y, boxSize, boxSize),
        Paint()..color = colors[0],
      );
      canvas.drawRect(
        Rect.fromLTWH(startX, y, boxSize, boxSize),
        Paint()
          ..color = Colors.black54
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5 * s,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(color: Colors.black87, fontSize: fontSize),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(startX + boxSize + 3 * s, y - 1 * s));
    }
  }

  // ========== 标题 ==========
  void _drawTitle(Canvas canvas, Size size, double fontSize) {
    final tp = TextPainter(
      text: TextSpan(
        text: '二十八宿黄道分布图  时间：$timeStr',
        style: TextStyle(
          color: Colors.black,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset((size.width - tp.width) / 2, 4));
  }

  @override
  bool shouldRepaint(covariant MansionsChartPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.timeStr != timeStr ||
        oldDelegate.markers != markers;
  }
}

enum _SiXiang { qingLong, xuanWu, baiHu, zhuQue }

/// 包装Widget - 响应式
class MansionsChart extends StatelessWidget {
  final List<MansionResult> data;
  final String timeStr;
  final List<WuZhuDuMarker> markers;

  const MansionsChart({
    super.key,
    required this.data,
    required this.timeStr,
    this.markers = const [],
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth;
        return SizedBox(
          width: side,
          height: side,
          child: CustomPaint(
            size: Size(side, side),
            painter: MansionsChartPainter(
              data: data,
              timeStr: timeStr,
              markers: markers,
            ),
          ),
        );
      },
    );
  }
}
