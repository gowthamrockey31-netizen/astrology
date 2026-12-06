import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/jamakkol_prasannam/engine/jamakkol_engine.dart';
import 'package:astrocall/jamakkol_prasannam/models/jamakkol_models.dart';
import 'package:astrocall/jamakkol_prasannam/widgets/jamakkol_chart.dart';

void main() {
  group('Jamakkol Prasannam Outer Planet Positioning Tests', () {
    testWidgets(
      '1. At 9:09:13 PM, no outer-planet badge is positioned opposite Fixed signs (Rishabam, Simham, Viruchigam, Kumbam)',
      (WidgetTester tester) async {
        final dt = DateTime(2026, 12, 5, 21, 9, 13);
        final state = JamakkolEngine.calculateChart(
          queryDateTime: dt,
          location: JamakkolLocation.defaultChennai,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SizedBox(
                width: 400,
                height: 450,
                child: JamakkolChartWidget(state: state, isTamil: true),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        // Chart size is clamped to 400.0; outerBorderPadding for 400.0 is 50.0
        const double chartSize = 400.0;
        const double padding = 50.0;
        const double cellSize = (chartSize - padding * 2) / 4.0; // 75.0

        // Forbidden perimeter boxes directly opposite the 4 orange-marked cells:
        // Rishabam: borderSide 0, col 2 -> x in [200, 275], y in [2, 48]
        // Simham:   borderSide 1, row 2 -> x in [352, 398], y in [200, 275]
        // Viruchigam: borderSide 2, col 1 -> x in [125, 200], y in [352, 398]
        // Kumbam:   borderSide 3, row 1 -> x in [2, 48], y in [125, 200]
        final forbiddenRects = [
          Rect.fromLTWH(padding + 2 * cellSize, 2, cellSize, padding - 4),
          Rect.fromLTWH(chartSize - padding + 2, padding + 2 * cellSize, padding - 4, cellSize),
          Rect.fromLTWH(padding + 1 * cellSize, chartSize - padding + 2, cellSize, padding - 4),
          Rect.fromLTWH(2, padding + 1 * cellSize, padding - 4, cellSize),
        ];

        // All 8 outer planet pills (with their 360-degree longitude) must appear in the outer perimeter
        for (final jp in state.jamakkolPlanets) {
          final norm = (jp.absoluteLongitude % 360.0 + 360.0) % 360.0;
          final d = norm.floor();
          final m = ((norm - d) * 60.0).floor();
          final pillText = "${jp.shortTa} $d° ${m.toString().padLeft(2, '0')}'";
          final finder = find.text(pillText);
          expect(finder, findsOneWidget, reason: '$pillText should be visible once');
          final center = tester.getCenter(finder);
          final chartStackRect = tester.getRect(
            find.descendant(
              of: find.byType(JamakkolChartWidget),
              matching: find.byType(Stack),
            ).first,
          );
          final localCenter = center - chartStackRect.topLeft;

          // Must be outside the inner 4x4 grid (perimeter only)
          final innerGridRect = Rect.fromLTWH(padding, padding, cellSize * 4, cellSize * 4);
          expect(
            innerGridRect.contains(localCenter),
            isFalse,
            reason: 'Outer planet ${jp.shortTa} must not appear inside the 12 Rasi cells',
          );

          // Must not be inside any of the 4 forbidden orange-marked opposite sectors
          for (final forbidden in forbiddenRects) {
            expect(
              forbidden.contains(localCenter),
              isFalse,
              reason: 'Outer planet ${jp.shortTa} must not appear opposite orange-marked Rasi ($forbidden)',
            );
          }
        }
      },
    );

    test('2. Outer-planet longitudes and 9 regular planets remain unchanged across times', () {
      final dtEvening = DateTime(2026, 12, 5, 21, 9, 13);
      final state1 = JamakkolEngine.calculateChart(
        queryDateTime: dtEvening,
        location: JamakkolLocation.defaultChennai,
      );
      expect(state1.jamakkolPlanets.length, equals(8));
      expect(state1.transitPlanets.length, equals(9));

      // Verify 0.5 deg/min movement rule is untouched
      final dtPlus10Min = DateTime(2026, 12, 5, 21, 19, 13);
      final state2 = JamakkolEngine.calculateChart(
        queryDateTime: dtPlus10Min,
        location: JamakkolLocation.defaultChennai,
      );
      for (int i = 0; i < 8; i++) {
        final diff = (state1.jamakkolPlanets[i].absoluteLongitude - state2.jamakkolPlanets[i].absoluteLongitude + 360.0) % 360.0;
        expect(diff, closeTo(5.0, 0.01), reason: '10 min = 5.0 deg counter-clockwise');
      }
    });

    testWidgets(
      '3. At 7:45:17 PM and 8:20:04 AM, all 8 outer planets occupy 8 distinct perimeter slots (3 top, 1 right vertical, 3 bottom, 1 left vertical)',
      (WidgetTester tester) async {
        for (final dt in [DateTime(2026, 12, 5, 19, 45, 17), DateTime(2026, 12, 5, 8, 20, 4)]) {
          final state = JamakkolEngine.calculateChart(
            queryDateTime: dt,
            location: JamakkolLocation.defaultChennai,
          );

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 400,
                  height: 450,
                  child: JamakkolChartWidget(state: state, isTamil: true),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));

          // Expect 0 RotatedBox widgets (all 8 perimeter pills are horizontally oriented)
          expect(
            find.descendant(
              of: find.byType(JamakkolChartWidget),
              matching: find.byType(RotatedBox),
            ),
            findsNothing,
          );

          // Expect all 8 outer planet centers to be at 8 distinct positions
          final centers = <Offset>{};
          for (final jp in state.jamakkolPlanets) {
            final norm = (jp.absoluteLongitude % 360.0 + 360.0) % 360.0;
            final d = norm.floor();
            final m = ((norm - d) * 60.0).floor();
            final pillText = "${jp.shortTa} $d° ${m.toString().padLeft(2, '0')}'";
            centers.add(tester.getCenter(find.text(pillText)));
          }
          expect(centers.length, equals(8), reason: 'All 8 outer planets must occupy 8 separate slots at $dt');
        }
      },
    );
  });
}
