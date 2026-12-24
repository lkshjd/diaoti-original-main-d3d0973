import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'tokens.dart';

/// A panoramic wash on the launcher and a narrow strip on inner pages.
class InkLandscape extends CustomPainter {
  const InkLandscape({
    this.compact = false,
    this.celestial = const Color(0xffbd462c),
    this.birds = const Color(0xff46453d),
    this.ridgeFar = const Color(0xffb6bcb0),
    this.ridgeNear = const Color(0xff445f58),
  });

  factory InkLandscape.fromPalette(
    SuiyiPalette palette, {
    bool compact = false,
  }) => InkLandscape(
    compact: compact,
    celestial: palette.celestial,
    birds: palette.birds,
    ridgeFar: palette.ridgeFar,
    ridgeNear: palette.ridgeNear,
  );

  final bool compact;
  final Color celestial;
  final Color birds;
  final Color ridgeFar;
  final Color ridgeNear;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    if (w <= 0 || h <= 0) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final sun = Offset(w * (compact ? .69 : .58), h * (compact ? .55 : .36));
    final radius = compact ? 6.0 : math.min(w * .055, 24.0);
    canvas.drawCircle(sun, radius, Paint()..color = celestial);
    if (!compact && w >= 350) {
      final birdBrush = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = birds;
      for (final offset in [const Offset(-66, 8), const Offset(-45, -6)]) {
        final p = sun + offset;
        canvas.drawPath(
          Path()
            ..moveTo(p.dx - 8, p.dy - 3)
            ..relativeQuadraticBezierTo(5, -1, 8, 3)
            ..relativeQuadraticBezierTo(2, -5, 8, -6),
          birdBrush,
        );
      }
    }
    // Different ridge silhouettes with a wash of paper light at their feet.
    const ridges = [
      [.83, .71, .63, .50, .60, .52, .65, .53, .42, .27, .39],
      [.58, .64, .48, .61, .73, .68, .57, .64, .51, .43, .51],
      [.76, .64, .68, .76, .69, .78, .72, .57, .68, .55, .45],
      [.95, .81, .89, .80, .84, .73, .84, .76, .62, .74, .63],
      [.89, .94, .90, .96, .92, .89, .77, .84, .78, .64, .57],
    ];
    for (final (layer, ridge) in ridges.indexed) {
      final path = Path()..moveTo(0, h);
      final random = math.Random(72 + layer);
      double noise = 0;
      for (var x = 0.0; x < w; x += 1.5) {
        final t = x / w * (ridge.length - 1);
        final i = t.floor();
        noise = noise * .83 + (random.nextDouble() - .5) * .028;
        final y =
            ridge[i] +
            (ridge[i + 1] - ridge[i]) * (t - i) +
            noise +
            .018 * math.sin(x * .095 + layer * 3) +
            .008 * math.cos(x * .34);
        path.lineTo(x, h * (compact ? y : .24 + .76 * y));
      }
      path
        ..lineTo(w, h * (compact ? ridge.last : .24 + .76 * ridge.last))
        ..lineTo(w, h)
        ..close();
      final ink = Color.lerp(ridgeFar, ridgeNear, layer / 4)!;
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            ink.withValues(alpha: .76),
            ink.withValues(alpha: layer == 4 ? .52 : .06),
          ],
        ).createShader(Rect.fromLTRB(0, h * (.31 + layer * .09), w, h));
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(InkLandscape oldDelegate) =>
      compact != oldDelegate.compact ||
      celestial != oldDelegate.celestial ||
      birds != oldDelegate.birds ||
      ridgeFar != oldDelegate.ridgeFar ||
      ridgeNear != oldDelegate.ridgeNear;
}

/// The title and actions stay outside the illustrated lower edge.
class MountainEdge extends RoundedRectangleBorder {
  const MountainEdge({
    super.side,
    super.borderRadius,
    this.celestial = const Color(0xffbd462c),
    this.ridgeFar = const Color(0xffb6bcb0),
    this.ridgeNear = const Color(0xff445f58),
  });

  factory MountainEdge.fromPalette(SuiyiPalette palette) => MountainEdge(
    celestial: palette.celestial,
    ridgeFar: palette.ridgeFar,
    ridgeNear: palette.ridgeNear,
  );

  final Color celestial;
  final Color ridgeFar;
  final Color ridgeNear;

  @override
  MountainEdge copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
    Color? celestial,
    Color? ridgeFar,
    Color? ridgeNear,
  }) => MountainEdge(
    side: side ?? this.side,
    borderRadius: borderRadius ?? this.borderRadius,
    celestial: celestial ?? this.celestial,
    ridgeFar: ridgeFar ?? this.ridgeFar,
    ridgeNear: ridgeNear ?? this.ridgeNear,
  );

  @override
  ShapeBorder scale(double t) => MountainEdge(
    side: side.scale(t),
    borderRadius: borderRadius * t,
    celestial: celestial,
    ridgeFar: ridgeFar,
    ridgeNear: ridgeNear,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is MountainEdge) {
      return MountainEdge(
        side: BorderSide.lerp(a.side, side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          a.borderRadius,
          borderRadius,
          t,
        )!,
        celestial: Color.lerp(a.celestial, celestial, t)!,
        ridgeFar: Color.lerp(a.ridgeFar, ridgeFar, t)!,
        ridgeNear: Color.lerp(a.ridgeNear, ridgeNear, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is MountainEdge) {
      return MountainEdge(
        side: BorderSide.lerp(side, b.side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          borderRadius,
          b.borderRadius,
          t,
        )!,
        celestial: Color.lerp(celestial, b.celestial, t)!,
        ridgeFar: Color.lerp(ridgeFar, b.ridgeFar, t)!,
        ridgeNear: Color.lerp(ridgeNear, b.ridgeNear, t)!,
      );
    }
    if (b is RoundedRectangleBorder) {
      return MountainEdge(
        side: BorderSide.lerp(side, b.side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          borderRadius,
          b.borderRadius,
          t,
        )!,
        celestial: celestial,
        ridgeFar: ridgeFar,
        ridgeNear: ridgeNear,
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final height = math.min(26.0, rect.height * .35);
    canvas.save();
    canvas.translate(rect.left, rect.bottom - height);
    InkLandscape(
      compact: true,
      celestial: celestial,
      ridgeFar: ridgeFar,
      ridgeNear: ridgeNear,
    ).paint(canvas, Size(rect.width, height));
    canvas.restore();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MountainEdge &&
          other.runtimeType == runtimeType &&
          other.side == side &&
          other.borderRadius == borderRadius &&
          other.celestial == celestial &&
          other.ridgeFar == ridgeFar &&
          other.ridgeNear == ridgeNear;

  @override
  int get hashCode =>
      Object.hash(side, borderRadius, celestial, ridgeFar, ridgeNear);
}

/// Fine corner marks inspired by the ruled borders of woodblock prints.
class FolioBorder extends RoundedRectangleBorder {
  const FolioBorder({
    super.side = const BorderSide(color: Color(0xffdcd1b9)),
    super.borderRadius = const BorderRadius.all(Radius.circular(5)),
    this.cornerColor = const Color(0xffb78a50),
  });

  factory FolioBorder.fromPalette(SuiyiPalette palette) => FolioBorder(
    side: BorderSide(color: palette.rule),
    cornerColor: palette.folioCorner,
  );

  final Color cornerColor;

  @override
  FolioBorder copyWith({
    BorderSide? side,
    BorderRadiusGeometry? borderRadius,
    Color? cornerColor,
  }) => FolioBorder(
    side: side ?? this.side,
    borderRadius: borderRadius ?? this.borderRadius,
    cornerColor: cornerColor ?? this.cornerColor,
  );

  @override
  ShapeBorder scale(double t) => FolioBorder(
    side: side.scale(t),
    borderRadius: borderRadius * t,
    cornerColor: cornerColor,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is FolioBorder) {
      return FolioBorder(
        side: BorderSide.lerp(a.side, side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          a.borderRadius,
          borderRadius,
          t,
        )!,
        cornerColor: Color.lerp(a.cornerColor, cornerColor, t)!,
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) {
    if (b is FolioBorder) {
      return FolioBorder(
        side: BorderSide.lerp(side, b.side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          borderRadius,
          b.borderRadius,
          t,
        )!,
        cornerColor: Color.lerp(cornerColor, b.cornerColor, t)!,
      );
    }
    if (b is RoundedRectangleBorder) {
      return FolioBorder(
        side: BorderSide.lerp(side, b.side, t),
        borderRadius: BorderRadiusGeometry.lerp(
          borderRadius,
          b.borderRadius,
          t,
        )!,
        cornerColor: cornerColor,
      );
    }
    return super.lerpTo(b, t);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    if (rect.width < 140 || rect.height < 76) return;
    final line = Paint()
      ..color = cornerColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final corner in [rect.topLeft, rect.bottomRight]) {
      final sign = corner == rect.topLeft ? 1.0 : -1.0;
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx + sign * 15, corner.dy + sign * 4)
          ..relativeLineTo(-11 * sign, 0)
          ..relativeLineTo(0, 11 * sign),
        line,
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FolioBorder &&
          other.runtimeType == runtimeType &&
          other.side == side &&
          other.borderRadius == borderRadius &&
          other.cornerColor == cornerColor;

  @override
  int get hashCode => Object.hash(side, borderRadius, cornerColor);
}
