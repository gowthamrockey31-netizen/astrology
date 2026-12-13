import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:astrocall/controllers/tamil_calendar_controller.dart';
import 'package:astrocall/models/tamil_calendar_models.dart';
import 'package:astrocall/screens/daily_calendar/daily_calendar_screen.dart';
import 'package:astrocall/screens/tamil_month_calendar/tamil_month_calendar_screen.dart';
import 'package:astrocall/services/daily_calendar_engine.dart';
import 'package:astrocall/services/panchanga_provider.dart';
import 'package:astrocall/widgets/calendar/tamil_calendar_day_cell.dart';
import 'package:astrocall/widgets/calendar/tamil_month_calendar_view.dart';
import 'package:astrocall/widgets/calendar/tamil_day_detail_sheet.dart';

void main() {
  group('Tamil Monthly Calendar Start Position & Day 1 Alignment Tests', () {
    const provider = AstronomicalPanchangaProvider();
    const location = PanchangaLocation(
      city: 'Chennai',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
    );

    test('1. Start Position: Tamil Monthly Calendar starts strictly from Tamil Month Day 1', () {
      // Test Aadi (Month Index 3, July-August 2026)
      final aadiController = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 7, 20), // Aadi
      );

      expect(aadiController.focusedTamilMonthName, equals('ஆடி'));
      final aadiGrid = aadiController.getMonthGridDays();

      // July 17, 2026 is Friday (index 5 in Sunday-first ஞா..ச)
      // Cells 0..4 are empty (null) to maintain exact weekday alignment
      for (int i = 0; i < 5; i++) {
        expect(aadiGrid[i], isNull);
      }
      // Cell 5 is Aadi Day 1
      expect(aadiGrid[5], isNotNull);
      expect(aadiGrid[5]!.tamilDay, equals(1));
      expect(aadiGrid[5]!.tamilMonth, equals('ஆடி'));
      expect(aadiGrid[5]!.date, equals(DateTime(2026, 7, 17)));
      expect(aadiGrid[5]!.weekdayTa, equals('வெள்ளி'));

      // Test Aavani (Month Index 4, August-September 2026)
      final aavaniController = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 8, 20), // Aavani
      );

      expect(aavaniController.focusedTamilMonthName, equals('ஆவணி'));
      final aavaniGrid = aavaniController.getMonthGridDays();

      // August 18, 2026 is Tuesday (index 2 in Sunday-first ஞா..ச)
      // Cells 0..1 are empty (null)
      expect(aavaniGrid[0], isNull);
      expect(aavaniGrid[1], isNull);
      // Cell 2 is Aavani Day 1
      expect(aavaniGrid[2], isNotNull);
      expect(aavaniGrid[2]!.tamilDay, equals(1));
      expect(aavaniGrid[2]!.tamilMonth, equals('ஆவணி'));
      expect(aavaniGrid[2]!.date, equals(DateTime(2026, 8, 18)));
      expect(aavaniGrid[2]!.weekdayTa, equals('செவ்வாய்'));
    });

    test('2. Month Navigation: Next and Previous step through Tamil Months starting at Day 1', () {
      final controller = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 7, 20), // Aadi
      );

      expect(controller.focusedTamilMonthName, equals('ஆடி'));

      // Next Month -> Aavani
      controller.nextMonth();
      expect(controller.focusedTamilMonthName, equals('ஆவணி'));
      final nextGrid = controller.getMonthGridDays();
      final aavaniDay1 = nextGrid.firstWhere((d) => d != null && d.tamilDay == 1);
      expect(aavaniDay1, isNotNull);
      expect(aavaniDay1!.tamilMonth, equals('ஆவணி'));
      expect(aavaniDay1.date, equals(DateTime(2026, 8, 18)));

      // Next Month -> Purattasi
      controller.nextMonth();
      expect(controller.focusedTamilMonthName, equals('புரட்டாசி'));
      final purattasiGrid = controller.getMonthGridDays();
      final purattasiDay1 = purattasiGrid.firstWhere((d) => d != null && d.tamilDay == 1);
      expect(purattasiDay1!.date, equals(DateTime(2026, 9, 18)));
      expect(purattasiDay1.tamilDay, equals(1));
      expect(purattasiDay1.weekdayTa, equals('வெள்ளி'));

      // Previous Month -> back to Aavani
      controller.previousMonth();
      expect(controller.focusedTamilMonthName, equals('ஆவணி'));

      // Previous Month -> back to Aadi
      controller.previousMonth();
      expect(controller.focusedTamilMonthName, equals('ஆடி'));

      // Today Button
      controller.goToToday();
      final todayTamil = provider.getTamilDate(DateTime.now(), location: location);
      expect(controller.focusedTamilMonthName, equals(todayTamil.tamilMonth));
    });

    test('3. Verification of all 12 Tamil Solar Month Start Dates, Day Counts and Ingresses', () {
      final expectedMonthData = [
        {'name': 'சித்திரை', 'days': 31, 'start': DateTime(2026, 4, 14), 'end': DateTime(2026, 5, 14)},
        {'name': 'வைகாசி', 'days': 31, 'start': DateTime(2026, 5, 15), 'end': DateTime(2026, 6, 14)},
        {'name': 'ஆனி', 'days': 32, 'start': DateTime(2026, 6, 15), 'end': DateTime(2026, 7, 16)},
        {'name': 'ஆடி', 'days': 32, 'start': DateTime(2026, 7, 17), 'end': DateTime(2026, 8, 17)},
        {'name': 'ஆவணி', 'days': 31, 'start': DateTime(2026, 8, 18), 'end': DateTime(2026, 9, 17)},
        {'name': 'புரட்டாசி', 'days': 30, 'start': DateTime(2026, 9, 18), 'end': DateTime(2026, 10, 17)},
        {'name': 'ஐப்பசி', 'days': 30, 'start': DateTime(2026, 10, 18), 'end': DateTime(2026, 11, 16)},
        {'name': 'கார்த்திகை', 'days': 29, 'start': DateTime(2026, 11, 17), 'end': DateTime(2026, 12, 15)},
        {'name': 'மார்கழி', 'days': 30, 'start': DateTime(2026, 12, 16), 'end': DateTime(2027, 1, 14)},
        {'name': 'தை', 'days': 29, 'start': DateTime(2027, 1, 15), 'end': DateTime(2027, 2, 12)},
        {'name': 'மாசி', 'days': 30, 'start': DateTime(2027, 2, 13), 'end': DateTime(2027, 3, 14)},
        {'name': 'பங்குனி', 'days': 30, 'start': DateTime(2027, 3, 15), 'end': DateTime(2027, 4, 13)},
      ];

      for (int i = 0; i < 12; i++) {
        final expected = expectedMonthData[i];
        final monthData = provider.getTamilMonthData(
          tamilYear: 2026,
          tamilMonthIndex: i,
          location: location,
        );

        expect(monthData.tamilMonth, equals(expected['name']));
        expect(monthData.startDate, equals(expected['start']));
        expect(monthData.endDate, equals(expected['end']));
        expect(monthData.days.length, equals(expected['days']),
            reason: 'Month ${expected['name']} must have exactly ${expected['days']} days');

        // Check start day
        final firstDay = monthData.days.first;
        expect(firstDay.tamilDay, equals(1));
        expect(firstDay.date, equals(expected['start']));
        expect(firstDay.tamilMonth, equals(expected['name']));

        // Check end day
        final lastDay = monthData.days.last;
        expect(lastDay.tamilDay, equals(expected['days']));
        expect(lastDay.date, equals(expected['end']));
        expect(lastDay.tamilMonth, equals(expected['name']));
      }

      // Explicit verification of transitions:
      // 1. Panguni -> Chithirai
      final panguniLast = provider.calculateSync(date: DateTime(2026, 4, 13), location: location);
      expect(panguniLast.tamilMonth, equals('பங்குனி'));
      expect(panguniLast.tamilDay, equals(30));
      final chithiraiFirst = provider.calculateSync(date: DateTime(2026, 4, 14), location: location);
      expect(chithiraiFirst.tamilMonth, equals('சித்திரை'));
      expect(chithiraiFirst.tamilDay, equals(1));

      // 2. Chithirai -> Vaikasi
      final chithiraiLast = provider.calculateSync(date: DateTime(2026, 5, 14), location: location);
      expect(chithiraiLast.tamilMonth, equals('சித்திரை'));
      expect(chithiraiLast.tamilDay, equals(31));
      final vaikasiFirst = provider.calculateSync(date: DateTime(2026, 5, 15), location: location);
      expect(vaikasiFirst.tamilMonth, equals('வைகாசி'));
      expect(vaikasiFirst.tamilDay, equals(1));

      // 3. Aani -> Aadi -> Aavani -> Purattasi
      final aaniLast = provider.calculateSync(date: DateTime(2026, 7, 16), location: location);
      expect(aaniLast.tamilMonth, equals('ஆனி'));
      expect(aaniLast.tamilDay, equals(32));
      final aadiFirst = provider.calculateSync(date: DateTime(2026, 7, 17), location: location);
      expect(aadiFirst.tamilMonth, equals('ஆடி'));
      expect(aadiFirst.tamilDay, equals(1));
      final aadiLast = provider.calculateSync(date: DateTime(2026, 8, 17), location: location);
      expect(aadiLast.tamilMonth, equals('ஆடி'));
      expect(aadiLast.tamilDay, equals(32));
      final aavaniFirst = provider.calculateSync(date: DateTime(2026, 8, 18), location: location);
      expect(aavaniFirst.tamilMonth, equals('ஆவணி'));
      expect(aavaniFirst.tamilDay, equals(1));

      // 4. Margazhi -> Thai -> Maasi -> Panguni
      final margazhiLast = provider.calculateSync(date: DateTime(2027, 1, 14), location: location);
      expect(margazhiLast.tamilMonth, equals('மார்கழி'));
      expect(margazhiLast.tamilDay, equals(30));
      final thaiFirst = provider.calculateSync(date: DateTime(2027, 1, 15), location: location);
      expect(thaiFirst.tamilMonth, equals('தை'));
      expect(thaiFirst.tamilDay, equals(1));

      // Purattasi specific days verification:
      final sep17 = provider.calculateSync(date: DateTime(2026, 9, 17), location: location);
      expect(sep17.tamilMonth, equals('ஆவணி'));
      expect(sep17.tamilDay, equals(31));

      final sep18 = provider.calculateSync(date: DateTime(2026, 9, 18), location: location);
      expect(sep18.tamilMonth, equals('புரட்டாசி'));
      expect(sep18.tamilDay, equals(1));
      expect(sep18.weekdayTa, equals('வெள்ளி'));

      final sep19 = provider.calculateSync(date: DateTime(2026, 9, 19), location: location);
      expect(sep19.tamilMonth, equals('புரட்டாசி'));
      expect(sep19.tamilDay, equals(2));
      expect(sep19.weekdayTa, equals('சனி'));
    });

    test('4. Existing Panchanga Details & Festivals remain intact', () {
      final aug15 = provider.calculateSync(date: DateTime(2026, 8, 15), location: location);
      expect(aug15.tamilMonth, equals('ஆடி'));
      expect(aug15.tamilDay, equals(30));
      expect(aug15.thithi.isNotEmpty, isTrue);
      expect(aug15.nakshatra.isNotEmpty, isTrue);
      expect(aug15.governmentHoliday, isNotNull);
      expect(aug15.governmentHoliday!.nameTa, contains('சுதந்திர தினம்'));
    });

    test('5. Gregorian Month Mode: Aligns with Uniform Tamil Calendar Dates', () {
      final gregController = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 8, 1), // August 2026
      );
      gregController.setDisplayMode(CalendarDisplayMode.gregorianMonth);

      expect(gregController.focusedGregorianMonthNameTa, equals('ஆகஸ்ட்'));
      expect(gregController.focusedGregorianYear, equals(2026));

      final augGrid = gregController.getMonthGridDays();

      // Aug 1, 2026 is Saturday (Index 6 in Sunday-first ஞா..ச)
      // Leading cells 0..5 are null
      for (int i = 0; i < 6; i++) {
        expect(augGrid[i], isNull);
      }
      // Cell 6 is Aug 1 (Aadi 16)
      expect(augGrid[6], isNotNull);
      expect(augGrid[6]!.date, equals(DateTime(2026, 8, 1)));
      expect(augGrid[6]!.tamilMonth, equals('ஆடி'));
      expect(augGrid[6]!.tamilDay, equals(16));

      // Aug 18 is Tuesday (Aavani 1)
      final aug18 = augGrid.firstWhere((d) => d != null && d.date == DateTime(2026, 8, 18));
      expect(aug18, isNotNull);
      expect(aug18!.tamilMonth, equals('ஆவணி'));
      expect(aug18.tamilDay, equals(1));
      expect(aug18.weekdayTa, equals('செவ்வாய்'));

      // Test Jan 2026 (Thai Pongal on Jan 15)
      gregController.selectDate(DateTime(2026, 1, 1));
      final janGrid = gregController.getMonthGridDays();

      // Jan 1, 2026 is Thursday (Index 4 in Sunday-first ஞா..ச)
      for (int i = 0; i < 4; i++) {
        expect(janGrid[i], isNull);
      }
      expect(janGrid[4]!.date, equals(DateTime(2026, 1, 1)));
      expect(janGrid[4]!.tamilMonth, equals('மார்கழி'));
      expect(janGrid[4]!.tamilDay, equals(17));

      // Jan 15 is Thai 1 (Thursday, Pongal)
      final jan15 = janGrid.firstWhere((d) => d != null && d.date == DateTime(2026, 1, 15));
      expect(jan15!.tamilMonth, equals('தை'));
      expect(jan15.tamilDay, equals(1));
      expect(jan15.weekdayTa, equals('வியாழன்'));
    });

    testWidgets('6. Responsive Layout: Calendar adapts dynamically to various screen heights without overflow', (tester) async {
      final controller = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 9, 20), // Purattasi
      );

      // Test across multiple device screen dimensions
      final testSizes = [
        const Size(360, 640),  // Compact Android
        const Size(392, 872),  // Modern Tall Android (as in screenshot)
        const Size(412, 915),  // Large Android flagship
        const Size(800, 1280), // Tablet
        const Size(844, 390),  // Landscape
      ];

      for (final size in testSizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  child: TamilMonthCalendarView(controller: controller),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TamilMonthCalendarView), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    });

    testWidgets('7. Monthly Calendar: Durmuhurtham, Varjyam, and Amrita Kalam are completely absent from display', (tester) async {
      final dayData = provider.calculateSync(
        date: DateTime(2026, 9, 20),
        location: location,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TamilDayDetailSheet(dayData: dayData),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify that all 3 requested items are completely absent
      expect(find.text('துர்முஹூர்த்தம்'), findsNothing, reason: 'Durmuhurtham must not be displayed in Monthly Calendar');
      expect(find.text('வர்ஜ்யம்'), findsNothing, reason: 'Varjyam must not be displayed in Monthly Calendar');
      expect(find.text('அமிர்த காலம்'), findsNothing, reason: 'Amrita Kalam must not be displayed in Monthly Calendar');
    });

    testWidgets('8. Monthly Calendar: Emakandam, Rahu Kalam, Kuligai, Sunrise, Sunset, and other timings remain fully preserved', (tester) async {
      final dayData = provider.calculateSync(
        date: DateTime(2026, 9, 20),
        location: location,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TamilDayDetailSheet(dayData: dayData),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify essential preserved timings
      expect(find.text('சூரிய உதயம்'), findsOneWidget);
      expect(find.text('சூரிய அஸ்தமனம்'), findsOneWidget);
      expect(find.text('ராகு காலம்'), findsOneWidget);
      expect(find.text('குளிகை காலம்'), findsOneWidget);
      expect(find.text('எமகண்டம்'), findsOneWidget);
      expect(find.text('அபிஜித் முகூர்த்தம்'), findsOneWidget);

      // Verify core Panchanga details remain visible
      expect(find.text('நோக்கு நாள் & பிற விவரங்கள்'), findsOneWidget);
      expect(find.text('சந்திராஷ்டம ராசி'), findsOneWidget);
      expect(find.text('சூலம் திசை'), findsOneWidget);
      expect(find.text('பரிகாரம்'), findsOneWidget);
    });

    test('9. Uniform day counts and month transitions in Monthly & Daily Calendar (including Karthigai 29d, Aadi 32d, Margazhi 30d, Thai 29d)', () {
      // Monthly Calendar: Aadi 2026 (32 days: Jul 17 - Aug 17)
      final aadiCtrl = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 8, 1),
      );
      final aadiDays = aadiCtrl.getMonthGridDays().where((d) => d != null).map((d) => d!).toList();
      expect(aadiDays.length, equals(32));
      expect(aadiDays.first.date, equals(DateTime(2026, 7, 17)));
      expect(aadiDays.last.date, equals(DateTime(2026, 8, 17)));
      expect(aadiDays.last.tamilDay, equals(32));

      // Monthly Calendar: Avani 2026 (31 days: Aug 18 - Sep 17)
      final avaniCtrl = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 8, 20),
      );
      final avaniDays = avaniCtrl.getMonthGridDays().where((d) => d != null).map((d) => d!).toList();
      expect(avaniDays.length, equals(31));
      expect(avaniDays.first.tamilMonth, equals('ஆவணி'));
      expect(avaniDays.first.tamilDay, equals(1));
      expect(avaniDays.first.date, equals(DateTime(2026, 8, 18)));
      expect(avaniDays.last.tamilMonth, equals('ஆவணி'));
      expect(avaniDays.last.tamilDay, equals(31));
      expect(avaniDays.last.date, equals(DateTime(2026, 9, 17)));
      expect(avaniDays.map((d) => d.date).toSet().length, equals(31));

      // Monthly Calendar: Purattasi 2026 (30 days: Sep 18 - Oct 17)
      final purattasiCtrl = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 9, 18),
      );
      final purattasiDays = purattasiCtrl.getMonthGridDays().where((d) => d != null).map((d) => d!).toList();
      expect(purattasiDays.length, equals(30));
      expect(purattasiDays.first.tamilMonth, equals('புரட்டாசி'));
      expect(purattasiDays.first.tamilDay, equals(1));
      expect(purattasiDays.first.date, equals(DateTime(2026, 9, 18)));
      expect(purattasiDays.last.date, equals(DateTime(2026, 10, 17)));

      // Monthly Calendar: Karthigai 2026 (29 days: Nov 17 - Dec 15)
      final karthigaiCtrl = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 11, 20),
      );
      final karthigaiDays = karthigaiCtrl.getMonthGridDays().where((d) => d != null).map((d) => d!).toList();
      expect(karthigaiDays.length, equals(29));
      expect(karthigaiDays.first.tamilMonth, equals('கார்த்திகை'));
      expect(karthigaiDays.first.tamilDay, equals(1));
      expect(karthigaiDays.first.date, equals(DateTime(2026, 11, 17)));
      expect(karthigaiDays.last.tamilMonth, equals('கார்த்திகை'));
      expect(karthigaiDays.last.tamilDay, equals(29));
      expect(karthigaiDays.last.date, equals(DateTime(2026, 12, 15)));
      expect(karthigaiDays.map((d) => d.date).toSet().length, equals(29));

      // Daily Calendar / Provider transitions (no missing or duplicate dates)
      final nov16 = provider.getTamilDate(DateTime(2026, 11, 16), location: location);
      final nov17 = provider.getTamilDate(DateTime(2026, 11, 17), location: location);
      final dec15 = provider.getTamilDate(DateTime(2026, 12, 15), location: location);
      final dec16 = provider.getTamilDate(DateTime(2026, 12, 16), location: location);
      final jan14 = provider.getTamilDate(DateTime(2027, 1, 14), location: location);
      final jan15 = provider.getTamilDate(DateTime(2027, 1, 15), location: location);
      final feb12 = provider.getTamilDate(DateTime(2027, 2, 12), location: location);
      final feb13 = provider.getTamilDate(DateTime(2027, 2, 13), location: location);
      expect(nov16.tamilMonth, equals('ஐப்பசி'));
      expect(nov16.tamilDay, equals(30));
      expect(nov17.tamilMonth, equals('கார்த்திகை'));
      expect(nov17.tamilDay, equals(1));
      expect(dec15.tamilMonth, equals('கார்த்திகை'));
      expect(dec15.tamilDay, equals(29));
      expect(dec16.tamilMonth, equals('மார்கழி'));
      expect(dec16.tamilDay, equals(1));
      expect(jan14.tamilMonth, equals('மார்கழி'));
      expect(jan14.tamilDay, equals(30));
      expect(jan15.tamilMonth, equals('தை'));
      expect(jan15.tamilDay, equals(1));
      expect(feb12.tamilMonth, equals('தை'));
      expect(feb12.tamilDay, equals(29));
      expect(feb13.tamilMonth, equals('மாசி'));
      expect(feb13.tamilDay, equals(1));
    });

    test('10. All 12 Tamil Months across Non-Leap (2026) and Leap (2027/2028) Years match Reference & Daily Calendar', () {
      const nonLeapExpected = [
        ('சித்திரை', 31, 4, 14, 5, 14),
        ('வைகாசி', 31, 5, 15, 6, 14),
        ('ஆனி', 32, 6, 15, 7, 16),
        ('ஆடி', 32, 7, 17, 8, 17),
        ('ஆவணி', 31, 8, 18, 9, 17),
        ('புரட்டாசி', 30, 9, 18, 10, 17),
        ('ஐப்பசி', 30, 10, 18, 11, 16),
        ('கார்த்திகை', 29, 11, 17, 12, 15),
        ('மார்கழி', 30, 12, 16, 1, 14),
        ('தை', 29, 1, 15, 2, 12),
        ('மாசி', 30, 2, 13, 3, 14),
        ('பங்குனி', 30, 3, 15, 4, 13),
      ];

      final sharedCtrl = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 4, 14),
      );

      for (final tamilYear in [2025, 2026, 2027]) {
        final isLeapYearForMaasi = DateTime(tamilYear + 1, 2, 29).month == 2;
        final seenDates = <DateTime>{};

        for (int m = 0; m < 12; m++) {
          final (name, baseCount, sM, sD, eM, eD) = nonLeapExpected[m];
          final daysCount = (m == 10 && isLeapYearForMaasi) ? 31 : baseCount;
          final startYear = m < 9 ? tamilYear : tamilYear + 1;
          final endYear = m < 8 ? tamilYear : tamilYear + 1;
          final expectedStart = DateTime(startYear, sM, sD);
          final expectedEnd = DateTime(endYear, eM, eD);

          final start = provider.calculateTamilMonthStartDate(
            year: tamilYear,
            monthIndex: m,
            location: location,
          );
          final end = provider.calculateTamilMonthEndDate(
            year: tamilYear,
            monthIndex: m,
            location: location,
          );
          expect(start, equals(expectedStart));
          expect(end, equals(expectedEnd));

          // Verify Monthly Calendar full month data generation for all 12 months of 2026 & leap Maasi (2027)
          if (tamilYear == 2026 || (tamilYear == 2027 && m == 10)) {
            final monthData = provider.getTamilMonthData(
              tamilYear: tamilYear,
              tamilMonthIndex: m,
              location: location,
            );
            expect(monthData.tamilMonth, equals(name));
            expect(monthData.startDate, equals(expectedStart));
            expect(monthData.endDate, equals(expectedEnd));
            expect(monthData.days.length, equals(daysCount),
                reason: '$name in Tamil year $tamilYear day count mismatch');
            expect(monthData.days.first.tamilDay, equals(1));
            expect(monthData.days.last.tamilDay, equals(daysCount));
          }

          // Verify consecutive days, exact counts, no duplicates, Monthly vs Daily Calendar parity
          for (int idx = 0; idx < daysCount; idx++) {
            final cur = DateTime(expectedStart.year, expectedStart.month, expectedStart.day + idx);
            expect(seenDates.add(cur), isTrue, reason: 'Duplicate date $cur');
            expect(cur.isAfter(expectedEnd), isFalse, reason: '$cur exceeded $expectedEnd');

            final dailyProvider = provider.getTamilDate(cur, location: location);
            expect(dailyProvider.tamilMonth, equals(name));
            expect(dailyProvider.tamilDay, equals(idx + 1));

            if (idx == 0 || idx == daysCount - 1) {
              final dailyEngine = DailyCalendarEngine.calculateTamilDate(cur);
              expect(dailyEngine.month, equals(name));
              expect(dailyEngine.day, equals(idx + 1));
            }
          }
          expect(DateTime(expectedStart.year, expectedStart.month, expectedStart.day + daysCount - 1), equals(expectedEnd));

          // Previous/next day transition checks on TamilCalendarController across all 12 boundaries of 2026
          if (tamilYear == 2026) {
            sharedCtrl.selectDate(expectedEnd);
            expect(sharedCtrl.selectedCalendarDay.tamilMonth, equals(name));
            expect(sharedCtrl.selectedCalendarDay.tamilDay, equals(daysCount));
            sharedCtrl.changeDay(1);
            expect(sharedCtrl.selectedDate, equals(DateTime(expectedEnd.year, expectedEnd.month, expectedEnd.day + 1)));
            expect(sharedCtrl.selectedCalendarDay.tamilDay, equals(1));
            sharedCtrl.changeDay(-1);
            expect(sharedCtrl.selectedDate, equals(expectedEnd));
            expect(sharedCtrl.selectedCalendarDay.tamilMonth, equals(name));
            expect(sharedCtrl.selectedCalendarDay.tamilDay, equals(daysCount));
          }
        }
        expect(seenDates.length, equals(isLeapYearForMaasi ? 366 : 365));
      }
    });

    testWidgets('11. Selecting a date in Monthly Calendar opens the exact matching date in Daily Calendar', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final controller = TamilCalendarController(
        initialLocation: location,
        initialDate: DateTime(2026, 11, 20), // Karthigai 4 (Nov 17 = 1)
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SafeArea(
              child: SingleChildScrollView(
                child: Builder(
                  builder: (ctx) => TamilMonthCalendarView(
                    controller: controller,
                    onSwitchToDayView: () {
                      Navigator.of(ctx).push(
                        MaterialPageRoute(
                          builder: (_) => DailyCalendarScreen(
                            initialDate: controller.selectedDate,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Karthigai Day 29 cell (Dec 15, 2026) specifically
      final dec15Cell = find.byWidgetPredicate(
        (w) => w is TamilCalendarDayCell && w.dayData.date == DateTime(2026, 12, 15),
      );
      expect(dec15Cell, findsOneWidget);
      await tester.tap(dec15Cell);
      await tester.pumpAndSettle();
      expect(controller.selectedDate, equals(DateTime(2026, 12, 15)));

      // Tap Full Daily Panchangam button inside sheet
      await tester.tap(find.text('முழு தினசரி பஞ்சாங்கம் காண்க (Full Daily Panchangam)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // DailyCalendarScreen opens on 15 / 12 / 2026 with கார்த்திகை - 29
      expect(find.text('15 / 12 / 2026'), findsWidgets);
      expect(find.textContaining('கார்த்திகை - 29'), findsWidgets);
      expect(find.text('சூலம் திசை'), findsOneWidget);
      expect(find.text('பரிகாரம்'), findsOneWidget);
      expect(find.text('உதயாத நாழிகை'), findsNothing);
      expect(find.text('நட்சத்திர நாழிகை'), findsNothing);

      // Step to Next Day -> 16 / 12 / 2026 (மார்கழி - 1), then Previous Day -> 15 / 12 / 2026 (கார்த்திகை - 29)
      await tester.tap(find.byTooltip('அடுத்த நாள் (Next Day)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('16 / 12 / 2026'), findsWidgets);
      expect(find.textContaining('மார்கழி - 1'), findsWidgets);

      await tester.tap(find.byTooltip('முந்தைய நாள் (Previous Day)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('15 / 12 / 2026'), findsWidgets);
      expect(find.textContaining('கார்த்திகை - 29'), findsWidgets);
    });

    testWidgets('12. Real TamilMonthCalendarScreen opens DailyCalendarScreen with the tapped date', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(home: TamilMonthCalendarScreen()),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(TamilMonthCalendarView), findsOneWidget);

      // Tap Day 1 cell of the currently shown month and open Daily Calendar from its sheet
      final firstCellFinder = find.byType(TamilCalendarDayCell).first;
      final tappedDay = tester.widget<TamilCalendarDayCell>(firstCellFinder).dayData;
      await tester.ensureVisible(firstCellFinder);
      await tester.tap(firstCellFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('முழு தினசரி பஞ்சாங்கம் காண்க (Full Daily Panchangam)'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final expectedDateStr = DateFormat('dd / MM / yyyy').format(tappedDay.date);
      expect(find.text(expectedDateStr), findsWidgets);
      expect(find.textContaining('${tappedDay.tamilMonth} - ${tappedDay.tamilDay}'), findsWidgets);
    });
  });
}
