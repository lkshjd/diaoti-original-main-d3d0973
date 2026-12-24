import 'package:diaoti_flutter/features/zeji/zeji_badges.dart';
import 'package:diaoti_flutter/features/zeji/ba_zhai_gui_cang.dart';
import 'package:diaoti_flutter/features/zeji/zeji_filter.dart';
import 'package:diaoti_flutter/features/zeji/zeji_target_logic.dart';
import 'package:diaoti_flutter/models/shen_json_model.dart';
import 'package:diaoti_flutter/utils/diaoti_utils.dart';
import 'package:diaoti_flutter/utils/zeji_calculator.dart';
import 'package:diaoti_flutter/utils/twentyfour_mountains.dart';
import 'package:diaoti_flutter/utils/xiong_fang_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final model = ShenJsonModel(
    yongShenMap: {
      '甲子用神': YongShen(
        ganZhiCollections: {
          '辛未': GanZhiCollection(xingShen: ['阴贵']),
          '丁丑': GanZhiCollection(xingShen: ['阳贵']),
        },
      ),
      '乙丑用神': YongShen(
        ganZhiCollections: {
          '甲申': GanZhiCollection(xingShen: ['阴贵']),
          '戊子': GanZhiCollection(xingShen: ['阳贵']),
        },
      ),
      '丙寅用神': YongShen(
        ganZhiCollections: {
          '丁酉': GanZhiCollection(xingShen: ['阴贵']),
          '己亥': GanZhiCollection(xingShen: ['阳贵']),
        },
      ),
      '丁卯用神': YongShen(
        ganZhiCollections: {
          '己酉': GanZhiCollection(xingShen: ['阴贵']),
          '辛亥': GanZhiCollection(xingShen: ['阳贵']),
        },
      ),
      '甲寅用神': YongShen(
        ganZhiCollections: {
          '庚申': GanZhiCollection(xingShen: ['阴贵']),
        },
      ),
    },
  );

  final nianMings = [
    {'gan': '甲', 'zhi': '子', 'source': '年柱'},
    {'gan': '乙', 'zhi': '丑', 'source': '日柱'},
    {'gan': '丙', 'zhi': '寅', 'source': '命宫'},
  ];

  ZejiResult buildResult(
    String targetGanzhi, {
    String mountain = '子',
    List<List<double>> xiongRanges = const [],
    String yearGanzhi = '丁卯',
    String monthGanzhi = '甲寅',
    String dayGanzhi = '丙午',
    String hourGanzhi = '戊戌',
    List<String>? monthDiaotiGanzhi,
    List<String>? dayDiaotiGanzhi,
    List<String>? hourDiaotiGanzhi,
    List<String>? yearTiGanzhi,
    List<String>? monthTiGanzhi,
    List<String>? dayTiGanzhi,
    List<String>? hourTiGanzhi,
  }) {
    final yearGrid = List<String>.filled(9, '');
    const palaceToIndex = {4: 0, 9: 1, 2: 2, 3: 3, 7: 5, 8: 6, 1: 7, 6: 8};
    final palace = mountainToPalace(mountain);
    yearGrid[palaceToIndex[palace]!] = targetGanzhi;
    return ZejiResult(
      time: DateTime(2026, 9, 7, 12),
      degree: 0,
      mountain: mountain,
      matchedStars: const ['日'],
      direction: '黄道静盘',
      xiongRanges: xiongRanges,
      yearDiaotiGanzhi: yearGrid,
      monthDiaotiGanzhi: monthDiaotiGanzhi ?? List<String>.filled(9, ''),
      dayDiaotiGanzhi: dayDiaotiGanzhi ?? List<String>.filled(9, ''),
      hourDiaotiGanzhi: hourDiaotiGanzhi ?? List<String>.filled(9, ''),
      yearTiGanzhi: yearTiGanzhi ?? List<String>.filled(9, ''),
      monthTiGanzhi: monthTiGanzhi ?? List<String>.filled(9, ''),
      dayTiGanzhi: dayTiGanzhi ?? List<String>.filled(9, ''),
      hourTiGanzhi: hourTiGanzhi ?? List<String>.filled(9, ''),
      yearGanzhi: yearGanzhi,
      monthGanzhi: monthGanzhi,
      dayGanzhi: dayGanzhi,
      hourGanzhi: hourGanzhi,
    );
  }

  test('uses three nianming pillars and the zeji year as four yongshen', () {
    final result = buildResult('辛未、丁丑、甲申、戊子、丁酉、己亥、己酉、辛亥');
    final matches = collectGuiRenSources(
      result,
      nianMings,
      enableYinGui: true,
      enableYangGui: true,
      compareFullGanzhi: true,
    );

    expect(matches['阴贵'], hasLength(4));
    expect(matches['阳贵'], hasLength(4));
    expect(matches['阴贵'], contains(contains('择吉年柱丁卯')));
  });

  test('all yongshen-based auspicious stars use only the four yongshen', () {
    final result = buildResult('', yearGanzhi: '戊辰', monthGanzhi: '己巳');
    final fourYongShen = buildExtendedNianMing([
      ...nianMings,
      {'gan': '丁', 'zhi': '卯', 'source': '额外年命'},
    ], result);

    expect(fourYongShen.map((item) => '${item['gan']}${item['zhi']}'), [
      '甲子',
      '乙丑',
      '丙寅',
      '戊辰',
    ]);
    expect(
      fourYongShen.map((item) => '${item['gan']}${item['zhi']}'),
      isNot(contains('己巳')),
    );
  });

  test(
    'can switch from full ganzhi comparison to earthly-branch comparison',
    () {
      final result = buildResult('癸未');

      expect(
        collectGuiRenSources(
          result,
          nianMings,
          enableYinGui: true,
          compareFullGanzhi: true,
        )['阴贵'],
        isEmpty,
      );
      expect(
        collectGuiRenSources(
          result,
          nianMings,
          enableYinGui: true,
          compareFullGanzhi: false,
        )['阴贵'],
        isNotEmpty,
      );
    },
  );

  test('hides noble people whose branch is in enabled inauspicious ranges', () {
    final result = buildResult('辛未', xiongRanges: [mountainToDegreeRange('未')]);
    final matches = collectGuiRenSources(result, nianMings, enableYinGui: true);

    expect(matches['阴贵'], isEmpty);
  });

  test('hides noble people when target palace is qian or xun', () {
    for (final mountain in ['乾', '巽']) {
      final result = buildResult('辛未', mountain: mountain);
      final matches = collectGuiRenSources(
        result,
        nianMings,
        enableYinGui: true,
      );
      expect(matches['阴贵'], isEmpty);
    }
  });

  test('qian and xun noble exclusion can be disabled', () {
    for (final mountain in ['乾', '巽']) {
      final result = buildResult('辛未', mountain: mountain);
      final matches = collectGuiRenSources(
        result,
        nianMings,
        enableYinGui: true,
        excludeQianXunPalaces: false,
      );
      expect(matches['阴贵'], isNotEmpty, reason: mountain);
    }
  });

  test('matches the four earthly-branch trines from result pillars', () {
    expect(matchSanHeJu(buildResult('', yearGanzhi: '甲寅')), '寅午戌');
    expect(
      matchSanHeJu(
        buildResult('', yearGanzhi: '甲亥', monthGanzhi: '乙卯', dayGanzhi: '丙未'),
      ),
      '亥卯未',
    );
    expect(
      matchSanHeJu(
        buildResult('', yearGanzhi: '甲巳', monthGanzhi: '乙酉', dayGanzhi: '丙丑'),
      ),
      '巳酉丑',
    );
    expect(
      matchSanHeJu(
        buildResult('', yearGanzhi: '甲申', monthGanzhi: '乙子', dayGanzhi: '丙辰'),
      ),
      '申子辰',
    );
  });

  test('resolves emperor and honor stars by current solar term', () {
    final afterLiChun = resolveZunDiStars(DateTime(2026, 2, 5, 12));
    expect(afterLiChun.term, '立春');
    expect(afterLiChun.diMountain, '艮');
    expect(afterLiChun.zunMountain, '坤');

    final afterYuShui = resolveZunDiStars(DateTime(2026, 2, 19, 12));
    expect(afterYuShui.term, '雨水');
    expect(afterYuShui.diMountain, '寅');
    expect(afterYuShui.zunMountain, '申');
  });

  test('luo ji and sun must share the same horizon mountain', () {
    final sameMountain = List<double>.filled(11, 0);
    sameMountain[0] = 1;
    sameMountain[7] = 5;
    sameMountain[8] = 355;
    expect(luoJiSunSameHorizonMountain(sameMountain), '子');

    final samePalaceDifferentMountains = List<double>.filled(11, 0);
    samePalaceDifferentMountains[0] = 345;
    samePalaceDifferentMountains[7] = 0;
    samePalaceDifferentMountains[8] = 15;
    expect(luoJiSunSameHorizonMountain(samePalaceDifferentMountains), isNull);
  });

  test('tianxing sun trine and opposite restriction can be disabled', () {
    expect(
      buildTianXingCandidateDegrees(
        sunChartDegree: 0,
        jiMountains: const {'子', '卯', '午', '酉', '乾'},
      ),
      [0, 180, 120, 240],
    );
    expect(
      buildTianXingCandidateDegrees(
        sunChartDegree: 0,
        jiMountains: const {'子', '卯', '午', '酉', '乾'},
        enableSunSanHeOpposite: false,
      ),
      [0, 90, 180, 270, 315],
    );
  });

  test('splits diaoti tai sui nian po and diaoti guan fu switches', () {
    final yearGrid = List<String>.filled(9, '');
    yearGrid[0] = '甲子';
    yearGrid[1] = '乙亥';

    List<String> summaries({
      required bool enableDiaotiTaiSuiNianPo,
      required bool enableDiaotiGuanFu,
    }) {
      return XiongFangCalculator.buildEnabledRuleSummaries(
        yearZhi: '子',
        yearGanzhi: '甲子',
        yearDiaotiGanzhi: yearGrid,
        monthDiaotiGanzhi: List<String>.filled(9, ''),
        yearZiBai: const [],
        monthZiBai: const [],
        dayZiBai: const [],
        nianMingList: const [],
        enableTaiSui: true,
        enableNianPo: false,
        enableTianGuanFu: true,
        enableDiGuanFu: false,
        enableWuJiDuTian: false,
        enableDiaotiTaiSuiNianPo: enableDiaotiTaiSuiNianPo,
        enableDiaotiGuanFu: enableDiaotiGuanFu,
        enableZiBaiWuHuang: false,
        enableMonthBingDing: false,
        enableYearBingDing: false,
        enableMonthWuJiDuTian: false,
        enableWuZiSha: false,
        enableChongYouSha: false,
        enableDiaotiChongNianMing: false,
        enableYinFu: false,
      );
    }

    final taiSuiOnly = summaries(
      enableDiaotiTaiSuiNianPo: true,
      enableDiaotiGuanFu: false,
    );
    expect(taiSuiOnly, contains(startsWith('吊替太岁/年破：')));
    expect(taiSuiOnly, isNot(contains(startsWith('吊替官符：'))));

    final guanFuOnly = summaries(
      enableDiaotiTaiSuiNianPo: false,
      enableDiaotiGuanFu: true,
    );
    expect(guanFuOnly, contains(startsWith('吊替官符：')));
    expect(guanFuOnly, isNot(contains(startsWith('吊替太岁/年破：'))));
  });

  test('four-pillar inauspicious rules can be switched independently', () {
    expect(
      shouldRejectBySiZhuConflicts(
        yearGz: '甲子',
        monthGz: '乙丑',
        dayGz: '丙午',
        hourGz: '丁卯',
        enableTianGanChongDay: false,
        enableDiZhiXingDay: false,
      ),
      isTrue,
    );
    expect(
      shouldRejectBySiZhuConflicts(
        yearGz: '壬寅',
        monthGz: '乙丑',
        dayGz: '丙辰',
        hourGz: '丁卯',
        enableDiZhiChong: false,
        enableDiZhiXingDay: false,
      ),
      isTrue,
    );
    expect(
      shouldRejectBySiZhuConflicts(
        yearGz: '甲子',
        monthGz: '乙丑',
        dayGz: '丙卯',
        hourGz: '丁未',
        enableDiZhiChong: false,
        enableTianGanChongDay: false,
      ),
      isTrue,
    );
    expect(
      shouldRejectBySiZhuConflicts(
        yearGz: '甲子',
        monthGz: '乙丑',
        dayGz: '丙午',
        hourGz: '丁卯',
        enableDiZhiChong: false,
        enableTianGanChongDay: false,
        enableDiZhiXingDay: false,
      ),
      isFalse,
    );
  });

  test('day-pillar conflict with nianming can be checked separately', () {
    expect(hasDayPillarNianMingConflict('庚午', nianMings), isTrue);
    expect(hasDayPillarNianMingConflict('庚辰', nianMings), isFalse);
  });

  test('noble people use only the four yongshen and exclude month pillar', () {
    final result = buildResult('乙巳', monthGanzhi: '壬午');
    final matches = collectGuiRenSources(
      result,
      nianMings,
      enableYinGui: true,
      compareFullGanzhi: true,
    );
    expect(matches['阴贵'], isEmpty);
  });

  test('noble branches receive stems through five-tiger progression', () {
    expect(fiveTigerGanzhi('壬午', '卯'), '癸卯');
    expect(fiveTigerGanzhi('壬午', '巳'), '乙巳');
    expect(
      {
        for (final stem in '甲乙丙丁戊己庚辛壬癸'.split(''))
          stem: guiRenGanzhiForYongShen('${stem}子'),
      },
      {
        '甲': (yangGui: '丁丑', yinGui: '辛未'),
        '乙': (yangGui: '戊子', yinGui: '甲申'),
        '丙': (yangGui: '己亥', yinGui: '丁酉'),
        '丁': (yangGui: '辛亥', yinGui: '己酉'),
        '戊': (yangGui: '乙丑', yinGui: '己未'),
        '己': (yangGui: '丙子', yinGui: '壬申'),
        '庚': (yangGui: '戊寅', yinGui: '壬午'),
        '辛': (yangGui: '庚寅', yinGui: '甲午'),
        '壬': (yangGui: '癸卯', yinGui: '乙巳'),
        '癸': (yangGui: '乙卯', yinGui: '丁巳'),
      },
    );
  });

  test('noble source switches include both diaoti and replacement layers', () {
    final hourTi = List<String>.filled(9, '');
    hourTi[7] = '乙巳';
    final result = buildResult('癸卯', yearGanzhi: '庚辰', hourTiGanzhi: hourTi);
    final nianMing = [
      {'gan': '壬', 'zhi': '午', 'source': '年柱'},
    ];

    final hourOnly = collectGuiRenSources(
      result,
      nianMing,
      enableYinGui: true,
      enableYangGui: true,
      enabledSources: const {'时吊替'},
    );
    expect(hourOnly['阴贵'], contains(contains('乙巳（时替）')));
    expect(hourOnly['阳贵'], isEmpty);

    final yearOnly = collectGuiRenSources(
      result,
      nianMing,
      enableYinGui: true,
      enableYangGui: true,
      enabledSources: const {'年吊替'},
    );
    expect(yearOnly['阳贵'], contains(contains('癸卯（年吊）')));
    expect(yearOnly['阴贵'], isEmpty);
  });

  test('shows emperor and honor positions in details without a target hit', () {
    final result = buildResult('', mountain: '子');
    result.zunDiSource = '立春';
    result.diMountain = '艮';
    result.zunMountain = '坤';
    final badges = buildDetailBadgeSpecs(result).map((item) => item.text);
    expect(badges, contains('帝星·立春·艮山'));
    expect(badges, contains('尊星·立春·坤山'));
  });

  test('derives true lu and true ma ganzhi by five-tiger progression', () {
    expect(trueLuMaGanzhi('丙午', '巳'), '癸巳');
    expect(trueLuMaGanzhi('丙午', '申'), '丙申');
  });

  test('matches true lu and true ma at the target palace', () {
    final result = buildResult('癸巳、丙申', yearGanzhi: '丙午');
    final matches = collectTrueLuMaSources(
      result,
      const [],
      enabledSources: const {'年吊替'},
    );
    expect(matches['真禄'], contains(contains('择吉年柱丙午→癸巳')));
    expect(matches['真马'], contains(contains('择吉年柱丙午→丙申')));
  });

  test('removes a true horse that conflicts with the selected year branch', () {
    final result = buildResult('丙寅', yearGanzhi: '庚申');
    final matches = collectTrueLuMaSources(
      result,
      const [
        {'gan': '甲', 'zhi': '子', 'source': '年柱'},
      ],
      enabledSources: const {'年吊替'},
    );
    expect(matches['真马'], isEmpty);
  });

  test('listed years do not have wu ji du tian', () {
    for (final year in const [
      '甲子',
      '辛巳',
      '壬午',
      '庚寅',
      '癸巳',
      '甲午',
      '辛亥',
      '壬子',
      '庚申',
      '癸亥',
    ]) {
      expect(hasWuJiDuTianForYear(year), isFalse, reason: year);
    }
    expect(hasWuJiDuTianForYear('丙午'), isTrue);
  });

  test('annual shensha rotate from year branch and use five-tiger stems', () {
    final shensha = buildNianShenShaGanzhi('丙午');
    expect(shensha['太岁'], '甲午');
    expect(shensha['太阳'], '乙未');
    expect(shensha['丧门'], '丙申');
    expect(shensha['岁破'], '庚子');
    expect(shensha['病符'], '癸巳');
  });

  test('annual shensha can compare branch only or full ganzhi', () {
    final yearGrid = List<String>.filled(9, '');
    yearGrid[7] = '戊申';
    final result = buildResult('', yearGanzhi: '丙午', yearTiGanzhi: yearGrid);
    expect(
      collectNianShenShaSources(result, enabledNames: const {'丧门'}),
      contains('丧门·丙申（年替戊申）'),
    );
    expect(
      collectNianShenShaSources(
        result,
        enabledNames: const {'丧门'},
        compareFullGanzhi: true,
      ),
      isEmpty,
    );
    expect(
      collectNianShenShaSources(
        result,
        enabledNames: const {'丧门'},
        enabledSources: const {'月吊替'},
      ),
      isEmpty,
    );
  });

  test('sui de follows the ten year-stem correspondences', () {
    expect(suiDeStemByYearStem, {
      '甲': '甲',
      '乙': '庚',
      '丙': '丙',
      '丁': '壬',
      '戊': '戊',
      '己': '甲',
      '庚': '庚',
      '辛': '丙',
      '壬': '壬',
      '癸': '戊',
    });
  });

  test('sui de matches selected diaoti, replacement, day and hour sources', () {
    final monthDiaoti = List<String>.filled(9, '');
    final dayTi = List<String>.filled(9, '');
    monthDiaoti[7] = '庚申';
    dayTi[7] = '庚子';
    final result = buildResult(
      '',
      yearGanzhi: '乙巳',
      dayGanzhi: '庚午',
      hourGanzhi: '庚戌',
      monthDiaotiGanzhi: monthDiaoti,
      dayTiGanzhi: dayTi,
    );

    final hits = collectSuiDeSources(result);
    expect(hits, contains('岁德·庚（月吊庚申）'));
    expect(hits, contains('岁德·庚（日替庚子）'));
    expect(hits, contains('岁德·庚（日柱庚午）'));
    expect(hits, contains('岁德·庚（时柱庚戌）'));
    expect(collectSuiDeSources(result, enabledSources: const {'日柱'}), [
      '岁德·庚（日柱庚午）',
    ]);
  });

  test(
    'replacement uses the center branch palace ganzhi as its new center',
    () {
      final diaoti = DiaotiUtils.generateGrid('丙戌', true, 1)
          .map(
            (items) => items
                .map((item) => item.split(' ').first)
                .where((item) => item.isNotEmpty)
                .join('、'),
          )
          .toList();
      expect(diaoti[8], '丁亥');
      final replacement = buildTiGanzhiGrid(diaoti, '丙戌', true, 1);
      final expected = DiaotiUtils.generateGrid('丁亥', true, 1)
          .map(
            (items) => items
                .map((item) => item.split(' ').first)
                .where((item) => item.isNotEmpty)
                .join('、'),
          )
          .toList();
      expect(replacement, expected);
      expect(replacement.where((item) => item.isNotEmpty), hasLength(9));
    },
  );

  test('replacement ganzhi participates in ordinary star matching', () {
    final monthTi = List<String>.filled(9, '');
    monthTi[7] = '辛未';
    final result = buildResult('', monthTiGanzhi: monthTi);
    final matches = collectTargetPalaceStarSources(
      result,
      model,
      nianMings,
      const {'月吊替'},
    );
    expect(matches['阴贵'], contains('月替'));
  });

  test('replacement ganzhi participates in true lu and horse matching', () {
    final yearTi = List<String>.filled(9, '');
    yearTi[7] = '癸巳、丙申';
    final result = buildResult('', yearGanzhi: '丙午', yearTiGanzhi: yearTi);
    final matches = collectTrueLuMaSources(
      result,
      const [],
      enabledSources: const {'年吊替'},
    );
    expect(matches['真禄'], contains(contains('年替')));
    expect(matches['真马'], contains(contains('年替')));
  });

  test('hour diaoti and replacement can be selected as star sources', () {
    final hourDiaoti = List<String>.filled(9, '');
    final hourTi = List<String>.filled(9, '');
    hourDiaoti[7] = '辛未';
    hourTi[7] = '丁丑';
    final result = buildResult(
      '',
      hourDiaotiGanzhi: hourDiaoti,
      hourTiGanzhi: hourTi,
    );
    final matches = collectTargetPalaceStarSources(
      result,
      model,
      nianMings,
      const {'时吊替'},
    );
    expect(matches['阴贵'], contains('时吊替'));
    expect(matches['阳贵'], contains('时替'));
  });

  test('month and day diaoti use their own pillar branches for virtues', () {
    final monthDiaoti = List<String>.filled(9, '');
    final dayDiaoti = List<String>.filled(9, '');
    monthDiaoti[7] = '癸巳';
    dayDiaoti[7] = '乙申、甲午';
    final result = buildResult(
      '',
      mountain: '子',
      monthGanzhi: '丙申',
      dayGanzhi: '丁卯',
      monthDiaotiGanzhi: monthDiaoti,
      dayDiaotiGanzhi: dayDiaoti,
    );
    final hits = collectTianYueDeFromDiaoti(result);
    expect(hits, contains('天德·月吊癸巳'));
    expect(hits, contains('天德·日吊乙申'));
    expect(hits, contains('月德·日吊甲午'));
    expect(hits, isNot(contains('月德·日吊乙申')));
  });

  test('virtue table compares stems as stems and branches as branches', () {
    final monthDiaoti = List<String>.filled(9, '');
    monthDiaoti[7] = '甲申、丙午';
    final result = buildResult(
      '',
      mountain: '子',
      monthGanzhi: '丁卯',
      monthDiaotiGanzhi: monthDiaoti,
    );
    final hits = collectTianYueDeFromDiaoti(result);
    expect(hits, contains('天德·月吊甲申'));
    expect(hits, contains('月德·月吊甲申'));
    expect(hits, isNot(contains('天德·月吊丙午')));
  });

  test(
    'month and day virtues compare against selected day and hour pillars',
    () {
      final result = buildResult(
        '',
        mountain: '子',
        monthGanzhi: '丙申',
        dayGanzhi: '丁卯',
        hourGanzhi: '甲申',
      );

      final hits = collectTianYueDeFromDiaoti(result);
      expect(hits, contains('天德·日支→时柱甲申'));
      expect(hits, contains('月德·日支→时柱甲申'));
      expect(
        collectTianYueDeFromDiaoti(
          result,
          enabledSources: const {'月吊替', '日吊替'},
        ),
        isEmpty,
      );
    },
  );

  test('month virtues compare against day and hour pillars independently', () {
    final dayResult = buildResult(
      '',
      mountain: '子',
      monthGanzhi: '丙申',
      dayGanzhi: '癸卯',
      hourGanzhi: '戊午',
    );
    expect(
      collectTianYueDeFromDiaoti(dayResult, enabledSources: const {'日柱'}),
      contains('天德·月支→日柱癸卯'),
    );

    final hourResult = buildResult(
      '',
      mountain: '子',
      monthGanzhi: '丙申',
      dayGanzhi: '丁卯',
      hourGanzhi: '壬午',
    );
    expect(
      collectTianYueDeFromDiaoti(hourResult, enabledSources: const {'时柱'}),
      contains('月德·月支→时柱壬午'),
    );
  });

  test('separates daily five-yellow text from mergeable summaries', () {
    final grid = List<int>.filled(9, 0);
    grid[7] = 5;
    expect(XiongFangCalculator.buildDayWuHuangSummaries(grid), ['日五黄：坎宫']);
  });

  test('peach blossom uses only selected four-yongshen sources', () {
    final result = buildResult('癸酉', yearGanzhi: '丁卯');

    applyPeachBlossomSources([result], nianMings, const {'年吊替'}, const {
      '年命年柱',
    });
    expect(result.hasPeachBlossom, isTrue);
    expect(result.peachBlossomSources.single, contains('年柱甲子→酉'));

    applyPeachBlossomSources([result], nianMings, const {'年吊替'}, const {
      '年命日柱',
    });
    expect(result.hasPeachBlossom, isFalse);
    expect(result.peachBlossomSources, isEmpty);
  });

  test('peach blossom respects diaoti source switches', () {
    final result = buildResult('癸酉');

    applyPeachBlossomSources([result], nianMings, const {'月吊替'}, const {
      '年命年柱',
    });

    expect(result.hasPeachBlossom, isFalse);
  });

  test('hong luan and tian xi cover all twelve branch mappings', () {
    const hongLuan = {
      '子': '卯',
      '丑': '寅',
      '寅': '丑',
      '卯': '子',
      '辰': '亥',
      '巳': '戌',
      '午': '酉',
      '未': '申',
      '申': '未',
      '酉': '午',
      '戌': '巳',
      '亥': '辰',
    };
    const tianXi = {
      '子': '酉',
      '丑': '申',
      '寅': '未',
      '卯': '午',
      '辰': '巳',
      '巳': '辰',
      '午': '卯',
      '未': '寅',
      '申': '丑',
      '酉': '子',
      '戌': '亥',
      '亥': '戌',
    };

    for (final entry in hongLuan.entries) {
      final result = buildResult('甲${entry.value}');
      final matches = collectHongLuanTianXiSources(
        result,
        [
          {'gan': '甲', 'zhi': entry.key, 'source': '年柱'},
        ],
        enabledYongShenSources: const {'年命年柱'},
        enabledDiaotiSources: const {'年吊替'},
        enableHongLuan: true,
      );
      expect(matches['红鸾'], isNotEmpty, reason: '${entry.key}年红鸾');
    }

    for (final entry in tianXi.entries) {
      final result = buildResult('甲${entry.value}');
      final matches = collectHongLuanTianXiSources(
        result,
        [
          {'gan': '甲', 'zhi': entry.key, 'source': '年柱'},
        ],
        enabledYongShenSources: const {'年命年柱'},
        enabledDiaotiSources: const {'年吊替'},
        enableTianXi: true,
      );
      expect(matches['天喜'], isNotEmpty, reason: '${entry.key}年天喜');
    }
  });

  test('hong luan and tian xi respect yongshen and diaoti switches', () {
    final result = buildResult('丁卯');

    final selectedYear = collectHongLuanTianXiSources(
      result,
      nianMings,
      enabledYongShenSources: const {'年命年柱'},
      enabledDiaotiSources: const {'年吊替'},
      enableHongLuan: true,
    );
    expect(selectedYear['红鸾'], isNotEmpty);

    final selectedDay = collectHongLuanTianXiSources(
      result,
      nianMings,
      enabledYongShenSources: const {'年命日柱'},
      enabledDiaotiSources: const {'年吊替'},
      enableHongLuan: true,
    );
    expect(selectedDay['红鸾'], isEmpty);

    final wrongDiaotiSource = collectHongLuanTianXiSources(
      result,
      nianMings,
      enabledYongShenSources: const {'年命年柱'},
      enabledDiaotiSources: const {'月吊替'},
      enableHongLuan: true,
    );
    expect(wrongDiaotiSource['红鸾'], isEmpty);

    final disabled = collectHongLuanTianXiSources(
      result,
      nianMings,
      enabledYongShenSources: const {'年命年柱'},
      enabledDiaotiSources: const {'年吊替'},
    );
    expect(disabled['红鸾'], isEmpty);
    expect(disabled['天喜'], isEmpty);
  });

  test('annual sun and moon hits receive result badges', () {
    final result = buildResult('');
    result.nianShenShaSources = ['太阳·年吊乙丑', '太阴·月替辛未'];

    final badges = buildResultBadgeSpecs(result).map((badge) => badge.text);

    expect(badges.where((text) => text == '太阳'), hasLength(1));
    expect(badges.where((text) => text == '太阴'), hasLength(1));
  });

  test('human-way big and small month tables cover all twelve months', () {
    const big = ['癸', '艮', '甲', '乙', '巽', '丙', '丁', '坤', '庚', '辛', '乾', '壬'];
    const small = ['丁', '坤', '庚', '辛', '乾', '壬', '癸', '艮', '甲', '乙', '巽', '丙'];

    for (var month = 1; month <= 12; month++) {
      expect(renDaoMountainFor(month, isBigMonth: true), big[month - 1]);
      expect(renDaoMountainFor(month, isBigMonth: false), small[month - 1]);
    }
  });

  test('healing stars use selected date pillars and branch comparison', () {
    final healingModel = ShenJsonModel(
      yongShenMap: {
        '丁卯用神': YongShen(
          ganZhiCollections: {
            '癸酉': GanZhiCollection(xingShen: ['生气']),
          },
        ),
        '甲寅用神': YongShen(
          ganZhiCollections: {
            '乙丑': GanZhiCollection(xingShen: ['生气']),
          },
        ),
      },
    );
    final result = buildResult('乙酉', yearGanzhi: '丁卯');

    final branchMatches = collectHealingStarSources(
      result,
      healingModel,
      enabledPillarSources: const {'择吉年柱'},
    );
    expect(branchMatches['生气'], contains(contains('丁卯→癸酉')));

    final fullMatches = collectHealingStarSources(
      result,
      healingModel,
      enabledPillarSources: const {'择吉年柱'},
      compareFullGanzhi: true,
    );
    expect(fullMatches['生气'], isEmpty);

    final excludedYear = collectHealingStarSources(
      result,
      healingModel,
      enabledPillarSources: const {'择吉月柱'},
    );
    expect(excludedYear['生气'], isEmpty);
  });

  test('tian yi keeps one longest candidate for each selected pillar', () {
    final healingModel = ShenJsonModel(
      yongShenMap: {
        '丁卯用神': YongShen(
          ganZhiCollections: {
            '甲子': GanZhiCollection(xingShen: ['天医']),
            '丙子': GanZhiCollection(xingShen: ['天医', '天德', '月德']),
          },
        ),
        '甲寅用神': YongShen(
          ganZhiCollections: {
            '丁丑': GanZhiCollection(xingShen: ['天医']),
            '己丑': GanZhiCollection(xingShen: ['天医', '天喜']),
          },
        ),
      },
    );
    final result = buildResult('甲子、丙子、丁丑、己丑', yearGanzhi: '丁卯');

    final matches = collectHealingStarSources(
      result,
      healingModel,
      enabledPillarSources: const {'择吉年柱', '择吉月柱'},
      compareFullGanzhi: true,
    );

    expect(matches['天医'], hasLength(2));
    expect(matches['天医'], contains(contains('择吉年柱丁卯→丙子')));
    expect(matches['天医'], contains(contains('择吉月柱甲寅→己丑')));
    expect(matches['天医'], isNot(contains(contains('→甲子'))));
    expect(matches['天医'], isNot(contains(contains('→丁丑'))));
  });

  test('healing result badges show human way, life qi and heavenly doctor', () {
    final result = buildResult('');
    result.hasRenDao = true;
    result.hasShengQi = true;
    result.hasTianYi = true;
    result.renDaoSource = '农历正月大月·癸山';
    result.shengQiSources = ['择吉年柱丁卯→癸酉（年吊癸酉）'];
    result.tianYiSources = ['择吉月柱甲寅→丙子（月替丙子）'];

    final badges = buildResultBadgeSpecs(result).map((badge) => badge.text);
    expect(badges, containsAll(['人道', '生气', '天医']));
  });

  test(
    'eight-house mappings and four-pillar xor follow configured trigrams',
    () {
      expect(guaCodeFromGanzhi('甲子'), xorGuaCodes(['111', '010']));
      expect(guaCodeFromGanzhi('乙未'), '000');
      expect(guaCodeFromGanzhi('辛巳'), '000');
      expect(
        guaCodeFromFourPillars(['甲子', '乙丑', '丙寅', '丁卯']),
        xorGuaCodes(['111', '010', '000', '100', '100', '100', '011', '001']),
      );
    },
  );

  test('all twenty-four mountains convert to their eight-house gua palace', () {
    const expected = {
      '坎': ['壬', '子', '癸'],
      '坤': ['未', '坤', '申'],
      '震': ['甲', '卯', '乙'],
      '巽': ['辰', '巽', '巳'],
      '乾': ['戌', '乾', '亥'],
      '兑': ['庚', '酉', '辛'],
      '艮': ['丑', '艮', '寅'],
      '离': ['丙', '午', '丁'],
    };
    for (final entry in expected.entries) {
      for (final mountain in entry.value) {
        expect(guaNameFromMountain(mountain), entry.key);
      }
    }
  });

  test('eight-house result optionally includes life gua', () {
    final withoutMing = calculateBaZhaiGuiCang(
      sittingGua: '乾',
      mountain: '子',
      timePillars: const ['甲子', '乙丑', '丙寅', '丁卯'],
    )!;
    final withMing = calculateBaZhaiGuiCang(
      sittingGua: '乾',
      mountain: '子',
      timePillars: const ['甲子', '乙丑', '丙寅', '丁卯'],
      mingGuaCode: '001',
      useMingGua: true,
    )!;

    expect(withoutMing.mingGua, isEmpty);
    expect(withMing.mingGua, '震');
    expect(withMing.resultGua, isNot(withoutMing.resultGua));
  });

  test('eight-house result gua maps to all configured wandering stars', () {
    const expected = {
      '艮': ('生气', '大吉', true),
      '兑': ('天医', '次吉', true),
      '乾': ('延年', '中吉', true),
      '坤': ('伏位', '小吉', true),
      '巽': ('五鬼', '大凶', false),
      '离': ('六煞', '次凶', false),
      '震': ('祸害', '小凶', false),
      '坎': ('绝命', '极凶', false),
    };

    for (final entry in expected.entries) {
      final actual = baZhaiYouXing[entry.key]!;
      expect(actual.star, entry.value.$1);
      expect(actual.grade, entry.value.$2);
      expect(actual.auspicious, entry.value.$3);
    }
  });

  test('eight-house badges show both auspicious and inauspicious results', () {
    final result = buildResult('');
    result.baZhaiGuiCangStar = '生气';
    result.baZhaiGuiCangGrade = '大吉';
    result.baZhaiGuiCangDetail = '坐卦乾、方卦坎、时卦兑→艮·生气·大吉';
    result.hasBaZhaiGuiCang = true;
    expect(
      buildResultBadgeSpecs(result).map((badge) => badge.text),
      contains('八宅·生气·大吉'),
    );
    expect(
      buildDetailBadgeSpecs(result).map((badge) => badge.text),
      contains('八宅归藏·坐卦乾、方卦坎、时卦兑→艮·生气·大吉'),
    );

    result.hasBaZhaiGuiCang = false;
    result.baZhaiGuiCangStar = '绝命';
    result.baZhaiGuiCangGrade = '极凶';
    result.baZhaiGuiCangDetail = '坐卦乾、方卦坎、时卦坤→坎·绝命·极凶';
    expect(
      buildResultBadgeSpecs(result).map((badge) => badge.text),
      contains('八宅·绝命·极凶'),
    );
    expect(
      buildDetailBadgeSpecs(result).map((badge) => badge.text),
      contains('八宅归藏·坐卦乾、方卦坎、时卦坤→坎·绝命·极凶'),
    );
  });

  test(
    'peach childbirth parent category contains its three child categories',
    () {
      final peachNianMings = [
        {'gan': '乙', 'zhi': '丑', 'source': '年柱'},
      ];
      final peach = buildResult('甲午');
      final hongLuan = buildResult('丙寅');
      final tianXi = buildResult('戊申');
      final raw = [peach, hongLuan, tianXi];

      ZejiFilterResult filter(String category) => applyZejiRankAndFilter(
        raw: raw,
        selectedCategory: category,
        luMaCategory: '禄/马',
        peachBlossomCategory: '桃花生子',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: null,
        nianMingList: peachNianMings,
        peachEnabledSources: const {'年吊替'},
        peachYongShenSources: const {'年命年柱'},
        enableHongLuan: true,
        enableTianXi: true,
        hongLuanTianXiEnabledSources: const {'年吊替'},
        hongLuanTianXiYongShenSources: const {'年命年柱'},
      );

      expect(filter('桃花生子').results, hasLength(3));
      expect(filter('桃花').results, [peach]);
      expect(filter('红鸾').results, [hongLuan]);
      expect(filter('天喜').results, [tianXi]);
    },
  );
}
