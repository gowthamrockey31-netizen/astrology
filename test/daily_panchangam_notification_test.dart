import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:astrocall/screens/daily_calendar/daily_calendar_screen.dart';
import 'package:astrocall/screens/profile/notification_settings_screen.dart';
import 'package:astrocall/services/daily_calendar_engine.dart';
import 'package:astrocall/services/daily_panchangam_notification_service.dart';
import 'package:astrocall/services/local_database_service.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    LocalDatabaseService().setDatabasePathForTesting(inMemoryDatabasePath);
  });

  tearDownAll(() async {
    await LocalDatabaseService().closeForTesting();
  });

  group('Daily Morning Panchangam Notification Tests', () {
    test('1. Default schedule is 06:00 AM Tamil, ON, and rolling 14 days have no duplicates', () async {
      final service = DailyPanchangamNotificationService();
      final prefs = await service.loadPreferences();
      expect(prefs.enabled, isTrue);
      expect(prefs.hour, equals(6));
      expect(prefs.minute, equals(0));
      expect(prefs.language, equals('ta'));

      // Before 6:00 AM -> includes today; after 6:00 AM -> starts tomorrow
      final before6 = DailyPanchangamNotificationService.computeUpcomingScheduleTimes(
        now: DateTime(2026, 12, 2, 5, 30),
        hour: 6,
        minute: 0,
      );
      expect(before6.length, equals(14));
      expect(before6.first, equals(DateTime(2026, 12, 2, 6, 0)));
      expect(before6.toSet().length, equals(14));

      final after6 = DailyPanchangamNotificationService.computeUpcomingScheduleTimes(
        now: DateTime(2026, 12, 2, 7, 0),
        hour: 6,
        minute: 0,
      );
      expect(after6.length, equals(14));
      expect(after6.first, equals(DateTime(2026, 12, 3, 6, 0)));
    });

    test('2. Short notification matches DailyCalendarEngine Tithi, Nakshatra, and Weekday for each day', () {
      final dec2 = DateTime(2026, 12, 2);
      final dec3 = DateTime(2026, 12, 3);

      final expectedDec2 = DailyCalendarEngine.calculate(targetDate: dec2);
      final contentDec2 = DailyPanchangamNotificationService.buildNotificationContent(
        date: dec2,
        language: 'ta',
      );

      expect(contentDec2.title, contains('இனிய காலை வணக்கம்'));
      expect(contentDec2.body, contains('02 டிசம்பர் 2026'));
      expect(contentDec2.body, contains('புதன்கிழமை'));
      expect(contentDec2.body, contains(expectedDec2.tithiNameTa));
      expect(contentDec2.body, contains(expectedDec2.nakshatraNameTa));
      expect(contentDec2.payload, equals('daily_calendar:2026-12-02'));

      // Next day uses next day's actual Panchangam data
      final expectedDec3 = DailyCalendarEngine.calculate(targetDate: dec3);
      final contentDec3 = DailyPanchangamNotificationService.buildNotificationContent(
        date: dec3,
        language: 'ta',
      );
      expect(contentDec3.body, contains('03 டிசம்பர் 2026'));
      expect(contentDec3.body, contains('வியாழக்கிழமை'));
      expect(contentDec3.body, contains(expectedDec3.tithiNameTa));
      expect(contentDec3.body, contains(expectedDec3.nakshatraNameTa));
      expect(contentDec3.body, isNot(equals(contentDec2.body)));
    });

    test('3. Preferences persist ON/OFF, time change, and language change', () async {
      final service = DailyPanchangamNotificationService();
      await service.savePreferences(
        const DailyNotificationPreferences(
          enabled: false,
          hour: 7,
          minute: 30,
          language: 'en',
        ),
      );
      final reloaded = await service.loadPreferences();
      expect(reloaded.enabled, isFalse);
      expect(reloaded.hour, equals(7));
      expect(reloaded.minute, equals(30));
      expect(reloaded.language, equals('en'));

      // Reset back to defaults
      await service.savePreferences(const DailyNotificationPreferences());
    });

    testWidgets('4. Payload opens DailyCalendarScreen with exact selected date', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final parsed = DailyPanchangamNotificationService.parseDatePayload('daily_calendar:2026-12-02');
      expect(parsed, equals(DateTime(2026, 12, 2)));

      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.toString().contains('RenderFlex overflowed')) return;
        prevOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = prevOnError);

      await tester.pumpWidget(
        MaterialApp(
          home: DailyCalendarScreen(initialDate: parsed),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();

      final calData = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 12, 2));
      expect(find.byType(DailyCalendarScreen), findsOneWidget);
      expect(find.textContaining(calData.tithiNameTa), findsWidgets);
      expect(find.textContaining(calData.nakshatraNameTa), findsWidgets);
    });

    testWidgets('5. NotificationSettingsScreen displays time, language, and test notification button', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await runZonedGuarded(() async {
        await tester.pumpWidget(
          const MaterialApp(
            home: NotificationSettingsScreen(),
          ),
        );
        for (int i = 0; i < 20; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 50));
          if (find.text('Daily Panchangam & Sunrise Alerts').evaluate().isNotEmpty) {
            break;
          }
        }

        expect(find.text('Daily Panchangam & Sunrise Alerts'), findsOneWidget);
        expect(find.text('Notification Time'), findsOneWidget);
        expect(find.text('06:00 AM'), findsOneWidget);
        expect(find.text('Notification Language'), findsOneWidget);
        expect(find.text('Send Test Notification'), findsOneWidget);

        await tester.tap(find.text('Send Test Notification'));
        for (int i = 0; i < 20; i++) {
          await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pump(const Duration(milliseconds: 50));
          if (find.byType(SnackBar).evaluate().isNotEmpty) {
            break;
          }
        }
        expect(find.byType(SnackBar), findsOneWidget);
      }, (error, stack) {
        if (!error.toString().contains('GoogleFonts')) {
          throw error;
        }
      });
    });
  });
}
