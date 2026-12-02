import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/jamakkol_prasannam/engine/jamakkol_engine.dart';
import 'package:astrocall/jamakkol_prasannam/engine/jamam_calculator.dart';
import 'package:astrocall/jamakkol_prasannam/engine/jamakkol_planet_calculator.dart';
import 'package:astrocall/jamakkol_prasannam/models/jamakkol_models.dart';
import 'package:astrocall/jamakkol_prasannam/widgets/jamakkol_chart.dart';
import 'package:astrocall/services/jamakkol_chart_engine.dart';

void main() {
  group('Outer Planet Label Positions in Jamakkol Prasannam (1:31 PM - 2:00 PM Verification)', () {
    // Required test times:
    // 1:30 PM - control test before the problem range
    // 1:31 PM - start boundary
    // 1:40 PM - inside the problem range
    // 1:50 PM - inside the problem range
    // 1:51:24 PM - reference problem screenshot
    // 2:00 PM - end boundary
    // 2:01 PM - control test after the problem range
    final testTimes = [
      (label: '1:30 PM', hour: 13, minute: 30, second: 0, isControl: true),
      (label: '1:31 PM', hour: 13, minute: 31, second: 0, isControl: false),
      (label: '1:40 PM', hour: 13, minute: 40, second: 0, isControl: false),
      (label: '1:50 PM', hour: 13, minute: 50, second: 0, isControl: false),
      (label: '1:51:24 PM', hour: 13, minute: 51, second: 24, isControl: false),
      (label: '2:00 PM', hour: 14, minute: 0, second: 0, isControl: false),
      (label: '2:01 PM', hour: 14, minute: 1, second: 0, isControl: true),
    ];

    final testDates = [
      DateTime(2026, 11, 20), // Friday (matching reference screenshots)
      DateTime(2026, 11, 21), // Saturday
      DateTime(2026, 11, 23), // Monday
      DateTime(2026, 11, 24), // Tuesday
      DateTime(2026, 11, 25), // Wednesday
      DateTime(2026, 11, 26), // Thursday
      DateTime(2026, 11, 22), // Sunday
    ];

    for (final date in testDates) {
      test('Outer planet labels occupy 8 distinct perimeter slots on ${date.year}-${date.month}-${date.day}', () {
        for (final t in testTimes) {
          final queryTime = DateTime(date.year, date.month, date.day, t.hour, t.minute, t.second);
          final schedule = JamamCalculator.calculateSchedule(
            queryDateTime: queryTime,
            location: JamakkolLocation.defaultChennai,
          );

          final planets = JamakkolPlanetCalculator.calculateJamakkolPlanets(
            queryDateTime: queryTime,
            schedule: schedule,
          );

          // 1. Exactly 8 Jamakkol outer planets
          expect(planets.length, equals(8), reason: 'Must have 8 outer planets at ${t.label}');

          // 2. All 8 planets must occupy distinct border sectors (no overlapping/stacking)
          final sectorKeys = planets.map((p) => '${p.borderSide}_${p.gridCol}_${p.gridRow}').toSet();
          expect(sectorKeys.length, equals(8),
              reason: 'Planets collapsed into fewer sectors at ${t.label}! Unique sectors: $sectorKeys');

          // 3. Confirm valid border sides (0: Top, 1: Right, 2: Bottom, 3: Left)
          for (final p in planets) {
            expect(p.borderSide, inInclusiveRange(0, 3));
            expect(p.gridCol, inInclusiveRange(0, 3));
            expect(p.gridRow, inInclusiveRange(0, 3));
            // Degree in Rasi remains in [0..30)
            expect(p.degreeInRasi, inInclusiveRange(0.0, 30.0));
            // Absolute longitude in [0..360)
            expect(p.absoluteLongitude, inInclusiveRange(0.0, 360.0));
          }

          // 4. Verify JamakkolChartEngine produces identical distinct border slots
          final chartData = JamakkolChartEngine.calculate(
            queryTime: queryTime,
            latitude: 13.0827,
            longitude: 80.2707,
            locationName: 'Chennai',
          );
          expect(chartData.outerPlanets.length, equals(8));
          final engineSectorKeys = chartData.outerPlanets
              .map((p) => '${p.borderSide}_${p.gridCol}_${p.gridRow}')
              .toSet();
          expect(engineSectorKeys.length, equals(8),
              reason: 'JamakkolChartEngine collapsed at ${t.label}!');
        }
      });
    }

    test('Continuous 0.5°/minute movement rule is fully preserved', () {
      final baseDate = DateTime(2026, 11, 20, 13, 30, 0);
      final schedule1 = JamamCalculator.calculateSchedule(
        queryDateTime: baseDate,
        location: JamakkolLocation.defaultChennai,
      );
      final planets1 = JamakkolPlanetCalculator.calculateJamakkolPlanets(
        queryDateTime: baseDate,
        schedule: schedule1,
      );

      final nextDate = baseDate.add(const Duration(minutes: 10)); // 10 minutes later (1:40 PM)
      final schedule2 = JamamCalculator.calculateSchedule(
        queryDateTime: nextDate,
        location: JamakkolLocation.defaultChennai,
      );
      final planets2 = JamakkolPlanetCalculator.calculateJamakkolPlanets(
        queryDateTime: nextDate,
        schedule: schedule2,
      );

      // In 10 minutes, counter-clockwise rotation advances -5.0° (0.5°/minute)
      for (int i = 0; i < 8; i++) {
        final diff = (planets1[i].absoluteLongitude - planets2[i].absoluteLongitude + 360.0) % 360.0;
        expect(diff, closeTo(5.0, 0.001),
            reason: '${planets1[i].nameEn} movement does not match 0.5°/minute rule');
      }
    });

    test('Astrology Rasi index mapping is preserved without modification', () {
      final queryTime = DateTime(2026, 11, 20, 13, 51, 24);
      final schedule = JamamCalculator.calculateSchedule(
        queryDateTime: queryTime,
        location: JamakkolLocation.defaultChennai,
      );
      final planets = JamakkolPlanetCalculator.calculateJamakkolPlanets(
        queryDateTime: queryTime,
        schedule: schedule,
      );

      // Verify that astrology rasiIndex still maps to valid allowed signs
      const fixedSigns = [1, 4, 7, 10];
      for (final p in planets) {
        expect(fixedSigns.contains(p.rasiIndex), isFalse,
            reason: '${p.nameEn} astrology rasiIndex must remain preserved');
      }
    });

    testWidgets('JamakkolChartWidget avoids Fixed-sign perimeter slots at 9:09:13 PM and keeps 8 distinct non-fixed slots', (tester) async {
      final queryTime = DateTime(2026, 12, 1, 21, 9, 13); // 9:09:13 PM screenshot time
      final state = JamakkolEngine.calculateChart(
        queryDateTime: queryTime,
        location: JamakkolLocation.defaultChennai,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 400,
                child: JamakkolChartWidget(state: state, isTamil: true),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify all 8 outer-planet pills are rendered (none inside Rasi cells)
      // Fixed-sign perimeter slots:
      // - Rishabam (top, col 2): left = padding + 2*cellSize, top = 2.0
      // - Simham (right, row 2): left = chartSize - padding + 2.0, top = padding + 2*cellSize
      // - Viruchigam (bottom, col 1): left = padding + 1*cellSize, top = chartSize - padding + 2.0
      // - Kumbam (left, row 1): left = 2.0, top = padding + 1*cellSize
      const double chartSize = 400.0;
      const double padding = 50.0; // chartSize < 480 -> 50.0
      const double cellSize = (chartSize - padding * 2) / 4.0; // 75.0

      final positionedWidgets = tester.widgetList<Positioned>(
        find.descendant(
          of: find.byType(JamakkolChartWidget),
          matching: find.byType(Positioned),
        ),
      );

      // Filter outer-planet Positioned widgets (perimeter slots have width or height == padding - 4.0)
      final outerPositioned = positionedWidgets.where((p) {
        final isTopOrBottom = p.height == padding - 4.0 && (p.top == 2.0 || p.top == chartSize - padding + 2.0);
        final isLeftOrRight = p.width == padding - 4.0 && (p.left == 2.0 || p.left == chartSize - padding + 2.0);
        return isTopOrBottom || isLeftOrRight;
      }).toList();
      expect(outerPositioned.length, equals(8), reason: 'All 8 outer planets must occupy 8 distinct slots');

      final forbiddenPositions = [
        (padding + 2 * cellSize, 2.0), // Rishabam (top col 2)
        (chartSize - padding + 2.0, padding + 2 * cellSize), // Simham (right row 2)
        (padding + 1 * cellSize, chartSize - padding + 2.0), // Viruchigam (bottom col 1)
        (2.0, padding + 1 * cellSize), // Kumbam (left row 1)
      ];

      for (final p in outerPositioned) {
        for (final forbidden in forbiddenPositions) {
          final sameSlot = (p.left! - forbidden.$1).abs() < 0.5 && (p.top! - forbidden.$2).abs() < 0.5;
          expect(sameSlot, isFalse, reason: 'Outer planet must NOT be placed opposite Fixed sign at $forbidden');
        }
      }
    });
  });
}
