import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/screens/birth_chart/birth_chart_screen.dart';
import 'package:astrocall/screens/dashboard/dashboard_screen.dart';
import 'package:astrocall/screens/profile/notification_settings_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Profile Dashboard navigates to Saved Birth Charts & Reports and Notification Settings',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const DashboardScreen(),
          routes: {
            '/birth_chart': (context) => const BirthChartScreen(),
            '/notification_settings': (context) =>
                const NotificationSettingsScreen(),
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      // Switch bottom navigation to Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(milliseconds: 600));

      // Scroll to and tap Saved Birth Charts & Reports
      final savedChartsFinder = find.text('Saved Birth Charts & Reports');
      await tester.ensureVisible(savedChartsFinder);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(savedChartsFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(BirthChartScreen), findsOneWidget);

      // Return to Profile Dashboard
      Navigator.of(tester.element(find.byType(BirthChartScreen))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Scroll to and tap Notification Settings
      final notifFinder = find.text('Notification Settings');
      await tester.ensureVisible(notifFinder);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(notifFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.byType(NotificationSettingsScreen), findsOneWidget);
      expect(find.text('Daily Panchangam & Sunrise Alerts'), findsOneWidget);
    },
  );
}
