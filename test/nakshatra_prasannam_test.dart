import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/modules/nakshatra_prasannam/nakshatra_prasannam_data.dart';
import 'package:astrocall/modules/nakshatra_prasannam/nakshatra_prasannam_models.dart';
import 'package:astrocall/modules/nakshatra_prasannam/nakshatra_prasannam_calculator.dart';
import 'package:astrocall/modules/nakshatra_prasannam/nakshatra_prasannam_engine.dart';

void main() {
  group('Nakshatra Prasannam Test Suite', () {
    // 1. Ashwini Test (0.0 to 13.3333 degrees)
    test('1. Ashwini verification', () {
      final pos = NakshatraPrasannaCalculator.getNakshatraPosition(5.0);
      expect(pos.nakshatraIndex, equals(0));
      expect(pos.nakshatraNameTamil, equals('அசுவினி'));
      expect(pos.nakshatraNameEnglish, equals('Ashwini'));
      expect(pos.lord, equals(Planet.ketu));
      expect(pos.pada, equals(2)); // 5.0 deg is in Pada 2 (3.333 - 6.666)
    });

    // 2. Bharani Test (13.3333 to 26.6667 degrees)
    test('2. Bharani verification', () {
      final pos = NakshatraPrasannaCalculator.getNakshatraPosition(20.0);
      expect(pos.nakshatraIndex, equals(1));
      expect(pos.nakshatraNameTamil, equals('பரணி'));
      expect(pos.nakshatraNameEnglish, equals('Bharani'));
      expect(pos.lord, equals(Planet.venus));
    });

    // 3. Krittika Test (26.6667 to 40.0 degrees)
    test('3. Krittika verification', () {
      final pos = NakshatraPrasannaCalculator.getNakshatraPosition(30.0);
      expect(pos.nakshatraIndex, equals(2));
      expect(pos.nakshatraNameTamil, equals('கார்த்திகை'));
      expect(pos.nakshatraNameEnglish, equals('Krittika'));
      expect(pos.lord, equals(Planet.sun));
    });

    // 4. Nakshatra boundary test (exactly 13°20' = 13.333333333333334)
    test('4. Nakshatra boundary verification', () {
      final posJustBefore = NakshatraPrasannaCalculator.getNakshatraPosition(13.3333);
      expect(posJustBefore.nakshatraIndex, equals(0)); // Still Ashwini

      final posAtBoundary = NakshatraPrasannaCalculator.getNakshatraPosition(40.0 / 3.0);
      expect(posAtBoundary.nakshatraIndex, equals(1)); // Exactly Bharani start
      expect(posAtBoundary.pada, equals(1));
      expect(posAtBoundary.traversedDegrees, closeTo(0.0, 0.0001));
    });

    // 5. Pada boundary test (e.g. 3°20' = 3.3333333333333335)
    test('5. Pada boundary verification', () {
      final pada1 = NakshatraPrasannaCalculator.getNakshatraPosition(1.0);
      expect(pada1.pada, equals(1));

      final pada2 = NakshatraPrasannaCalculator.getNakshatraPosition(3.3334);
      expect(pada2.pada, equals(2));

      final pada3 = NakshatraPrasannaCalculator.getNakshatraPosition(6.6668);
      expect(pada3.pada, equals(3));

      final pada4 = NakshatraPrasannaCalculator.getNakshatraPosition(10.0001);
      expect(pada4.pada, equals(4));
    });

    // 6. 360° longitude normalization test
    test('6. 360 degree longitude normalization verification', () {
      expect(NakshatraPrasannaCalculator.normalizeLongitude(360.0), closeTo(0.0, 0.0001));
      expect(NakshatraPrasannaCalculator.normalizeLongitude(725.5), closeTo(5.5, 0.0001));
      expect(NakshatraPrasannaCalculator.normalizeLongitude(-10.0), closeTo(350.0, 0.0001));

      final posRevatiEnd = NakshatraPrasannaCalculator.getNakshatraPosition(359.99);
      expect(posRevatiEnd.nakshatraIndex, equals(26));
      expect(posRevatiEnd.nakshatraNameTamil, equals('ரேவதி'));
      expect(posRevatiEnd.lord, equals(Planet.mercury));
    });

    // 7. Sunrise exactly equal to question time test
    test('7. Sunrise exactly equal to question time', () {
      final sunrise = DateTime(2026, 9, 25, 6, 0, 0);
      final question = DateTime(2026, 9, 25, 6, 0, 0);

      final input = PrasannaInput(
        questionDateTime: question,
        sunriseDateTime: sunrise,
        place: 'Chennai',
        latitude: 13.0827,
        longitude: 80.2707,
        moonSunriseLongitude: 10.0, // Ashwini
        planetLongitudes: {
          Planet.sun: 160.0,
          Planet.moon: 10.0,
          Planet.mars: 45.0,
          Planet.mercury: 155.0,
          Planet.jupiter: 75.0,
          Planet.venus: 130.0,
          Planet.saturn: 340.0,
          Planet.rahu: 330.0,
          Planet.ketu: 150.0,
        },
        ascendantLongitude: 165.0,
      );

      final errors = NakshatraPrasannaEngine.validateInput(input);
      expect(errors.isEmpty, isTrue);

      final result = NakshatraPrasannaEngine.calculate(input);
      expect(result.hrm.hrmPlanet, equals(result.drm.lord)); // Must be DRM lord at sunrise!
      expect(result.hrm.elapsedMinutes, equals(0.0));
      expect(result.hrm.startTime, equals(sunrise));
    });

    // 8. Question time after multiple Nakshatra transitions (e.g. 10 hours after sunrise)
    test('8. Question time after multiple transitions', () {
      final sunrise = DateTime(2026, 9, 25, 6, 0, 0);
      final question = DateTime(2026, 9, 25, 16, 30, 0); // 10.5 hours later

      final input = PrasannaInput(
        questionDateTime: question,
        sunriseDateTime: sunrise,
        place: 'Chennai',
        latitude: 13.0827,
        longitude: 80.2707,
        moonSunriseLongitude: 10.0,
        planetLongitudes: {
          Planet.sun: 160.0,
          Planet.moon: 15.0,
          Planet.mars: 45.0,
          Planet.mercury: 155.0,
          Planet.jupiter: 75.0,
          Planet.venus: 130.0,
          Planet.saturn: 340.0,
          Planet.rahu: 330.0,
          Planet.ketu: 150.0,
        },
        ascendantLongitude: 210.0,
      );

      final result = NakshatraPrasannaEngine.calculate(input);
      expect(result.hrm.timeline.isNotEmpty, isTrue);
      expect(result.hrm.startTime.isBefore(question) || result.hrm.startTime.isAtSameMomentAs(question), isTrue);
      expect(result.hrm.endTime.isAfter(question), isTrue);
    });

    // 9. Missing Ascendant test (Ensures no crash)
    test('9. Missing Ascendant does not crash', () {
      final sunrise = DateTime(2026, 9, 25, 6, 0, 0);
      final question = DateTime(2026, 9, 25, 9, 0, 0);

      final input = PrasannaInput(
        questionDateTime: question,
        sunriseDateTime: sunrise,
        place: 'Chennai',
        latitude: 13.0827,
        longitude: 80.2707,
        moonSunriseLongitude: 45.0, // Rohini
        planetLongitudes: {
          Planet.sun: 160.0,
          Planet.moon: 45.0,
          Planet.mars: 45.0,
          Planet.mercury: 155.0,
          Planet.jupiter: 75.0,
          Planet.venus: 130.0,
          Planet.saturn: 340.0,
          Planet.rahu: 330.0,
          Planet.ketu: 150.0,
        },
        ascendantLongitude: null, // MISSING ASCENDANT
      );

      final result = NakshatraPrasannaEngine.calculate(input);
      expect(result.drm.nakshatraNameTamil, equals('ரோகிணி'));
      expect(result.npl, isNotNull);
      // NPL default bhava calculation without crash
      expect(result.npl!.bhava, equals(1));
    });

    // 10. Missing HRM planet longitude (Ensures no crash)
    test('10. Missing HRM planet longitude does not crash', () {
      final sunrise = DateTime(2026, 9, 25, 6, 0, 0);
      final question = DateTime(2026, 9, 25, 6, 10, 0);

      final input = PrasannaInput(
        questionDateTime: question,
        sunriseDateTime: sunrise,
        place: 'Chennai',
        latitude: 13.0827,
        longitude: 80.2707,
        moonSunriseLongitude: 5.0, // Ashwini -> Lord Ketu
        planetLongitudes: {
          // Ketu intentionally omitted from map!
          Planet.sun: 160.0,
          Planet.moon: 5.0,
          Planet.mars: 45.0,
          Planet.mercury: 155.0,
          Planet.jupiter: 75.0,
          Planet.venus: 130.0,
          Planet.saturn: 340.0,
          Planet.rahu: 330.0,
        },
        ascendantLongitude: 100.0,
      );

      expect(() => NakshatraPrasannaEngine.calculate(input), returnsNormally);
      final result = NakshatraPrasannaEngine.calculate(input);
      expect(result.hrm.hrmPlanet, equals(Planet.ketu));
      // Handled gracefully without crash
    });

    // 11. PDF Worked Example 1 (18.04.2021, Tiruppur, Book p. 26-28)
    test('11. PDF Example 1 (18.04.2021): DRM Thiruvadirai -> HRM Anusham, NPL Makaram, Jeeva Moon, Sareera Rahu', () {
      final sunrise = DateTime(2021, 4, 18, 6, 8, 0);
      final question = DateTime(2021, 4, 18, 16, 20, 0); // 4:20 PM
      // Remaining 60 min out of 72 min in Thiruvadirai (index 5, 66.6667°..80.0°) => 60/72 * 13.3333° = 11.1111° remaining
      final moonSunriseLon = 80.0 - (60.0 / 72.0) * (40.0 / 3.0);

      final input = PrasannaInput(
        questionDateTime: question,
        sunriseDateTime: sunrise,
        place: 'Tiruppur',
        latitude: 11.1085,
        longitude: 77.3411,
        moonSunriseLongitude: moonSunriseLon,
        planetLongitudes: {
          Planet.sun: 4.0,       // Ashwini 2
          Planet.moon: 70.0,     // Thiruvadirai (per Book p. 28 prose -> Rahu Sareera)
          Planet.mars: 58.0,     // Mrigashira 2 in Rishabam
          Planet.mercury: 1.55,  // Ashwini 1
          Planet.jupiter: 302.15,// Avittam 3
          Planet.venus: 9.55,    // Ashwini 3
          Planet.saturn: 288.25, // Thiruvonam 3 in Makaram
          Planet.rahu: 49.02,    // Rohini 3 in Rishabam
          Planet.ketu: 229.02,   // Kettai 1
        },
        ascendantLongitude: 140.0,
      );

      final result = NakshatraPrasannaEngine.calculate(input);
      expect(result.drm.nakshatraNameTamil, equals('திருவாதிரை'));
      expect(result.hrm.nakshatraNameTamil, equals('அனுஷம்'));
      expect(result.hrm.hrmPlanet, equals(Planet.saturn));
      expect(result.npl!.rasiTamil, equals('மகரம்'));
      expect(result.jeevaSareera!.jeevaPlanet, equals(Planet.moon));
      expect(result.jeevaSareera!.sareeraPlanet, equals(Planet.rahu));
    });

    // 12. PDF Worked Example 2 (07.05.2021, Dharmapuri, Book p. 30-32)
    test('12. PDF Example 2 (07.05.2021): DRM Poorattathi -> HRM Chitra, NPL Mithunam, Jeeva Venus (Rule 3/4), Sareera Sun', () {
      final sunrise = DateTime(2021, 5, 7, 6, 1, 0);
      final question = DateTime(2021, 5, 7, 19, 45, 0); // 7:45 PM
      // Remaining 12 min (06:01 -> 06:13) out of 64 min in Poorattathi (index 24, 320.0°..333.3333°)
      final moonSunriseLon = (320.0 + (40.0 / 3.0)) - (12.0 / 64.0) * (40.0 / 3.0);

      final input = PrasannaInput(
        questionDateTime: question,
        sunriseDateTime: sunrise,
        place: 'Dharmapuri',
        latitude: 12.1211,
        longitude: 78.1582,
        moonSunriseLongitude: moonSunriseLon,
        planetLongitudes: {
          Planet.sun: 27.51,     // Bharani 4 / Aries (0..30)
          Planet.moon: 330.03,   // Poorattathi 4
          Planet.mars: 74.07,    // Thiruvadirai 3 in Mithunam
          Planet.mercury: 40.85, // Rohini 1 in Rishabam
          Planet.jupiter: 305.02,// Avittam 4
          Planet.venus: 33.30,   // Krittika 2 in Rishabam (Own Sign!)
          Planet.saturn: 289.13, // Thiruvonam 3
          Planet.rahu: 48.03,    // Rohini 3 in Rishabam
          Planet.ketu: 228.03,   // Kettai 1
        },
        ascendantLongitude: 200.0,
      );

      final result = NakshatraPrasannaEngine.calculate(input);
      expect(result.drm.nakshatraNameTamil, equals('பூரட்டாதி'));
      expect(result.hrm.nakshatraNameTamil, equals('சித்திரை'));
      expect(result.hrm.hrmPlanet, equals(Planet.mars));
      expect(result.npl!.rasiTamil, equals('மிதுனம்'));
      // Rahu is conjunct Venus (Own sign Taurus -> stronger!), so Venus takes Jeeva; Venus in Krittika -> Sun is Sareera
      expect(result.jeevaSareera!.jeevaPlanet, equals(Planet.venus));
      expect(result.jeevaSareera!.sareeraPlanet, equals(Planet.sun));
    });

    // 13. PDF Worked Example 3 (26.05.2021, Thiruchendur, Book p. 35)
    test('13. PDF Example 3 (26.05.2021): HRM Revati (Mercury)', () {
      final sunrise = DateTime(2021, 5, 26, 5, 56, 0);
      final question = DateTime(2021, 5, 26, 15, 57, 0); // 3:57 PM
      // Remaining 68 min (05:56 -> 07:04) out of 76 min in Anusham (index 16, 213.3333°..226.6667°)
      final moonSunriseLon = (16 * (40.0 / 3.0) + (40.0 / 3.0)) - (68.0 / 76.0) * (40.0 / 3.0);

      final hrm = NakshatraPrasannaCalculator.calculateHRM(
        sunrise: sunrise,
        questionTime: question,
        drm: NakshatraPrasannaCalculator.getNakshatraPosition(moonSunriseLon),
      );
      expect(hrm.nakshatraNameTamil, equals('ரேவதி'));
      expect(hrm.hrmPlanet, equals(Planet.mercury));
    });

    // 14. Sareera Planet must strictly be Jeeva Planet's Nakshatra Lord (NOT sign lord)
    test('14. Sareera Planet is strictly Jeeva Nakshatra Lord across all 27 nakshatras & screenshot case', () {
      // Screenshot regression case:
      // Source = Mercury in Anusham (215° -> Saturn star) => Jeeva = Saturn
      // Saturn in Uttara Bhadrapada (344° in Pisces -> Saturn star, sign lord Jupiter)
      // Sareera MUST be Saturn (star lord of Uttara Bhadrapada), NOT Jupiter (sign lord of Pisces)!
      final screenshotCase = NakshatraPrasannaCalculator.calculateJeevaSareera(
        sourcePlanet: Planet.mercury,
        planetLongitudes: {
          Planet.mercury: 215.0, // Anusham (Saturn star) in Scorpio
          Planet.saturn: 344.0,  // Uttara Bhadrapada (Saturn star) in Pisces
          Planet.jupiter: 100.0, // Pushya in Cancer
        },
      );
      expect(screenshotCase, isNotNull);
      expect(screenshotCase!.jeevaPlanet, equals(Planet.saturn));
      expect(screenshotCase.sareeraPlanet, equals(Planet.saturn));
      expect(screenshotCase.relation, equals(PlanetaryRelationship.same));

      // Verify all 27 nakshatras for Jeeva Planet produce exact nakshatra lord as Sareera
      const starSpan = 40.0 / 3.0;
      for (int idx = 0; idx < 27; idx++) {
        final midLon = idx * starSpan + 1.0;
        final expectedSareera = kNakshatras[idx].lord;
        // Put source Mercury in Mula (242°, Sagittarius) or Ashwini (2°, Aries) so it is never in the same sign as Ketu
        final sourceLon = (midLon >= 240.0 && midLon < 270.0) ? 2.0 : 242.0;
        final res = NakshatraPrasannaCalculator.calculateJeevaSareera(
          sourcePlanet: Planet.mercury,
          planetLongitudes: {
            Planet.mercury: sourceLon, // Ashwini or Mula -> Ketu
            Planet.ketu: midLon,
          },
        );
        expect(res, isNotNull);
        expect(res!.jeevaPlanet, equals(Planet.ketu));
        expect(
          res.sareeraPlanet,
          equals(expectedSareera),
          reason: 'Nakshatra $idx (${kNakshatras[idx].englishName}) lord mismatch',
        );
      }

      // Boundary test: just before & at Uttara Bhadrapada / Revati boundary (346.6667°)
      final beforeRevati = NakshatraPrasannaCalculator.calculateJeevaSareera(
        sourcePlanet: Planet.mercury,
        planetLongitudes: {
          Planet.mercury: 215.0, // Anusham -> Saturn
          Planet.saturn: 346.66, // Uttara Bhadrapada end -> Saturn
        },
      );
      expect(beforeRevati!.sareeraPlanet, equals(Planet.saturn));

      final inRevati = NakshatraPrasannaCalculator.calculateJeevaSareera(
        sourcePlanet: Planet.mercury,
        planetLongitudes: {
          Planet.mercury: 215.0, // Anusham -> Saturn
          Planet.saturn: 346.67, // Revati start -> Mercury
        },
      );
      expect(inRevati!.sareeraPlanet, equals(Planet.mercury));
      expect(inRevati.relation, equals(PlanetaryRelationship.friend));
    });
  });
}
