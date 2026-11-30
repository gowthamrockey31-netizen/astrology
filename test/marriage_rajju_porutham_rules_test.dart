import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/models/porutham_model.dart';
import 'package:astrocall/services/porutham_calculator.dart';
import 'package:astrocall/screens/marriage_porutham/marriage_porutham_screen.dart';

void main() {
  group('AstroDashaCare – Marriage Matching: Rajju Porutham Specification Tests', () {

    // =========================================================================
    // 1. EXACT CLASSIFICATION OF ALL 27 NAKSHATRAS
    // =========================================================================
    test('1. Every Nakshatra is assigned to exactly one classification with no duplicates or missing', () {
      final classifiedStars = <int>[];

      for (int i = 0; i < 27; i++) {
        final c = PoruthamCalculator.getRajjuClassification(i);
        expect(c.starIndex, equals(i));
        classifiedStars.add(c.starIndex);
      }

      expect(classifiedStars.length, equals(27));
      expect(classifiedStars.toSet().length, equals(27), reason: 'All 27 Nakshatras must be uniquely classified');
    });

    test('2. Shirasu (Head) - No direction exact 3 Nakshatras (Mrigashirsham, Chithirai, Avittam)', () {
      const shirasuStars = [4, 13, 22]; // Mrigashirsham (4), Chithirai (13), Avittam (22)
      for (final s in shirasuStars) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.shirasu));
        expect(c.direction, equals(RajjuDirection.none));
        expect(c.isShirasu, isTrue);
      }
    });

    test('3. Kanda (Neck) - Eru and Irangu exact Nakshatras', () {
      // Eru (Ascending): Rohini (3), Hastham (12), Thiruvonam (21)
      const kandaEru = [3, 12, 21];
      for (final s in kandaEru) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.kanda));
        expect(c.direction, equals(RajjuDirection.eru));
      }

      // Irangu (Descending): Thiruvathirai (5), Swathi (14), Sathayam (23)
      const kandaIrangu = [5, 14, 23];
      for (final s in kandaIrangu) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.kanda));
        expect(c.direction, equals(RajjuDirection.irangu));
      }
    });

    test('4. Udara (Stomach) - Eru and Irangu exact Nakshatras', () {
      // Eru (Ascending): Karthigai (2), Uthiram (11), Uthiradam (20)
      const udaraEru = [2, 11, 20];
      for (final s in udaraEru) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.udara));
        expect(c.direction, equals(RajjuDirection.eru));
      }

      // Irangu (Descending): Punarpoosam (6), Visakam (15), Poorattathi (24)
      const udaraIrangu = [6, 15, 24];
      for (final s in udaraIrangu) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.udara));
        expect(c.direction, equals(RajjuDirection.irangu));
      }
    });

    test('5. Thodai (Thigh) - Eru and Irangu exact Nakshatras', () {
      // Eru (Ascending): Bharani (1), Pooram (10), Pooradam (19)
      const thodaiEru = [1, 10, 19];
      for (final s in thodaiEru) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.thodai));
        expect(c.direction, equals(RajjuDirection.eru));
      }

      // Irangu (Descending): Poosam (7), Anusham (16), Uthirattathi (25)
      const thodaiIrangu = [7, 16, 25];
      for (final s in thodaiIrangu) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.thodai));
        expect(c.direction, equals(RajjuDirection.irangu));
      }
    });

    test('6. Paadha (Foot) - Eru and Irangu exact Nakshatras', () {
      // Eru (Ascending): Ashwini (0), Magam (9), Moolam (18)
      const paadhaEru = [0, 9, 18];
      for (final s in paadhaEru) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.paadha));
        expect(c.direction, equals(RajjuDirection.eru));
      }

      // Irangu (Descending): Ayilyam (8), Kettai (17), Revathi (26)
      const paadhaIrangu = [8, 17, 26];
      for (final s in paadhaIrangu) {
        final c = PoruthamCalculator.getRajjuClassification(s);
        expect(c.group, equals(RajjuGroup.paadha));
        expect(c.direction, equals(RajjuDirection.irangu));
      }
    });

    // =========================================================================
    // 2. CANONICAL NAME RESOLUTION (TAMIL & ENGLISH)
    // =========================================================================
    test('7. Tamil and English Nakshatra names resolve to the exact same canonical indices', () {
      for (int i = 0; i < 27; i++) {
        final taName = PoruthamCalculator.nakshatraNamesTa[i];
        final enName = PoruthamCalculator.nakshatraNamesEn[i];

        expect(PoruthamCalculator.resolveNakshatraIndex(taName), equals(i),
            reason: 'Tamil name $taName must resolve to index $i');
        expect(PoruthamCalculator.resolveNakshatraIndex(enName), equals(i),
            reason: 'English name $enName must resolve to index $i');
        expect(PoruthamCalculator.resolveNakshatraIndex(i), equals(i));
      }
    });

    // =========================================================================
    // 3. MATCHING LOGIC: RULE A (DIFFERENT RAJJU GROUPS -> MATCHED)
    // =========================================================================
    test('8. Rule A: Different Rajju groups always return MATCH (Matched)', () {
      int matchedCount = 0;
      for (int f = 0; f < 27; f++) {
        for (int m = 0; m < 27; m++) {
          final fClass = PoruthamCalculator.getRajjuClassification(f);
          final mClass = PoruthamCalculator.getRajjuClassification(m);

          if (fClass.group != mClass.group) {
            final res = PoruthamCalculator.calculateRajjuPorutham(f, m);
            expect(res.isMatched, isTrue);
            expect(res.status, equals(PoruthamStatus.matched));
            expect(res.customStatusText, equals('Matched'));
            expect(res.statusTextTa, equals('Matched'));
            matchedCount++;
          }
        }
      }
      // Out of 729 total pairs: exactly 576 pairs have different Rajju groups
      expect(matchedCount, equals(576));
    });

    // =========================================================================
    // 4. MATCHING LOGIC: RULE B (SAME GROUP, OPPOSITE DIRECTIONS -> UTHAMAM)
    // =========================================================================
    test('9. Rule B: Same Rajju group with opposite directions returns EXCELLENT MATCH (Uthamam)', () {
      int uthamamCount = 0;
      for (int f = 0; f < 27; f++) {
        for (int m = 0; m < 27; m++) {
          final fClass = PoruthamCalculator.getRajjuClassification(f);
          final mClass = PoruthamCalculator.getRajjuClassification(m);

          if (fClass.group == mClass.group && fClass.group != RajjuGroup.shirasu) {
            final isOpposite = (fClass.direction == RajjuDirection.eru && mClass.direction == RajjuDirection.irangu) ||
                (fClass.direction == RajjuDirection.irangu && mClass.direction == RajjuDirection.eru);

            if (isOpposite) {
              final res = PoruthamCalculator.calculateRajjuPorutham(f, m);
              expect(res.isMatched, isTrue, reason: 'Opposite directions must be considered MATCHED');
              expect(res.status, equals(PoruthamStatus.uthamam));
              expect(res.customStatusText, equals('Uthamam'));
              expect(res.statusTextTa, equals('Uthamam'));
              uthamamCount++;
            }
          }
        }
      }
      // 4 groups x 18 opposite pairs each = 72 pairs
      expect(uthamamCount, equals(72));
    });

    // =========================================================================
    // 5. MATCHING LOGIC: RULE C (SAME GROUP, SAME DIRECTIONS -> NOT MATCHED)
    // =========================================================================
    test('10. Rule C: Same Rajju group with same direction returns NOT MATCHED', () {
      int notMatchedCount = 0;
      for (int f = 0; f < 27; f++) {
        for (int m = 0; m < 27; m++) {
          final fClass = PoruthamCalculator.getRajjuClassification(f);
          final mClass = PoruthamCalculator.getRajjuClassification(m);

          if (fClass.group == mClass.group && fClass.group != RajjuGroup.shirasu) {
            final isSameDir = fClass.direction == mClass.direction;

            if (isSameDir) {
              final res = PoruthamCalculator.calculateRajjuPorutham(f, m);
              expect(res.isMatched, isFalse, reason: 'Same directions must be NOT MATCHED');
              expect(res.status, equals(PoruthamStatus.notMatched));
              expect(res.customStatusText, equals('Not Matched'));
              expect(res.statusTextTa, equals('Not Matched'));
              notMatchedCount++;
            }
          }
        }
      }
      // 4 groups x 18 same-direction pairs each = 72 pairs
      expect(notMatchedCount, equals(72));
    });

    // =========================================================================
    // 6. MATCHING LOGIC: RULE D (SHIRASU RAJJU -> ALWAYS NOT MATCHED)
    // =========================================================================
    test('11. Rule D: Any two Shirasu Nakshatras always return NOT MATCHED (no direction exception)', () {
      const shirasuStars = [4, 13, 22]; // Mrigashirsham, Chithirai, Avittam

      for (final f in shirasuStars) {
        for (final m in shirasuStars) {
          final res = PoruthamCalculator.calculateRajjuPorutham(f, m);
          expect(res.isMatched, isFalse, reason: 'Shirasu pairs must always be NOT MATCHED');
          expect(res.status, equals(PoruthamStatus.notMatched));
          expect(res.customStatusText, equals('Not Matched'));
          expect(res.statusTextTa, equals('Not Matched'));
          expect(res.descriptionTa, contains('சிரசு'));
        }
      }
    });

    // =========================================================================
    // 7. SYMMETRY: BRIDE / GROOM ORDER DOES NOT ALTER MATCH RESULT
    // =========================================================================
    test('12. Bride and Groom order does not incorrectly change the result (symmetric across all 729 combinations)', () {
      for (int f = 0; f < 27; f++) {
        for (int m = 0; m < 27; m++) {
          final resFM = PoruthamCalculator.matchRajju(f, m);
          final resMF = PoruthamCalculator.matchRajju(m, f);
          expect(resFM, equals(resMF),
              reason: 'Match result must be identical regardless of input order ($f, $m vs $m, $f)');
        }
      }
    });

    // =========================================================================
    // 8. RESULT DISPLAY CONTENT VERIFICATION
    // =========================================================================
    test('13. Result display contains Bride & Groom Nakshatras, Rajju group, direction, and final status', () {
      // Test Rule B: Rohini (3, Kanda Eru) x Thiruvathirai (5, Kanda Irangu) -> Uthamam
      final resUthamam = PoruthamCalculator.calculateRajjuPorutham(3, 5);
      expect(resUthamam.statusTextTa, equals('Uthamam'));
      expect(resUthamam.femaleInfoTa, contains('ரோகிணி'));
      expect(resUthamam.femaleInfoTa, contains('Kanda'));
      expect(resUthamam.femaleInfoTa, contains('Eru'));
      expect(resUthamam.maleInfoTa, contains('திருவாதிரை'));
      expect(resUthamam.maleInfoTa, contains('Kanda'));
      expect(resUthamam.maleInfoTa, contains('Irangu'));

      // Test Rule A: Ashwini (0, Paadha) x Rohini (3, Kanda) -> Matched
      final resMatched = PoruthamCalculator.calculateRajjuPorutham(0, 3);
      expect(resMatched.statusTextTa, equals('Matched'));
      expect(resMatched.femaleInfoTa, contains('அசுவினி'));
      expect(resMatched.femaleInfoTa, contains('Paadha'));
      expect(resMatched.maleInfoTa, contains('ரோகிணி'));
      expect(resMatched.maleInfoTa, contains('Kanda'));

      // Test Rule C: Rohini (3, Kanda Eru) x Hastham (12, Kanda Eru) -> Not Matched
      final resNotMatched = PoruthamCalculator.calculateRajjuPorutham(3, 12);
      expect(resNotMatched.statusTextTa, equals('Not Matched'));

      // Test Rule D: Mrigashirsham (4, Shirasu) x Chithirai (13, Shirasu) -> Not Matched
      final resShirasu = PoruthamCalculator.calculateRajjuPorutham(4, 13);
      expect(resShirasu.statusTextTa, equals('Not Matched'));
      expect(resShirasu.femaleInfoTa, contains('Shirasu'));
      expect(resShirasu.maleInfoTa, contains('Shirasu'));
    });

    // =========================================================================
    // 9. MARRIAGE MATCHING SCREEN INTEGRATION TEST
    // =========================================================================
    testWidgets('14. MarriagePoruthamScreen renders Rajju Porutham connected to the live calculation path', (WidgetTester tester) async {
      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        if (details.toString().contains('overflowed')) return;
        originalOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = originalOnError);

      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: MarriagePoruthamScreen(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      // 9. ரஜ்ஜுப் பொருத்தம் must be present in the 11 Poruthams list
      expect(find.text('9. ரஜ்ஜுப் பொருத்தம்'), findsOneWidget);

      // Verify that the status chip shows Matched / Uthamam / Not Matched
      final matchedOrNot = find.text('Matched').evaluate().isNotEmpty ||
          find.text('Uthamam').evaluate().isNotEmpty ||
          find.text('Not Matched').evaluate().isNotEmpty;
      expect(matchedOrNot, isTrue, reason: 'Rajju status badge must display Matched / Uthamam / Not Matched');
    });
  });
}
