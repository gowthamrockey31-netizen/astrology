import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:astrocall/jamakkol_prasannam/engine/jamakkol_engine.dart';
import 'package:astrocall/jamakkol_prasannam/models/jamakkol_models.dart';
import 'package:astrocall/services/daily_calendar_engine.dart';

void main() {
  group('Jamakkol Prasannam & Daily Calendar Sunrise Synchronization', () {
    test('1. Screenshot date (30-Nov-2026 Chennai): Jamakkol matches Daily Calendar (06:15 AM)', () {
      final queryTime = DateTime(2026, 11, 30, 12, 52, 56);
      const chennai = JamakkolLocation.defaultChennai;

      final dailyCal = DailyCalendarEngine.calculate(
        targetDate: queryTime,
        latitude: chennai.latitude,
        longitude: chennai.longitude,
        utcOffsetHours: chennai.timezone,
      );

      final jamakkol = JamakkolEngine.calculateChart(
        queryDateTime: queryTime,
        location: chennai,
      );

      expect(jamakkol.sunrise, equals(dailyCal.sunriseTime));
      expect(DateFormat('hh:mm a').format(jamakkol.sunrise), equals('06:15 AM'));
      expect(DateFormat('hh:mm a').format(dailyCal.sunriseTime), equals('06:15 AM'));
      expect(jamakkol.jamamSchedule.dayJamams.first.startTime, equals(dailyCal.sunriseTime));
    });

    test('2. Date change synchronization: Jamakkol and Daily Calendar remain identical across seasons', () {
      const chennai = JamakkolLocation.defaultChennai;
      final testDates = [
        DateTime(2026, 1, 15, 10, 0),
        DateTime(2026, 5, 20, 14, 30),
        DateTime(2026, 9, 27, 9, 0),
        DateTime(2026, 11, 30, 12, 0),
      ];

      for (final dt in testDates) {
        final dailyCal = DailyCalendarEngine.calculate(
          targetDate: dt,
          latitude: chennai.latitude,
          longitude: chennai.longitude,
          utcOffsetHours: chennai.timezone,
        );
        final jamakkol = JamakkolEngine.calculateChart(
          queryDateTime: dt,
          location: chennai,
        );

        expect(
          jamakkol.sunrise,
          equals(dailyCal.sunriseTime),
          reason: 'Sunrise mismatch on ${dt.toIso8601String()}',
        );
      }
    });

    test('3. Location change synchronization: Chennai, Coimbatore, Madurai, Mumbai match Daily Calendar', () {
      final queryTime = DateTime(2026, 11, 30, 11, 0);
      final locations = [
        JamakkolLocation.defaultChennai,
        const JamakkolLocation(name: 'Coimbatore', latitude: 11.0168, longitude: 76.9558, timezone: 5.5),
        const JamakkolLocation(name: 'Madurai', latitude: 9.9252, longitude: 78.1198, timezone: 5.5),
        const JamakkolLocation(name: 'Mumbai', latitude: 19.0760, longitude: 72.8777, timezone: 5.5),
      ];

      for (final loc in locations) {
        final dailyCal = DailyCalendarEngine.calculate(
          targetDate: queryTime,
          latitude: loc.latitude,
          longitude: loc.longitude,
          utcOffsetHours: loc.timezone,
        );
        final jamakkol = JamakkolEngine.calculateChart(
          queryDateTime: queryTime,
          location: loc,
        );

        expect(
          jamakkol.sunrise,
          equals(dailyCal.sunriseTime),
          reason: 'Sunrise mismatch for ${loc.name}',
        );
      }
    });
  });
}
