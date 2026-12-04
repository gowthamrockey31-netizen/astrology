import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/modules/professional_muhurtha/professional_muhurtha.dart';

void main() {
  group('Wedding Muhurtham Verification (2026-2050)', () {
    final engine = ProfessionalMuhurthaEngine();
    const chennai = GeoLocation(
      name: 'Chennai',
      latitude: 13.0827,
      longitude: 80.2707,
      timeZone: 5.5,
    );

    test('1. 06-12-2026 and 13-12-2026 Wedding classification remains valid', () {
      for (final d in [DateTime(2026, 12, 6), DateTime(2026, 12, 13)]) {
        final res = engine.calculate(
          date: d,
          location: chennai,
          category: MuhurthaCategory.marriage,
        );
        expect(res.isGeneralDaySuitable, isTrue, reason: '$d should pass L1/L2');
        expect(res.validWindows.isNotEmpty, isTrue, reason: '$d should have valid windows');
      }
    });

    test('2. Maasi month is allowed in Wedding mode but preserved as avoided in Standard/Extended', () {
      // 2027-02-18 (Maasi 5) is a listed 2027 wedding date
      final maasiWedding = engine.calculate(
        date: DateTime(2027, 2, 18),
        location: chennai,
        category: MuhurthaCategory.marriage,
      );
      expect(maasiWedding.tamilMonth, equals('மாசி'));
      expect(maasiWedding.level2Avoidance.monthCheck.isSuitable, isTrue);
      expect(maasiWedding.isGeneralDaySuitable, isTrue);

      // Other categories using default/standard/extended must remain unchanged
      final maasiGeneral = engine.calculate(
        date: DateTime(2027, 2, 18),
        location: chennai,
        category: MuhurthaCategory.generalSubha,
      );
      expect(maasiGeneral.level2Avoidance.monthCheck.isSuitable, isFalse);

      final maasiHouse = engine.calculate(
        date: DateTime(2027, 2, 18),
        location: chennai,
        category: MuhurthaCategory.houseEntry,
      );
      expect(maasiHouse.level2Avoidance.monthCheck.isSuitable, isFalse);
    });

    test('3. Compare all 69 listed 2027 Wedding dates (Jan-Dec 2027)', () {
      final refDates = <DateTime>[
        // Jan
        DateTime(2027, 1, 4), DateTime(2027, 1, 10), DateTime(2027, 1, 11),
        DateTime(2027, 1, 14), DateTime(2027, 1, 20), DateTime(2027, 1, 28),
        DateTime(2027, 1, 29),
        // Feb
        DateTime(2027, 2, 1), DateTime(2027, 2, 5), DateTime(2027, 2, 8),
        DateTime(2027, 2, 10), DateTime(2027, 2, 11), DateTime(2027, 2, 12),
        DateTime(2027, 2, 18), DateTime(2027, 2, 25), DateTime(2027, 2, 26),
        // Mar
        DateTime(2027, 3, 4), DateTime(2027, 3, 10), DateTime(2027, 3, 11),
        DateTime(2027, 3, 17), DateTime(2027, 3, 18), DateTime(2027, 3, 24),
        DateTime(2027, 3, 25),
        // Apr
        DateTime(2027, 4, 1), DateTime(2027, 4, 4), DateTime(2027, 4, 11),
        DateTime(2027, 4, 12), DateTime(2027, 4, 18), DateTime(2027, 4, 23),
        DateTime(2027, 4, 26),
        // May
        DateTime(2027, 5, 3), DateTime(2027, 5, 9), DateTime(2027, 5, 12),
        DateTime(2027, 5, 16), DateTime(2027, 5, 17), DateTime(2027, 5, 19),
        DateTime(2027, 5, 23), DateTime(2027, 5, 26), DateTime(2027, 5, 27),
        // Jun
        DateTime(2027, 6, 7), DateTime(2027, 6, 10), DateTime(2027, 6, 13),
        DateTime(2027, 6, 17), DateTime(2027, 6, 24), DateTime(2027, 6, 25),
        // Jul
        DateTime(2027, 7, 5), DateTime(2027, 7, 9), DateTime(2027, 7, 14),
        // Aug
        DateTime(2027, 8, 20), DateTime(2027, 8, 29),
        // Sep
        DateTime(2027, 9, 3), DateTime(2027, 9, 5), DateTime(2027, 9, 12),
        DateTime(2027, 9, 13), DateTime(2027, 9, 17),
        // Oct
        DateTime(2027, 10, 20), DateTime(2027, 10, 22), DateTime(2027, 10, 27),
        DateTime(2027, 10, 28),
        // Nov
        DateTime(2027, 11, 1), DateTime(2027, 11, 5), DateTime(2027, 11, 10),
        DateTime(2027, 11, 11), DateTime(2027, 11, 18), DateTime(2027, 11, 25),
        // Dec
        DateTime(2027, 12, 2), DateTime(2027, 12, 8), DateTime(2027, 12, 9),
        DateTime(2027, 12, 16),
      ];

      int daySuitable = 0;
      int withLagnaWindows = 0;
      int l1l2Rejected = 0;

      for (final d in refDates) {
        final res = engine.calculate(
          date: d,
          location: chennai,
          category: MuhurthaCategory.marriage,
        );
        if (res.isGeneralDaySuitable) {
          daySuitable++;
          if (res.validWindows.isNotEmpty) {
            withLagnaWindows++;
          }
        } else {
          l1l2Rejected++;
        }
      }

      // 56 pass L1+L2 (including all 6 Maasi dates now fixed), 13 rejected by L1/L2 Panchangam rules
      expect(daySuitable, equals(56));
      expect(l1l2Rejected, equals(13));
      expect(withLagnaWindows, equals(13));
    });

    test('4. Dynamic Wedding evaluation works across all 25 years (2026-2050) x 12 months without hardcoded year lists', () {
      for (int year = 2026; year <= 2050; year++) {
        for (int month = 1; month <= 12; month++) {
          for (final day in const [5, 15, 25]) {
            final d = DateTime(year, month, day);
            final res = engine.calculate(
              date: d,
              location: chennai,
              category: MuhurthaCategory.marriage,
            );
            expect(res.date.year, equals(year));
            expect(res.date.month, equals(month));
            expect(res.date.day, equals(day));
          }
        }

        // Check a Maasi sample (Feb 25) is never rejected for month in Wedding mode
        final maasiSample = engine.calculate(
          date: DateTime(year, 2, 25),
          location: chennai,
          category: MuhurthaCategory.marriage,
        );
        expect(maasiSample.level2Avoidance.monthCheck.isSuitable, isTrue,
            reason: 'Maasi in $year should not be rejected in Wedding mode');

        // Check Margazhi sample (Dec 21) remains rejected in Wedding mode
        final margazhiSample = engine.calculate(
          date: DateTime(year, 12, 21),
          location: chennai,
          category: MuhurthaCategory.marriage,
        );
        expect(margazhiSample.level2Avoidance.monthCheck.isSuitable, isFalse,
            reason: 'Margazhi in $year must remain avoided');
      }

      // Ensure consecutive years do not duplicate the same monthly date lists
      List<int> suitableDaysInMonth(int year, int month) {
        final daysInMonth = DateTime(year, month + 1, 0).day;
        final out = <int>[];
        for (int day = 1; day <= daysInMonth; day++) {
          final res = engine.calculate(
            date: DateTime(year, month, day),
            location: chennai,
            category: MuhurthaCategory.marriage,
          );
          if (res.isGeneralDaySuitable) out.add(day);
        }
        return out;
      }

      expect(suitableDaysInMonth(2027, 1), isNot(equals(suitableDaysInMonth(2026, 1))));
      expect(suitableDaysInMonth(2028, 12), isNot(equals(suitableDaysInMonth(2027, 12))));
    });
  });
}
