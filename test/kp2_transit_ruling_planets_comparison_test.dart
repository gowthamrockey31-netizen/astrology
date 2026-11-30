import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/kp_method_2/kp_method_2.dart';

void main() {
  group('KP2 Complete Transit Ruling Planets & Birth-Transit Comparison Tests', () {
    final birthProfile1 = KP2BirthData.defaultTestProfile(); // 15-08-1995, 01:25 PM, Erode
    final birthProfile2 = KP2BirthData(
      date: DateTime(1990, 5, 10),
      time: '06:15 AM',
      place: 'Chennai, Tamil Nadu',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
    );

    final transit1 = KP2BirthData(
      date: DateTime(2026, 11, 29),
      time: '07:15:30 PM',
      place: 'Chennai, Tamil Nadu',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
    );

    final transit2 = KP2BirthData(
      date: DateTime(2026, 11, 30),
      time: '09:30:00 AM',
      place: 'Mumbai, Maharashtra',
      latitude: 19.0760,
      longitude: 72.8777,
      timezone: 5.5,
    );

    test('1. Complete Transit Ascendant & Moon details and 10 Ruling Planets', () {
      final result = KP2CompleteEngine.calculate(birthProfile1, transitData: transit1);
      final rp = result.rulingPlanets;

      expect(rp.transitAscendant, isNotNull);
      expect(rp.transitMoon, isNotNull);
      expect(rp.birthAscendant, isNotNull);
      expect(rp.birthMoon, isNotNull);

      final tAsc = rp.transitAscendant!;
      final tMoon = rp.transitMoon!;

      // Verify all 8 attributes for Transit Ascendant
      expect(tAsc.rasiIndex, inInclusiveRange(0, 11));
      expect(tAsc.rasiNameTa.isNotEmpty, isTrue);
      expect(tAsc.nakshatraIndex, inInclusiveRange(0, 26));
      expect(tAsc.nakshatraNameTa.isNotEmpty, isTrue);
      expect(tAsc.pada, inInclusiveRange(1, 4));
      expect(tAsc.fiveLords, equals(rp.ascendantRulingPlanets));

      // Verify all 8 attributes for Transit Moon
      expect(tMoon.rasiIndex, inInclusiveRange(0, 11));
      expect(tMoon.rasiNameTa.isNotEmpty, isTrue);
      expect(tMoon.nakshatraIndex, inInclusiveRange(0, 26));
      expect(tMoon.nakshatraNameTa.isNotEmpty, isTrue);
      expect(tMoon.pada, inInclusiveRange(1, 4));
      expect(tMoon.fiveLords, equals(rp.moonRulingPlanets));

      // Verify 10 original positions preserved & unique list deduplicates only tenRulingPlanets
      expect(rp.tenRulingPlanets.length, equals(10));
      final expectedUnique = <KP2Planet>[];
      for (final p in rp.tenRulingPlanets) {
        if (!expectedUnique.contains(p)) expectedUnique.add(p);
      }
      expect(rp.uniqueRulingPlanets, equals(expectedUnique));
      expect(rp.uniqueRulingPlanets.length, lessThanOrEqualTo(rp.tenRulingPlanets.length));
    });

    test('2. Birth vs Transit Comparison preserves actual Birth Horoscope data', () {
      final birthOnly = KP2CompleteEngine.calculate(birthProfile2);
      final withTransit = KP2CompleteEngine.calculate(birthProfile2, transitData: transit1);
      final rp = withTransit.rulingPlanets;

      // Birth Ascendant matches birth-only calculation
      final birthAscCusp = birthOnly.getCusp(1);
      expect(rp.birthAscendant!.siderealLongitude, closeTo(birthAscCusp.longitude, 1e-6));
      expect(rp.birthAscendant!.rasiIndex, equals(birthAscCusp.rasiIndex));
      expect(rp.birthAscendant!.nakshatraIndex, equals(birthAscCusp.nakshatraIndex));
      expect(rp.birthAscendant!.pada, equals(birthAscCusp.pada));
      expect(rp.birthAscendant!.signLord, equals(birthAscCusp.signLord));
      expect(rp.birthAscendant!.starLord, equals(birthAscCusp.starLord));
      expect(rp.birthAscendant!.subLord, equals(birthAscCusp.subLord));
      expect(rp.birthAscendant!.subSubLord, equals(birthAscCusp.subSubLord));

      // Birth Moon matches birth-only calculation
      final birthMoonPos = birthOnly.getPosition(KP2Planet.moon);
      expect(rp.birthMoon!.siderealLongitude, closeTo(birthMoonPos.siderealLongitude, 1e-6));
      expect(rp.birthMoon!.rasiIndex, equals(birthMoonPos.rasiIndex));
      expect(rp.birthMoon!.nakshatraIndex, equals(birthMoonPos.nakshatraIndex));
      expect(rp.birthMoon!.pada, equals(birthMoonPos.pada));

      // Transit values differ from Birth values (not substituted)
      expect(
        rp.transitAscendant!.siderealLongitude,
        isNot(closeTo(rp.birthAscendant!.siderealLongitude, 0.01)),
      );
      expect(
        rp.transitMoon!.siderealLongitude,
        isNot(closeTo(rp.birthMoon!.siderealLongitude, 0.01)),
      );
    });

    test('3. Consistent KP Lahiri Ayanamsa across Birth & Transit positions', () {
      final result = KP2CompleteEngine.calculate(birthProfile1, transitData: transit1);
      final tJd = KP2AstronomyEngine.getJulianDay(transit1);
      final tAyanamsa = KP2AstronomyEngine.getLahiriAyanamsa(tJd);
      final tCusps = KP2CuspEngine.calculateCusps(
        birthData: transit1,
        jd: tJd,
        ayanamsa: tAyanamsa,
      );
      final tPlanets = KP2AstronomyEngine.calculatePlanets(
        birthData: transit1,
        jd: tJd,
        ayanamsa: tAyanamsa,
        cusps: tCusps,
      );

      expect(
        result.rulingPlanets.transitAscendant!.siderealLongitude,
        closeTo(tCusps.firstWhere((c) => c.house == 1).longitude, 1e-6),
      );
      expect(
        result.rulingPlanets.transitMoon!.siderealLongitude,
        closeTo(tPlanets.firstWhere((p) => p.planet == KP2Planet.moon).siderealLongitude, 1e-6),
      );
    });

    test('4. Dynamic Recalculation on Transit Date/Time/Location change', () {
      final r1 = KP2CompleteEngine.calculate(birthProfile1, transitData: transit1);
      final r2 = KP2CompleteEngine.calculate(birthProfile1, transitData: transit2);

      // Transit changes
      expect(
        r1.rulingPlanets.transitAscendant!.siderealLongitude,
        isNot(closeTo(r2.rulingPlanets.transitAscendant!.siderealLongitude, 0.01)),
      );
      expect(
        r1.rulingPlanets.transitMoon!.siderealLongitude,
        isNot(closeTo(r2.rulingPlanets.transitMoon!.siderealLongitude, 0.01)),
      );

      // Birth horoscope remains completely unchanged
      expect(
        r1.rulingPlanets.birthAscendant!.siderealLongitude,
        closeTo(r2.rulingPlanets.birthAscendant!.siderealLongitude, 1e-6),
      );
      expect(
        r1.rulingPlanets.birthMoon!.siderealLongitude,
        closeTo(r2.rulingPlanets.birthMoon!.siderealLongitude, 1e-6),
      );
    });

    testWidgets('5. KP2RulingPlanetsWidget renders transit details & both comparison tables', (tester) async {
      final result = KP2CompleteEngine.calculate(birthProfile1, transitData: transit1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: KP2RulingPlanetsWidget(
                rulingPlanets: result.rulingPlanets,
                birthData: result.birthData,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('ஆளும் கிரகங்கள்'), findsOneWidget);
      expect(find.text('கோச்சார லக்னம் (Transit Ascendant)'), findsOneWidget);
      expect(find.text('கோச்சார சந்திரன் (Transit Moon)'), findsOneWidget);
      expect(
        find.text('பிறப்பு லக்னம் vs கோச்சார லக்னம் ஒப்பீடு (Birth vs Transit Ascendant)'),
        findsOneWidget,
      );
      expect(
        find.text('பிறப்பு சந்திரன் vs கோச்சார சந்திரன் ஒப்பீடு (Birth vs Transit Moon)'),
        findsOneWidget,
      );
    });
  });
}
