import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/modules/nakshatra_prasannam/nakshatra_prasannam_screen.dart';

void main() {
  testWidgets('NakshatraPrasannaScreen renders without error', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: NakshatraPrasannaScreen(),
      ),
    );

    // Initial pump
    await tester.pump();

    // Verify title is rendered
    expect(find.text('நட்சத்திர பிரசன்னம்'), findsAtLeastNWidgets(1));
    expect(find.text('தின உதய சந்திரன் (DRM)'), findsOneWidget);
    expect(find.text('நட்சத்திர பிரசன்ன சந்திரன் (HRM)'), findsOneWidget);
    expect(find.text('நட்சத்திர பிரசன்ன லக்னம் (NPL)'), findsOneWidget);
    expect(find.text('ஜீவா – சரீரா'), findsOneWidget);
    expect(find.text('நட்சத்திர பிரசன்ன முடிவு'), findsOneWidget);
  });

  testWidgets('NakshatraPrasannaScreen location autocomplete & manual fallback', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: NakshatraPrasannaScreen(),
      ),
    );
    await tester.pump();

    // Verify search field, Lat, Lon, and TZ fields exist, and removed buttons do not
    final searchField = find.widgetWithText(TextFormField, 'இடம் தேடுக (Search City, Town, Village)');
    expect(searchField, findsOneWidget);
    expect(find.text('Live Now'), findsNothing);
    expect(find.byIcon(Icons.my_location_rounded), findsNothing);
    expect(find.widgetWithText(TextFormField, 'அட்சரேகை (Lat)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'தீர்க்கரேகை (Lon)'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'நேர மண்டலம் (TZ)'), findsOneWidget);

    // Search for Madurai -> shows suggestions -> select Madurai
    await tester.enterText(searchField, 'Madurai');
    await tester.pump();

    final maduraiTile = find.widgetWithText(ListTile, 'Madurai, Tamil Nadu');
    expect(maduraiTile, findsOneWidget);

    await tester.tap(maduraiTile);
    await tester.pump();

    // Auto-populated Latitude (9.9252), Longitude (78.1198), Timezone (5.5)
    expect(find.widgetWithText(TextFormField, '9.9252'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '78.1198'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, '5.5'), findsOneWidget);

    // Manual coordinate fallback continues working without error
    await tester.enterText(find.widgetWithText(TextFormField, 'அட்சரேகை (Lat)'), '11.0168');
    await tester.pump();
    expect(find.text('நட்சத்திர பிரசன்ன முடிவு'), findsOneWidget);
  });
}
