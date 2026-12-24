import 'package:diaoti_flutter/features/zeji/zeji_badges.dart';
import 'package:diaoti_flutter/features/zeji/zeji_filter.dart';
import 'package:diaoti_flutter/features/zeji/zeji_target_logic.dart';
import 'package:diaoti_flutter/models/shen_json_model.dart';
import 'package:diaoti_flutter/utils/zeji_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('zeji refactor regression', () {
    final yongShenModel = ShenJsonModel(
      yongShenMap: {
        '甲子用神': YongShen(
          ganZhiCollections: {
            '甲子': GanZhiCollection(xingShen: ['正马', '天禄']),
            '乙丑': GanZhiCollection(xingShen: ['正马']),
          },
        ),
      },
    );
    final nianMingList = [
      {'gan': '甲', 'zhi': '子'},
    ];

    ZejiResult buildResult({
      List<String>? year,
      List<String>? month,
      List<String>? day,
      String yearGanzhi = '丙午',
      String monthGanzhi = '甲午',
      String dayGanzhi = '庚子',
      String hourGanzhi = '丙子',
    }) {
      return ZejiResult(
        time: DateTime(2026, 6, 23, 8, 0),
        degree: 0,
        mountain: '子',
        matchedStars: const ['日'],
        direction: '黄道静盘',
        yearDiaotiGanzhi: year ?? List<String>.filled(9, ''),
        monthDiaotiGanzhi: month ?? List<String>.filled(9, ''),
        dayDiaotiGanzhi: day ?? List<String>.filled(9, ''),
        lunarMonth: 6,
        yearGanzhi: yearGanzhi,
        monthGanzhi: monthGanzhi,
        dayGanzhi: dayGanzhi,
        hourGanzhi: hourGanzhi,
      );
    }

    test('year diaoti does not count for lu/ma tags', () {
      final yearOnly = List<String>.filled(9, '');
      yearOnly[7] = '甲子';
      final result = buildResult(year: yearOnly);

      final stars = collectTargetPalaceStarSources(
        result,
        yongShenModel,
        nianMingList,
      );

      expect(stars['正马'], isNull);
      expect(stars['天禄'], isNull);

      final filtered = applyZejiRankAndFilter(
        raw: [result],
        selectedCategory: '全部',
        luMaCategory: '禄马',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
      );

      expect(filtered.results.single.hasZhengMa, isFalse);
      expect(filtered.results.single.hasTianLu, isFalse);
    });

    test('month/day diaoti count for lu/ma and keep source labels', () {
      final monthOnly = List<String>.filled(9, '');
      final dayOnly = List<String>.filled(9, '');
      monthOnly[7] = '甲子';
      dayOnly[7] = '乙丑';
      final result = buildResult(month: monthOnly, day: dayOnly);

      final stars = collectTargetPalaceStarSources(
        result,
        yongShenModel,
        nianMingList,
      );

      expect(stars['正马'], containsAll(<String>['月吊替', '日吊替']));
      expect(stars['天禄'], <String>['月吊替']);

      final filtered = applyZejiRankAndFilter(
        raw: [result],
        selectedCategory: '全部',
        luMaCategory: '禄马',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
      );

      final tagged = filtered.results.single;
      expect(tagged.hasZhengMa, isTrue);
      expect(tagged.hasTianLu, isTrue);
      expect(tagged.zhengMaSources, containsAll(<String>['月吊替', '日吊替']));
      expect(tagged.tianLuSources, <String>['月吊替']);
    });

    test('lu/ma category does not fallback to all when empty', () {
      final result = buildResult();

      final filtered = applyZejiRankAndFilter(
        raw: [result],
        selectedCategory: '禄马',
        luMaCategory: '禄马',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
      );

      expect(filtered.results, isEmpty);
      expect(filtered.categoryNoMatch, isFalse);
    });

    test('ordinary category falls back to all when no match', () {
      final monthOnly = List<String>.filled(9, '');
      monthOnly[7] = '甲子';
      final result = buildResult(month: monthOnly);

      final filtered = applyZejiRankAndFilter(
        raw: [result],
        selectedCategory: '测试分类',
        luMaCategory: '禄马',
        categoryData: const {
          '测试分类': {
            '星神': [
              {'名称': '不存在的星神'},
            ],
          },
        },
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
      );

      expect(filtered.categoryNoMatch, isTrue);
      expect(filtered.results, hasLength(1));
    });

    test('badge builders keep lu/ma labels and detail sources', () {
      final result = buildResult();
      result.hasTianYueDe = true;
      result.hasZhengMa = true;
      result.hasTianLu = true;
      result.zhengMaSources = ['月吊替', '日吊替'];
      result.tianLuSources = ['月吊替'];

      final listBadges = buildResultBadgeSpecs(
        result,
      ).map((e) => e.text).toList();
      final detailBadges = buildDetailBadgeSpecs(
        result,
      ).map((e) => e.text).toList();

      expect(listBadges, containsAll(<String>['天月德', '马', '禄']));
      expect(detailBadges, contains('正马·月吊、日吊'));
      expect(detailBadges, contains('天禄·月吊'));
    });

    test('san he and sui de categories filter without fallback', () {
      final starGrid = List<String>.filled(9, '');
      starGrid[7] = '甲子';
      final sanHe = buildResult(
        month: starGrid,
        yearGanzhi: '甲寅',
        monthGanzhi: '丙午',
        dayGanzhi: '戊戌',
        hourGanzhi: '庚子',
      );
      final ordinary = buildResult(month: starGrid);

      final sanHeFiltered = applyZejiRankAndFilter(
        raw: [sanHe, ordinary],
        selectedCategory: '三合局',
        luMaCategory: '禄马',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
        enableSanHeJu: true,
      );
      expect(sanHeFiltered.results, [sanHe]);
      expect(sanHeFiltered.categoryNoMatch, isFalse);

      final suiDeGrid = List<String>.filled(9, '');
      suiDeGrid[7] = '庚申';
      final suiDe = buildResult(
        year: suiDeGrid,
        month: starGrid,
        yearGanzhi: '乙巳',
      );
      final noSuiDe = buildResult(month: starGrid, yearGanzhi: '乙巳');
      final suiDeFiltered = applyZejiRankAndFilter(
        raw: [suiDe, noSuiDe],
        selectedCategory: '岁德',
        luMaCategory: '禄马',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
        suiDeEnabledSources: const {'年吊替'},
      );
      expect(suiDeFiltered.results, [suiDe]);
      expect(suiDeFiltered.categoryNoMatch, isFalse);
    });

    test('menu counts keep their own San He and fallback rules', () {
      final sanHe = buildResult(
        yearGanzhi: '甲寅',
        monthGanzhi: '丙午',
        dayGanzhi: '戊戌',
        hourGanzhi: '庚子',
      )..level = 3;
      final other = buildResult()..level = 1;
      final ignored = buildResult();
      expect(sanHe.hasSanHeJu, isFalse);
      final counts = countZejiCategories(
        raw: [sanHe, other, ignored],
        categoryNames: ['全部', '三合局', '岁德', '普通', '空配置', '无配置'],
        luMaCategory: '禄马',
        peachBlossomCategory: '桃花生子',
        peachCategory: '桃花',
        hongLuanCategory: '红鸾',
        tianXiCategory: '天喜',
        healingCategory: '修方却病',
        categoryData: const {
          '普通': {
            '星神': [
              {'名称': '不存在的星神'},
            ],
          },
          '空配置': {},
        },
        categoryThreshold: 1,
        yongShenModel: yongShenModel,
        nianMingList: nianMingList,
        filterForDisplay: (rows) => applyOverflowLevelLimit(
          rows,
          enabled: true,
          countThreshold: 1,
          minimumLevel: 3,
        ),
      );
      expect(counts, {'全部': 1, '三合局': 1, '岁德': 0, '普通': 1, '空配置': 0, '无配置': 0});
      expect(sanHe.hasSanHeJu, isFalse);
    });

    test('overflow level limit only removes lower levels after threshold', () {
      final levelOne = buildResult()..level = 1;
      final levelThree = buildResult()..level = 3;
      final levelSix = buildResult()..level = 6;
      final results = [levelOne, levelThree, levelSix];

      expect(
        applyOverflowLevelLimit(
          results,
          enabled: true,
          countThreshold: 3,
          minimumLevel: 3,
        ),
        results,
      );
      expect(
        applyOverflowLevelLimit(
          results,
          enabled: true,
          countThreshold: 2,
          minimumLevel: 3,
        ),
        [levelThree, levelSix],
      );
      expect(
        applyOverflowLevelLimit(
          results,
          enabled: false,
          countThreshold: 2,
          minimumLevel: 3,
        ),
        results,
      );
    });
  });
}
