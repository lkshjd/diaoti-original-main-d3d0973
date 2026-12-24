import 'package:flutter/material.dart';

abstract final class SuiyiMetrics {
  static const controlRadius = BorderRadius.all(Radius.circular(5));
  static const sheetRadius = BorderRadius.vertical(top: Radius.circular(12));
  static const tapTarget = Size(48, 48);
  static const navigationHeight = 66.0;
  static const gutter = 16.0;
  static const gap = 8.0;
}

/// Theme-aware semantic colours for paper surfaces, landscape illustration,
/// woodblock ornaments, and traditional divination charts.
@immutable
class SuiyiPalette extends ThemeExtension<SuiyiPalette> {
  const SuiyiPalette({
    required this.paper,
    required this.panel,
    required this.wash,
    required this.ink,
    required this.mutedInk,
    required this.quiet,
    required this.faded,
    required this.rule,
    required this.accent,
    required this.secondary,
    required this.forest,
    required this.folioCorner,
    required this.seal,
    required this.celestial,
    required this.birds,
    required this.ridgeFar,
    required this.ridgeNear,
    required this.metal,
    required this.wood,
    required this.water,
    required this.fire,
    required this.earth,
    required this.favorable,
    required this.adverse,
    required this.neutral,
    required this.yin,
    required this.yinWash,
    required this.yang,
    required this.yangWash,
    required this.indigo,
    required this.plum,
    required this.violet,
    required this.jade,
    required this.jadeWash,
    required this.cinnabarWash,
    required this.skyWash,
    required this.ochre,
    required this.gold,
    required this.tan,
    required this.inkWater,
  });

  final Color paper;
  final Color panel;
  final Color wash;
  final Color ink;
  final Color mutedInk;
  final Color quiet;
  final Color faded;
  final Color rule;
  final Color accent;
  final Color secondary;
  final Color forest;
  final Color folioCorner;
  final Color seal;
  final Color celestial;
  final Color birds;
  final Color ridgeFar;
  final Color ridgeNear;

  // Domain semantics: Five Elements, auspiciousness, yin/yang.
  final Color metal;
  final Color wood;
  final Color water;
  final Color fire;
  final Color earth;
  final Color favorable;
  final Color adverse;
  final Color neutral;
  final Color yin;
  final Color yinWash;
  final Color yang;
  final Color yangWash;

  // Traditional chart accents and subtle washes.
  final Color indigo;
  final Color plum;
  final Color violet;
  final Color jade;
  final Color jadeWash;
  final Color cinnabarWash;
  final Color skyWash;
  final Color ochre;
  final Color gold;
  final Color tan;
  final Color inkWater;

  /// Day palette: "山水书目" (warm xuan paper, cinnabar seal, pine ink, setting sun).
  static const light = SuiyiPalette(
    paper: Color(0xFFFAF6EA),
    panel: Color(0xFFFFFDF6),
    wash: SuiyiInk.wash,
    ink: Color(0xFF302B24),
    mutedInk: Color(0xFF655F52),
    quiet: SuiyiInk.quiet,
    faded: SuiyiInk.faded,
    rule: Color(0xFFDCD1B9),
    accent: Color(0xFFA33522),
    secondary: Color(0xFF365F53),
    forest: Color(0xFF20483F),
    folioCorner: Color(0xFFB78A50),
    seal: Color(0xFFAD341F),
    celestial: Color(0xFFBD462C),
    birds: Color(0xFF46453D),
    ridgeFar: Color(0xFFB6BCB0),
    ridgeNear: Color(0xFF445F58),
    metal: SuiyiChart.metal,
    wood: SuiyiChart.wood,
    water: SuiyiChart.water,
    fire: SuiyiChart.fire,
    earth: SuiyiChart.earth,
    favorable: SuiyiChart.favorable,
    adverse: SuiyiChart.adverse,
    neutral: SuiyiChart.neutral,
    yin: SuiyiChart.yin,
    yinWash: SuiyiChart.yinWash,
    yang: SuiyiChart.yang,
    yangWash: SuiyiChart.yangWash,
    indigo: SuiyiInk.indigo,
    plum: SuiyiInk.plum,
    violet: SuiyiInk.violet,
    jade: SuiyiInk.jade,
    jadeWash: SuiyiInk.jadeWash,
    cinnabarWash: SuiyiInk.cinnabarWash,
    skyWash: SuiyiInk.skyWash,
    ochre: SuiyiInk.ochre,
    gold: SuiyiInk.gold,
    tan: SuiyiInk.tan,
    inkWater: SuiyiInk.water,
  );

  /// Night palette: "月夜" (deep slate-pine ink, ivory script, warm moon, luminous seals).
  static const night = SuiyiPalette(
    paper: Color(0xFF121A21),
    panel: Color(0xFF1A242E),
    wash: Color(0xFF222F3B),
    ink: Color(0xFFEDE6D6),
    mutedInk: Color(0xFFB8B0A0),
    quiet: Color(0xFFA69E8E),
    faded: Color(0xFF979081),
    rule: Color(0xFF334352),
    accent: Color(0xFFE9856F),
    secondary: Color(0xFF7AC5B1),
    forest: Color(0xFF244940),
    folioCorner: Color(0xFFC59B5F),
    seal: Color(0xFFE9856F),
    celestial: Color(0xFFEAD7A7),
    birds: Color(0xFF9AA9B4),
    ridgeFar: Color(0xFF2C3E4D),
    ridgeNear: Color(0xFF567977),
    metal: Color(0xFFE9BC70),
    wood: Color(0xFF7AD29D),
    water: Color(0xFF82BFF8),
    fire: Color(0xFFF7968B),
    earth: Color(0xFFE2AE81),
    favorable: Color(0xFF7AD29D),
    adverse: Color(0xFFF7968B),
    neutral: Color(0xFFE9BC70),
    yin: Color(0xFF8CC7E0),
    yinWash: Color(0xFF1B2E3A),
    yang: Color(0xFFF7968B),
    yangWash: Color(0xFF38211F),
    indigo: Color(0xFFA8BAE6),
    plum: Color(0xFFE2A6C5),
    violet: Color(0xFFCEB0DE),
    jade: Color(0xFF76D0BE),
    jadeWash: Color(0xFF1B312C),
    cinnabarWash: Color(0xFF38211F),
    skyWash: Color(0xFF1B2E3A),
    ochre: Color(0xFFE9B872),
    gold: Color(0xFFECC980),
    tan: Color(0xFFD8AF8D),
    inkWater: Color(0xFF8AC3DD),
  );

  static SuiyiPalette from(ThemeData theme) =>
      theme.extension<SuiyiPalette>() ??
      (theme.brightness == Brightness.dark ? night : light);

  static SuiyiPalette of(BuildContext context) => from(Theme.of(context));

  @override
  SuiyiPalette copyWith({
    Color? paper,
    Color? panel,
    Color? wash,
    Color? ink,
    Color? mutedInk,
    Color? quiet,
    Color? faded,
    Color? rule,
    Color? accent,
    Color? secondary,
    Color? forest,
    Color? folioCorner,
    Color? seal,
    Color? celestial,
    Color? birds,
    Color? ridgeFar,
    Color? ridgeNear,
    Color? metal,
    Color? wood,
    Color? water,
    Color? fire,
    Color? earth,
    Color? favorable,
    Color? adverse,
    Color? neutral,
    Color? yin,
    Color? yinWash,
    Color? yang,
    Color? yangWash,
    Color? indigo,
    Color? plum,
    Color? violet,
    Color? jade,
    Color? jadeWash,
    Color? cinnabarWash,
    Color? skyWash,
    Color? ochre,
    Color? gold,
    Color? tan,
    Color? inkWater,
  }) => SuiyiPalette(
    paper: paper ?? this.paper,
    panel: panel ?? this.panel,
    wash: wash ?? this.wash,
    ink: ink ?? this.ink,
    mutedInk: mutedInk ?? this.mutedInk,
    quiet: quiet ?? this.quiet,
    faded: faded ?? this.faded,
    rule: rule ?? this.rule,
    accent: accent ?? this.accent,
    secondary: secondary ?? this.secondary,
    forest: forest ?? this.forest,
    folioCorner: folioCorner ?? this.folioCorner,
    seal: seal ?? this.seal,
    celestial: celestial ?? this.celestial,
    birds: birds ?? this.birds,
    ridgeFar: ridgeFar ?? this.ridgeFar,
    ridgeNear: ridgeNear ?? this.ridgeNear,
    metal: metal ?? this.metal,
    wood: wood ?? this.wood,
    water: water ?? this.water,
    fire: fire ?? this.fire,
    earth: earth ?? this.earth,
    favorable: favorable ?? this.favorable,
    adverse: adverse ?? this.adverse,
    neutral: neutral ?? this.neutral,
    yin: yin ?? this.yin,
    yinWash: yinWash ?? this.yinWash,
    yang: yang ?? this.yang,
    yangWash: yangWash ?? this.yangWash,
    indigo: indigo ?? this.indigo,
    plum: plum ?? this.plum,
    violet: violet ?? this.violet,
    jade: jade ?? this.jade,
    jadeWash: jadeWash ?? this.jadeWash,
    cinnabarWash: cinnabarWash ?? this.cinnabarWash,
    skyWash: skyWash ?? this.skyWash,
    ochre: ochre ?? this.ochre,
    gold: gold ?? this.gold,
    tan: tan ?? this.tan,
    inkWater: inkWater ?? this.inkWater,
  );

  @override
  SuiyiPalette lerp(covariant ThemeExtension<SuiyiPalette>? other, double t) {
    if (other is! SuiyiPalette) return this;
    return SuiyiPalette(
      paper: Color.lerp(paper, other.paper, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      wash: Color.lerp(wash, other.wash, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      quiet: Color.lerp(quiet, other.quiet, t)!,
      faded: Color.lerp(faded, other.faded, t)!,
      rule: Color.lerp(rule, other.rule, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      forest: Color.lerp(forest, other.forest, t)!,
      folioCorner: Color.lerp(folioCorner, other.folioCorner, t)!,
      seal: Color.lerp(seal, other.seal, t)!,
      celestial: Color.lerp(celestial, other.celestial, t)!,
      birds: Color.lerp(birds, other.birds, t)!,
      ridgeFar: Color.lerp(ridgeFar, other.ridgeFar, t)!,
      ridgeNear: Color.lerp(ridgeNear, other.ridgeNear, t)!,
      metal: Color.lerp(metal, other.metal, t)!,
      wood: Color.lerp(wood, other.wood, t)!,
      water: Color.lerp(water, other.water, t)!,
      fire: Color.lerp(fire, other.fire, t)!,
      earth: Color.lerp(earth, other.earth, t)!,
      favorable: Color.lerp(favorable, other.favorable, t)!,
      adverse: Color.lerp(adverse, other.adverse, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      yin: Color.lerp(yin, other.yin, t)!,
      yinWash: Color.lerp(yinWash, other.yinWash, t)!,
      yang: Color.lerp(yang, other.yang, t)!,
      yangWash: Color.lerp(yangWash, other.yangWash, t)!,
      indigo: Color.lerp(indigo, other.indigo, t)!,
      plum: Color.lerp(plum, other.plum, t)!,
      violet: Color.lerp(violet, other.violet, t)!,
      jade: Color.lerp(jade, other.jade, t)!,
      jadeWash: Color.lerp(jadeWash, other.jadeWash, t)!,
      cinnabarWash: Color.lerp(cinnabarWash, other.cinnabarWash, t)!,
      skyWash: Color.lerp(skyWash, other.skyWash, t)!,
      ochre: Color.lerp(ochre, other.ochre, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      tan: Color.lerp(tan, other.tan, t)!,
      inkWater: Color.lerp(inkWater, other.inkWater, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SuiyiPalette &&
          paper == other.paper &&
          panel == other.panel &&
          wash == other.wash &&
          ink == other.ink &&
          mutedInk == other.mutedInk &&
          quiet == other.quiet &&
          faded == other.faded &&
          rule == other.rule &&
          accent == other.accent &&
          secondary == other.secondary &&
          forest == other.forest &&
          folioCorner == other.folioCorner &&
          seal == other.seal &&
          celestial == other.celestial &&
          birds == other.birds &&
          ridgeFar == other.ridgeFar &&
          ridgeNear == other.ridgeNear &&
          metal == other.metal &&
          wood == other.wood &&
          water == other.water &&
          fire == other.fire &&
          earth == other.earth &&
          favorable == other.favorable &&
          adverse == other.adverse &&
          neutral == other.neutral &&
          yin == other.yin &&
          yinWash == other.yinWash &&
          yang == other.yang &&
          yangWash == other.yangWash &&
          indigo == other.indigo &&
          plum == other.plum &&
          violet == other.violet &&
          jade == other.jade &&
          jadeWash == other.jadeWash &&
          cinnabarWash == other.cinnabarWash &&
          skyWash == other.skyWash &&
          ochre == other.ochre &&
          gold == other.gold &&
          tan == other.tan &&
          inkWater == other.inkWater;

  @override
  int get hashCode => Object.hashAll([
    paper,
    panel,
    wash,
    ink,
    mutedInk,
    quiet,
    faded,
    rule,
    accent,
    secondary,
    forest,
    folioCorner,
    seal,
    celestial,
    birds,
    ridgeFar,
    ridgeNear,
    metal,
    wood,
    water,
    fire,
    earth,
    favorable,
    adverse,
    neutral,
    yin,
    yinWash,
    yang,
    yangWash,
    indigo,
    plum,
    violet,
    jade,
    jadeWash,
    cinnabarWash,
    skyWash,
    ochre,
    gold,
    tan,
    inkWater,
  ]);
}

/// Chart colours express domain meaning, independently of control states.
/// Prefer [SuiyiPalette.of] in widget trees so dark themes adapt automatically.
abstract final class SuiyiChart {
  static const metal = Color(0xff865b14);
  static const wood = Color(0xff2c7048);
  static const water = Color(0xff255d95);
  static const fire = Color(0xffab352d);
  static const earth = Color(0xff8a572e);
  static const favorable = Color(0xff286047);
  static const adverse = Color(0xffa33522);
  static const neutral = Color(0xff916220);
  static const yin = Color(0xff2f586c);
  static const yinWash = Color(0xffe6efef);
  static const yang = Color(0xffa33522);
  static const yangWash = Color(0xfff9e5d9);
}

/// Accents for annotations, legends and selection in traditional charts.
/// Prefer [SuiyiPalette.of] in widget trees so dark themes adapt automatically.
abstract final class SuiyiInk {
  static const indigo = Color(0xff465375);
  static const plum = Color(0xff75485e);
  static const violet = Color(0xff62496c);
  static const jade = Color(0xff21675c);
  static const jadeWash = Color(0xffe0ebe1);
  static const cinnabarWash = Color(0xfff9e5d9);
  static const skyWash = Color(0xffe6efef);
  static const ochre = Color(0xff926020);
  static const gold = Color(0xffab8336);
  static const tan = Color(0xff795337);
  static const water = Color(0xff355e76);
  static const quiet = Color(0xff776c5c);
  static const faded = Color(0xff928874);
  static const wash = Color(0xfff5f0e3);
}
