import 'package:flutter/material.dart';
import 'package:suiyi_ui/suiyi_ui.dart';

import '../../utils/twentyfour_mountains.dart';
import '../../utils/zeji_calculator.dart';

class ZejiBadgeSpec {
  final String text;
  final Color color;

  const ZejiBadgeSpec({required this.text, required this.color});
}

String _detailSourceText(String text) => text.replaceAll('吊替', '吊');

List<ZejiBadgeSpec> buildResultBadgeSpecs(
  ZejiResult result, [
  SuiyiPalette palette = SuiyiPalette.light,
]) {
  final specs = <ZejiBadgeSpec>[];
  if (result.hasTianYueDe) {
    specs.add(ZejiBadgeSpec(text: '天月德', color: palette.adverse));
  }
  if (result.hasZhengMa) {
    specs.add(ZejiBadgeSpec(text: '马', color: palette.jade));
  }
  if (result.hasTianLu) {
    specs.add(ZejiBadgeSpec(text: '禄', color: palette.favorable));
  }
  if (result.hasPeachBlossom) {
    specs.add(ZejiBadgeSpec(text: '桃花', color: palette.plum));
  }
  if (result.hasHongLuan) {
    specs.add(ZejiBadgeSpec(text: '红鸾', color: palette.fire));
  }
  if (result.hasTianXi) {
    specs.add(ZejiBadgeSpec(text: '天喜', color: palette.plum));
  }
  if (result.hasRenDao) {
    specs.add(ZejiBadgeSpec(text: '人道', color: palette.tan));
  }
  if (result.hasShengQi) {
    specs.add(ZejiBadgeSpec(text: '生气', color: palette.wood));
  }
  if (result.hasTianYi) {
    specs.add(ZejiBadgeSpec(text: '天医', color: palette.inkWater));
  }
  if (result.hasYinGui) {
    specs.add(ZejiBadgeSpec(text: '阴贵', color: palette.violet));
  }
  if (result.hasYangGui) {
    specs.add(ZejiBadgeSpec(text: '阳贵', color: palette.ochre));
  }
  if (result.hasSanHeJu) {
    specs.add(
      ZejiBadgeSpec(text: '三合·${result.sanHeJu}', color: palette.jade),
    );
  }
  if (result.hasDiXing) {
    specs.add(ZejiBadgeSpec(text: '帝星', color: palette.indigo));
  }
  if (result.hasZunXing) {
    specs.add(ZejiBadgeSpec(text: '尊星', color: palette.violet));
  }
  if (result.hasSuiDe) {
    specs.add(ZejiBadgeSpec(text: '岁德', color: palette.favorable));
  }
  if (result.baZhaiGuiCangStar.isNotEmpty) {
    specs.add(
      ZejiBadgeSpec(
        text:
            '八宅·${result.baZhaiGuiCangStar}${result.baZhaiGuiCangGrade.isEmpty ? '' : '·${result.baZhaiGuiCangGrade}'}',
        color: result.hasBaZhaiGuiCang ? palette.water : palette.adverse,
      ),
    );
  }
  if (result.nianShenShaSources.any((source) => source.startsWith('太阳·'))) {
    specs.add(ZejiBadgeSpec(text: '太阳', color: palette.gold));
  }
  if (result.nianShenShaSources.any((source) => source.startsWith('太阴·'))) {
    specs.add(ZejiBadgeSpec(text: '太阴', color: palette.yin));
  }
  return specs;
}

List<ZejiBadgeSpec> buildDetailBadgeSpecs(
  ZejiResult result, [
  SuiyiPalette palette = SuiyiPalette.light,
]) {
  final palace = mountainToPalace(result.mountain);
  if (palace < 1 || palace > 9 || palace == 5) return const [];

  final specs = <ZejiBadgeSpec>[];
  if (result.tianYueDeSources.isNotEmpty) {
    specs.add(
      ZejiBadgeSpec(
        text: _detailSourceText(result.tianYueDeSources.join('、')),
        color: palette.adverse,
      ),
    );
  }

  if (result.hasZhengMa) {
    specs.add(
      ZejiBadgeSpec(
        text:
            '${result.usesTrueLuMa ? '真马' : '正马'}·${_detailSourceText(result.zhengMaSources.join('、'))}',
        color: palette.jade,
      ),
    );
  }
  if (result.hasTianLu) {
    specs.add(
      ZejiBadgeSpec(
        text:
            '${result.usesTrueLuMa ? '真禄' : '天禄'}·${_detailSourceText(result.tianLuSources.join('、'))}',
        color: palette.favorable,
      ),
    );
  }
  if (result.hasPeachBlossom) {
    specs.add(
      ZejiBadgeSpec(
        text: '桃花·${_detailSourceText(result.peachBlossomSources.join('、'))}',
        color: palette.plum,
      ),
    );
  }
  if (result.hasHongLuan) {
    specs.add(
      ZejiBadgeSpec(
        text: '红鸾·${_detailSourceText(result.hongLuanSources.join('、'))}',
        color: palette.fire,
      ),
    );
  }
  if (result.hasTianXi) {
    specs.add(
      ZejiBadgeSpec(
        text: '天喜·${_detailSourceText(result.tianXiSources.join('、'))}',
        color: palette.plum,
      ),
    );
  }
  if (result.hasRenDao) {
    specs.add(
      ZejiBadgeSpec(text: '人道·${result.renDaoSource}', color: palette.tan),
    );
  }
  if (result.hasShengQi) {
    specs.add(
      ZejiBadgeSpec(
        text: '生气·${_detailSourceText(result.shengQiSources.join('、'))}',
        color: palette.wood,
      ),
    );
  }
  if (result.hasTianYi) {
    specs.add(
      ZejiBadgeSpec(
        text: '天医·${_detailSourceText(result.tianYiSources.join('、'))}',
        color: palette.inkWater,
      ),
    );
  }
  if (result.hasYinGui) {
    specs.add(
      ZejiBadgeSpec(
        text: '阴贵·${_detailSourceText(result.yinGuiSources.join('、'))}',
        color: palette.violet,
      ),
    );
  }
  if (result.hasYangGui) {
    specs.add(
      ZejiBadgeSpec(
        text: '阳贵·${_detailSourceText(result.yangGuiSources.join('、'))}',
        color: palette.ochre,
      ),
    );
  }
  if (result.hasSanHeJu) {
    specs.add(
      ZejiBadgeSpec(text: '三合·${result.sanHeJu}', color: palette.jade),
    );
  }
  if (result.diMountain.isNotEmpty && result.zunMountain.isNotEmpty) {
    specs.add(
      ZejiBadgeSpec(
        text: '帝星·${result.zunDiSource}·${result.diMountain}山',
        color: palette.indigo,
      ),
    );
    specs.add(
      ZejiBadgeSpec(
        text: '尊星·${result.zunDiSource}·${result.zunMountain}山',
        color: palette.violet,
      ),
    );
  }
  if (result.nianShenShaSources.isNotEmpty) {
    specs.add(
      ZejiBadgeSpec(
        text: '年神煞·${result.nianShenShaSources.join('、')}',
        color: palette.tan,
      ),
    );
  }
  if (result.suiDeSources.isNotEmpty) {
    specs.add(
      ZejiBadgeSpec(
        text: _detailSourceText(result.suiDeSources.join('、')),
        color: palette.favorable,
      ),
    );
  }
  if (result.baZhaiGuiCangDetail.isNotEmpty) {
    specs.add(
      ZejiBadgeSpec(
        text: '八宅归藏·${result.baZhaiGuiCangDetail}',
        color: result.hasBaZhaiGuiCang ? palette.water : palette.tan,
      ),
    );
  }

  return specs;
}
