import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/kp_method_4/engine/kp4_engine.dart';
import 'package:astrocall/kp_method_4/kp/kp_ruling_planets_model.dart';
import 'package:astrocall/kp_method_4/kp/kp_ruling_planets_screen.dart';
import 'package:astrocall/kp_method_4/models/kp4_models.dart';
import 'package:astrocall/kp_method_4/ui/kp_method_4_page.dart';

void main() {
  group('KP Method 4 - Ruling Planets Integration Tests', () {
    final birth1 = Kp4BirthData.defaultProfile(); // 15-08-1995 01:25 PM, Erode
    final birth2 = Kp4BirthData(
      dateTime: DateTime(1990, 5, 10, 6, 15),
      time: '06:15 AM',
      place: 'Chennai, Tamil Nadu',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
    );

    final transitCoimbatore = Kp4BirthData(
      dateTime: DateTime(2026, 12, 1, 19, 30),
      time: '07:30 PM',
      place: 'Coimbatore',
      latitude: 11.0168,
      longitude: 76.9558,
      timezone: 5.5,
    );

    test('1. Existing Kp4Engine results match KPRulingPlanetsCalculator Star/Sub/SubSub lords', () {
      final birthRes = Kp4Engine.calculate(birth1);
      final transitRes = Kp4Engine.calculate(transitCoimbatore);

      final calculator = KPRulingPlanetsCalculator();
      final rpResult = calculator.calculate(
        queryTime: transitCoimbatore.dateTime,
        place: transitCoimbatore.place,
        transitLagnaLongitude: transitRes.ascendantDegree,
        transitMoonLongitude: transitRes.getPlanet('Moon').longitude,
        birthLagnaLongitude: birthRes.ascendantDegree,
        birthMoonLongitude: birthRes.getPlanet('Moon').longitude,
      );

      // Verify Transit Lagna matches Kp4Engine Cusp 1
      final transitCusp1 = transitRes.cuspPositions.first;
      expect(rpResult.transitLagna.starLord, equals(transitCusp1.starLordTa));
      expect(rpResult.transitLagna.subLord, equals(transitCusp1.subLordTa));
      expect(rpResult.transitLagna.subSubLord, equals(transitCusp1.subSubLordTa));
      expect(rpResult.transitLagna.pada, equals(transitCusp1.pada));

      // Verify Transit Moon matches Kp4Engine Moon
      final transitMoon = transitRes.getPlanet('Moon');
      expect(rpResult.transitMoon.starLord, equals(transitMoon.starLordTa));
      expect(rpResult.transitMoon.subLord, equals(transitMoon.subLordTa));
      expect(rpResult.transitMoon.subSubLord, equals(transitMoon.subSubLordTa));
      expect(rpResult.transitMoon.pada, equals(transitMoon.pada));

      // Verify Birth Lagna & Birth Moon match Kp4Engine
      final birthCusp1 = birthRes.cuspPositions.first;
      final birthMoon = birthRes.getPlanet('Moon');
      expect(rpResult.birthLagna.starLord, equals(birthCusp1.starLordTa));
      expect(rpResult.birthLagna.subLord, equals(birthCusp1.subLordTa));
      expect(rpResult.birthMoon.starLord, equals(birthMoon.starLordTa));
      expect(rpResult.birthMoon.subLord, equals(birthMoon.subLordTa));
    });

    test('2. Comparison tables and duplicate-free combined Ruling Planets list', () {
      final birthRes = Kp4Engine.calculate(birth2);
      final transitRes = Kp4Engine.calculate(transitCoimbatore);

      final rpResult = KPRulingPlanetsCalculator().calculate(
        queryTime: transitCoimbatore.dateTime,
        place: transitCoimbatore.place,
        transitLagnaLongitude: transitRes.ascendantDegree,
        transitMoonLongitude: transitRes.getPlanet('Moon').longitude,
        birthLagnaLongitude: birthRes.ascendantDegree,
        birthMoonLongitude: birthRes.getPlanet('Moon').longitude,
      );

      // Comparison 1: Transit Moon vs Birth Lagna
      expect(rpResult.moonVsBirthLagna.first, equals(rpResult.transitMoon));
      expect(rpResult.moonVsBirthLagna.second, equals(rpResult.birthLagna));

      // Comparison 2: Transit Lagna vs Birth Moon
      expect(rpResult.lagnaVsBirthMoon.first, equals(rpResult.transitLagna));
      expect(rpResult.lagnaVsBirthMoon.second, equals(rpResult.birthMoon));

      // Combined ruling planets deduplicated from the 5+5 lords
      final allTen = [
        rpResult.transitLagna.rasiLord,
        rpResult.transitLagna.starLord,
        rpResult.transitLagna.subLord,
        rpResult.transitLagna.subSubLord,
        rpResult.transitLagna.subSubSubLord,
        rpResult.transitMoon.rasiLord,
        rpResult.transitMoon.starLord,
        rpResult.transitMoon.subLord,
        rpResult.transitMoon.subSubLord,
        rpResult.transitMoon.subSubSubLord,
      ];
      final expectedUnique = <String>[];
      for (final p in allTen) {
        if (!expectedUnique.contains(p)) expectedUnique.add(p);
      }
      expect(rpResult.combinedRulingPlanets, equals(expectedUnique));
      expect(rpResult.combinedRulingPlanets.toSet().length, equals(rpResult.combinedRulingPlanets.length));
    });

    test('3. All 9 planetary lord names in Tamil are valid and represented in Vimshottari order', () {
      expect(
        KPRulingPlanetsCalculator.planetOrder,
        equals(['கேது', 'சுக்கிரன்', 'சூரியன்', 'சந்திரன்', 'செவ்வாய்', 'ராகு', 'குரு', 'சனி', 'புதன்']),
      );
      expect(KPRulingPlanetsCalculator.planetOrder.length, equals(9));
    });

    testWidgets('4. KPMethod4Page opens KPRulingPlanetsScreen via KP ஆளும் கிரகங்கள் button', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: KPMethod4Page(initialBirthData: birth1),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final btn = find.text('KP ஆளும் கிரகங்கள்');
      expect(btn, findsOneWidget);

      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(find.byType(KPRulingPlanetsScreen), findsOneWidget);
      expect(find.text('1. கோச்சார லக்ன நிலை'), findsOneWidget);
      expect(find.text('2. கோச்சார சந்திரன் நிலை'), findsOneWidget);
      expect(find.text('3. கோச்சார சந்திரன் / பிறந்த நேர லக்னம்'), findsOneWidget);
      expect(find.text('4. கோச்சார லக்னம் / பிறந்த நேர சந்திரன்'), findsOneWidget);
      expect(find.text('இறுதி ஆளும் கிரகங்கள்'), findsOneWidget);
    });
  });
}
