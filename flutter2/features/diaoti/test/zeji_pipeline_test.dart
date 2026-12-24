import 'package:diaoti_flutter/features/zeji/zeji_filter.dart';
import 'package:diaoti_flutter/services/python_ephemeris.dart';
import 'package:diaoti_flutter/utils/zeji_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'fixed ephemeris yields repeatable candidates and category counts',
    () async {
      var batches = 0;
      final calculator = ZejiCalculator(
        startDate: DateTime(2026, 6, 23),
        endDate: DateTime(2026, 6, 23),
        latitude: 23,
        longitude: 110,
        nianMingList: const [
          {'gan': '甲', 'zhi': '子'},
        ],
        tianXingData: const {
          '甲子化曜': {
            'main_stars': [
              {
                'celestial_body': '日',
                'yao_stars': ['禄'],
              },
            ],
          },
        },
        currentYearGanzhi: '丙午',
        enableTianXingSanHeOpposite: false,
        enableSiZhuDiZhiChong: false,
        enableSiZhuTianGanChongDay: false,
        enableSiZhuDiZhiXingDay: false,
        enableDayPillarChongNianMing: false,
        computeBatch: (requests) async {
          batches++;
          expect(requests.length, 45);
          expect(requests.first.jdUt, closeTo(2461214.416666667, 0.000001));
          expect(requests.first.lat, 23);
          expect(requests.first.lon, 110);
          return [
            for (var i = 0; i < requests.length; i++)
              MoiraPlanetResult(
                longitudes: [i * 15.0 % 360],
                latitudes: const [],
                speeds: const [],
                azimuths: [i * 15.0 % 360],
                ascendant: 0,
                mc: 0,
                houses: const [],
              ),
          ];
        },
      );
      await calculator.calculate();
      expect(batches, 1);
      final raw = calculator.results;
      final evaluated = raw
          .map((candidate) => candidate.forAssessment())
          .toList();
      assessZejiCandidates(
        raw: evaluated,
        yongShenModel: null,
        nianMingList: const [
          {'gan': '甲', 'zhi': '子'},
        ],
      );
      final ranked = selectZejiCategory(
        raw: evaluated,
        selectedCategory: '全部',
        luMaCategory: '禄马',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: null,
        nianMingList: const [
          {'gan': '甲', 'zhi': '子'},
        ],
      );
      final counts = countZejiCategories(
        raw: evaluated,
        categoryNames: const ['全部', '三合局', '禄马'],
        luMaCategory: '禄马',
        peachBlossomCategory: '桃花生子',
        peachCategory: '桃花',
        hongLuanCategory: '红鸾',
        tianXiCategory: '天喜',
        healingCategory: '修方却病',
        categoryData: const {},
        categoryThreshold: 1,
        yongShenModel: null,
        nianMingList: const [
          {'gan': '甲', 'zhi': '子'},
        ],
        filterForDisplay: (results) => results,
      );
      expect(raw, hasLength(12));
      expect(ranked.results, hasLength(12));
      expect(counts, {'全部': 12, '三合局': 0, '禄马': 0});
      expect(raw.every((candidate) => candidate.solarTerm.isEmpty), isTrue);
      expect(ranked.results.first.solarTerm, isNotEmpty);
      expect(
        ranked.results
            .take(5)
            .map(
              (r) => [
                r.clockTime,
                r.time,
                r.mountain,
                r.level,
                r.matchedStars,
                r.direction,
              ],
            ),
        [
          [
            DateTime(2026, 6, 23, 7, 40),
            DateTime(2026, 6, 23, 6, 58),
            '甲',
            1,
            ['日'],
            '地平动盘',
          ],
          [
            DateTime(2026, 6, 23, 8),
            DateTime(2026, 6, 23, 7, 18),
            '卯',
            1,
            ['日'],
            '地平动盘',
          ],
          [
            DateTime(2026, 6, 23, 8, 20),
            DateTime(2026, 6, 23, 7, 38),
            '乙',
            1,
            ['日'],
            '地平动盘',
          ],
          [
            DateTime(2026, 6, 23, 10, 40),
            DateTime(2026, 6, 23, 9, 58),
            '乙',
            1,
            ['日'],
            '黄道静盘',
          ],
          [
            DateTime(2026, 6, 23, 11),
            DateTime(2026, 6, 23, 10, 18),
            '卯',
            1,
            ['日'],
            '黄道静盘',
          ],
        ],
      );
    },
  );
}
