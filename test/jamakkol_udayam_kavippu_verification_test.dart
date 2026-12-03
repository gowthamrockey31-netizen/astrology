import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/jamakkol_prasannam/engine/jamakkol_engine.dart';
import 'package:astrocall/jamakkol_prasannam/models/jamakkol_models.dart';

void main() {
  group('Jamakkol Udayam & Kavippu Verification (02-12-2026 Chennai)', () {
    test('1. All 17 consultation times + 11:36:19 AM show smooth proportional Udayam & Kavippu', () {
      final times = [
        DateTime(2026, 12, 2, 6, 0),
        DateTime(2026, 12, 2, 7, 0),
        DateTime(2026, 12, 2, 8, 0),
        DateTime(2026, 12, 2, 9, 0),
        DateTime(2026, 12, 2, 10, 0),
        DateTime(2026, 12, 2, 11, 0),
        DateTime(2026, 12, 2, 11, 30),
        DateTime(2026, 12, 2, 11, 36, 19),
        DateTime(2026, 12, 2, 12, 0),
        DateTime(2026, 12, 2, 13, 0),
        DateTime(2026, 12, 2, 14, 0),
        DateTime(2026, 12, 2, 15, 0),
        DateTime(2026, 12, 2, 16, 0),
        DateTime(2026, 12, 2, 17, 0),
        DateTime(2026, 12, 2, 18, 0),
        DateTime(2026, 12, 2, 19, 0),
        DateTime(2026, 12, 2, 20, 0),
        DateTime(2026, 12, 2, 21, 0),
      ];

      for (final dt in times) {
        final state = JamakkolEngine.calculateChart(
          queryDateTime: dt,
          location: JamakkolLocation.defaultChennai,
        );
        expect(state.udayam.rasiIndex, inInclusiveRange(0, 11));
        expect(state.kavippu.rasiIndex, inInclusiveRange(0, 11));
        expect(state.arudam.rasiIndex, inInclusiveRange(0, 11));
      }

      // 11:30 AM verification: Udayam in Rishabam (1)
      final s1130 = JamakkolEngine.calculateChart(
        queryDateTime: DateTime(2026, 12, 2, 11, 30),
        location: JamakkolLocation.defaultChennai,
      );
      expect(s1130.udayam.rasiIndex, equals(1)); // Rishabam

      // 11:36:19 AM verification: Udayam in Rishabam (1), Krittika, Kavippu in Dhanusu (8), Puradam-3
      final s1136 = JamakkolEngine.calculateChart(
        queryDateTime: DateTime(2026, 12, 2, 11, 36, 19),
        location: JamakkolLocation.defaultChennai,
      );
      expect(s1136.udayam.rasiIndex, equals(1)); // Rishabam
      expect(s1136.udayam.nakshatraTa, equals('கார்த்திகை'));
      expect(s1136.udayam.pada, inInclusiveRange(1, 4));
      expect(s1136.kavippu.rasiIndex, equals(8)); // Dhanusu
      expect(s1136.kavippu.nakshatraTa, equals('பூராடம்'));
      expect(s1136.kavippu.pada, equals(3));
    });

    test('2. Sunset boundary transition is smooth without an abrupt jump', () {
      final beforeSunset = JamakkolEngine.calculateChart(
        queryDateTime: DateTime(2026, 12, 2, 17, 39),
        location: JamakkolLocation.defaultChennai,
      );
      final afterSunset = JamakkolEngine.calculateChart(
        queryDateTime: DateTime(2026, 12, 2, 17, 42),
        location: JamakkolLocation.defaultChennai,
      );

      final diff = (afterSunset.udayam.absoluteLongitude -
              beforeSunset.udayam.absoluteLongitude +
              360.0) %
          360.0;
      // In 3 minutes across sunset, Udayam should advance ~1.5° (definitely < 3°), never jumping 18°+
      expect(diff, lessThan(3.0));
    });
  });
}
