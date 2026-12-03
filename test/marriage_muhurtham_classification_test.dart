import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/modules/professional_muhurtha/professional_muhurtha.dart';

void main() {
  group('Marriage Muhurtham Date Classification & Regression Tests', () {
    final engine = ProfessionalMuhurthaEngine();
    const chennai = GeoLocation(
      name: 'Chennai',
      latitude: 13.0827,
      longitude: 80.2707,
      timeZone: 5.5,
    );

    test('1. 06-12-2026 under Wedding category passes L1/L2 and produces valid window', () {
      final res = engine.calculate(
        date: DateTime(2026, 12, 6),
        location: chennai,
        category: MuhurthaCategory.marriage,
      );

      expect(res.tamilMonth, equals('கார்த்திகை'));
      expect(res.level1Day.vaaram.weekdayNumber, equals(7)); // Sunday
      expect(res.level1Day.vaaram.isSuitable, isTrue);
      expect(res.level1Day.tithi.singleTithiNumber, equals(13)); // Trayodashi
      expect(res.level1Day.tithi.isSuitable, isTrue);
      expect(res.level1Day.nakshatra.nakshatraIndex, equals(14)); // Swati
      expect(res.level1Day.nakshatra.isSuitable, isTrue);
      expect(res.level1Day.yoga.isSuitable, isTrue); // Siddha Yoga until 01:38 PM
      expect(res.level1Day.karana.isSuitable, isTrue); // Karaja
      expect(res.level1Day.isLevel1Passed, isTrue);
      expect(res.level2Avoidance.isLevel2Passed, isTrue);
      expect(res.isGeneralDaySuitable, isTrue);
      expect(res.validWindows.isNotEmpty, isTrue);
      expect(res.validWindows.first.lagnaName, contains('மீனம்'));
    });

    test('2. 13-12-2026 under Wedding category passes L1/L2 and produces valid window', () {
      final res = engine.calculate(
        date: DateTime(2026, 12, 13),
        location: chennai,
        category: MuhurthaCategory.marriage,
      );

      expect(res.tamilMonth, equals('கார்த்திகை'));
      expect(res.level1Day.vaaram.isValarpiraiSunday, isTrue);
      expect(res.level1Day.tithi.singleTithiNumber, equals(4)); // Shukla Chaturthi
      expect(res.level1Day.tithi.isSuitable, isTrue);
      expect(res.level1Day.nakshatra.nakshatraIndex, equals(21)); // Shravana (Tiruvonam)
      expect(res.level1Day.nakshatra.isSuitable, isTrue);
      expect(res.level1Day.yoga.primaryYoga, equals(SubhaNamaYogaType.amirtha));
      expect(res.level1Day.yoga.isSuitable, isTrue);
      expect(res.level1Day.karana.isSuitable, isTrue);
      expect(res.level1Day.isLevel1Passed, isTrue);
      expect(res.level2Avoidance.isLevel2Passed, isTrue);
      expect(res.isGeneralDaySuitable, isTrue);
      expect(res.validWindows.isNotEmpty, isTrue);
      expect(res.validWindows.first.lagnaName, contains('மீனம்'));
    });

    test('3. General Subha Karyam preserves existing strict Vishti & Extended preset rules', () {
      final gen13 = engine.calculate(
        date: DateTime(2026, 12, 13),
        location: chennai,
        category: MuhurthaCategory.generalSubha,
        rules: SubhaMuhurthamRules.extended(),
      );
      expect(gen13.level1Day.karana.isSuitable, isFalse);
      expect(gen13.isGeneralDaySuitable, isFalse);

      final gen06Ext = engine.calculate(
        date: DateTime(2026, 12, 6),
        location: chennai,
        category: MuhurthaCategory.generalSubha,
        rules: SubhaMuhurthamRules.extended(),
      );
      expect(gen06Ext.level1Day.nakshatra.isSuitable, isFalse);

      // Under generalSubha with SubhaMuhurthamRules.marriage() (used by default tab in UI),
      // both 06-12-2026 and 13-12-2026 pass L1/L2 and produce valid windows.
      for (final d in [DateTime(2026, 12, 6), DateTime(2026, 12, 13)]) {
        final genMar = engine.calculate(
          date: d,
          location: chennai,
          category: MuhurthaCategory.generalSubha,
          rules: SubhaMuhurthamRules.marriage(),
        );
        expect(genMar.isGeneralDaySuitable, isTrue);
        expect(genMar.validWindows.isNotEmpty, isTrue);
      }
    });

    test('4. Dynamic multi-year evaluation (2025-2028) & avoided months still rejected', () {
      // Avoided Tamil month Margazhi (e.g. Dec 21, 2026 & Dec 21, 2027) must still be rejected in Wedding
      for (final year in [2025, 2026, 2027, 2028]) {
        final margazhiDate = DateTime(year, 12, 21);
        final res = engine.calculate(
          date: margazhiDate,
          location: chennai,
          category: MuhurthaCategory.marriage,
        );
        expect(res.level2Avoidance.monthCheck.isSuitable, isFalse,
            reason: 'Margazhi in $year must remain avoided');
        expect(res.isGeneralDaySuitable, isFalse);
      }

      // Dynamic search across Vaikasi/Aani 2027 & 2028 finds valid Wedding Muhurtham dates dynamically
      for (final year in [2027, 2028]) {
        final results = engine.searchDateRange(
          startDate: DateTime(year, 5, 15),
          endDate: DateTime(year, 6, 15),
          location: chennai,
          category: MuhurthaCategory.marriage,
          onlySuitable: true,
        );
        expect(results.isNotEmpty, isTrue,
            reason: 'Expected dynamic Wedding Muhurtham dates in Vaikasi $year');
      }
    });

    testWidgets('5. ProfessionalMuhurthaPage switches to Wedding rules when Wedding category is selected',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: ProfessionalMuhurthaPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      // Tap Wedding category chip
      await tester.tap(find.text('திருமணம் (Wedding)'));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('திருமண முகூர்த்த விதிமுறை (Wedding Rules)'), findsOneWidget);
    });
  });
}
