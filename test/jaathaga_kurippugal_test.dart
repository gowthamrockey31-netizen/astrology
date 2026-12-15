import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:astrocall/models/user_model.dart';
import 'package:astrocall/screens/birth_chart/birth_chart_screen.dart';
import 'package:astrocall/screens/daily_calendar/daily_calendar_screen.dart';
import 'package:astrocall/screens/jaathaga_kurippugal/jaathaga_kurippugal_screen.dart';
import 'package:astrocall/services/astrology_calculator.dart';
import 'package:astrocall/services/auth_service.dart';
import 'package:astrocall/services/daily_calendar_engine.dart';
import 'package:astrocall/services/jaathaga_kurippugal_calculator.dart';

void main() {
  UserModel buildTestUser({
    required String id,
    required String dob,
    required String timeOfBirth,
    String placeOfBirth = 'Chennai',
    double latitude = 13.0827,
    double longitude = 80.2707,
    double timezone = 5.5,
  }) {
    return UserModel(
      id: id,
      name: 'Test User',
      mobile: '+919876543210',
      gender: 'Male',
      dob: dob,
      timeOfBirth: timeOfBirth,
      placeOfBirth: placeOfBirth,
      city: placeOfBirth,
      state: 'Tamil Nadu',
      country: 'India',
      zodiac: 'Capricorn',
      nakshatra: 'Shravana',
      lagna: 'Cancer',
      walletBalance: 500.0,
      profilePhoto: '',
      latitude: latitude,
      longitude: longitude,
      timezone: timezone,
    );
  }

  testWidgets('JaathagaKurippugalScreen renders General Panchangam tab without live panchangam cards', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: JaathagaKurippugalScreen(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));

    // Verify Tab 0 is selected
    expect(find.text('பொது பஞ்சாங்க குறிப்புகள்'), findsWidgets);

    // Verify Birth Profile is displayed
    expect(find.text('பிறப்பு விவரங்கள் (Birth Profile)'), findsOneWidget);

    // Verify General Panchangam card is displayed
    expect(find.text('பொது பஞ்சாங்க குறிப்புகள் (General Panchangam)'), findsOneWidget);

    // Verify removed Live Panchangam and Live Jamakkol Prasannam details are NOT present
    expect(find.text('பஞ்ச அங்கம் (Core 5 Angas)'), findsNothing);
    expect(find.text('சுப & அசுப நேரங்கள்'), findsNothing);
    expect(find.text('ஜாமக்கோள் சிறப்பு புள்ளிகள் (Live Points)'), findsNothing);
    expect(find.text('ஜாமக்கோள் பிரசன்னம்'), findsNothing);
    expect(find.text('தற்போதைய கௌரி நிலை: '), findsNothing);
  });

  testWidgets('JaathagaKurippugalScreen displays Udayadhi Nazhigai between Planet Status and Nakshatra Duration', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: JaathagaKurippugalScreen(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 300));

    // Verify sections exist
    final planetStatusFinder = find.text('கிரக நிலைகள் & நட்பு (Planet Status & Dignity)');
    final udayadhiFinder = find.text('உதயாதினாழிகை (Udayadhi Nazhigai)');
    final nakshatraDurationFinder = find.text('ஆதி அந்த பரம நாழிகை (Nakshatra Duration Metrics)');

    expect(planetStatusFinder, findsOneWidget);
    expect(udayadhiFinder, findsOneWidget);
    expect(nakshatraDurationFinder, findsOneWidget);

    // Verify vertical order: Planet Status < Udayadhi Nazhigai < Nakshatra Duration
    final planetStatusY = tester.getTopLeft(planetStatusFinder).dy;
    final udayadhiY = tester.getTopLeft(udayadhiFinder).dy;
    final nakshatraDurationY = tester.getTopLeft(nakshatraDurationFinder).dy;

    expect(planetStatusY < udayadhiY, isTrue, reason: 'Planet Status should be above Udayadhi Nazhigai');
    expect(udayadhiY < nakshatraDurationY, isTrue, reason: 'Udayadhi Nazhigai should be above Nakshatra Duration');

    // Verify horizontal alignment: Udayadhi Nazhigai title is positioned at the top-left (< 100 px from screen left)
    final udayadhiX = tester.getTopLeft(udayadhiFinder).dx;
    expect(udayadhiX < 100, isTrue, reason: 'Udayadhi Nazhigai title should be left-aligned, not centered');
  });

  testWidgets('General Panchangam synchronizes Lagna with Daily Calendar Transit Lagna without altering Nakshatra Pada or Birth Chart', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    final prevUser = AuthService.currentUser;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      if (prevUser != null) {
        AuthService.updateCurrentUser(prevUser);
      } else {
        AuthService.logout();
      }
    });

    // Reference scenario: 2026-12-13 08:45 PM Chennai
    // Natal Sidereal Ascendant is கடகம் (Cancer), whereas Daily Calendar 2-hr Transit Lagna is மிதுனம் (Gemini) 08:22 PM - 10:22 PM.
    final dec13User = buildTestUser(
      id: 'sync_dec13',
      dob: '2026-12-13',
      timeOfBirth: '08:45 PM',
      placeOfBirth: 'Chennai',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
    );

    final dailyData = DailyCalendarEngine.calculate(
      targetDate: DateTime(2026, 12, 13, 20, 45),
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    );
    final resolvedPeriod = DailyCalendarEngine.resolveTransitLagna(
      dateTime: DateTime(2026, 12, 13, 20, 45),
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    );

    // Verify resolvedPeriod comes directly from DailyCalendarEngine's 2-hour schedule
    expect(resolvedPeriod.rasiNameTa, 'மிதுனம்');
    expect(resolvedPeriod.rasiNameEn, 'Gemini');
    expect(
      dailyData.transitLagnas.any(
        (p) => p.rasiIndex == resolvedPeriod.rasiIndex && p.timeRange == resolvedPeriod.timeRange,
      ),
      isTrue,
    );

    // Confirm underlying natal horoscope & notes calculator remain untouched
    final notes = JaathagaKurippugalCalculator.calculateNotes(
      user: dec13User,
      birthDateTime: DateTime(2026, 12, 13, 20, 45),
    );
    expect(notes.lagna, contains('கடகம்'));

    await tester.pumpWidget(
      MaterialApp(
        home: JaathagaKurippugalScreen(user: dec13User),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    final expectedDisplay = '${resolvedPeriod.rasiNameTa} (${resolvedPeriod.rasiNameEn}) (${resolvedPeriod.timeRange})';

    // Both "பொது பஞ்சாங்க குறிப்புகள்" & "ஆதி அந்த பரம நாழிகை" display synchronized Transit Lagna
    expect(find.text('கோச்சார லக்னம் (Transit Lagna)'), findsOneWidget);
    expect(find.text(expectedDisplay), findsNWidgets(2));

    // Pathasaram section displays synced Transit Lagna Rasi and exact DMS degree (not time range), while keeping Moon Nakshatra & Pada unchanged
    final horoDec13 = AstrologyCalculator.calculateHoroscope(
      dateOfBirth: DateTime(2026, 12, 13, 20, 45),
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    );
    final lagnaDms =
        "${horoDec13.lagna.degree.toString().padLeft(2, '0')}° ${horoDec13.lagna.minute.toString().padLeft(2, '0')}' ${horoDec13.lagna.second.round().toString().padLeft(2, '0')}\"";
    expect(find.text('மிதுனம் (Gemini)'), findsOneWidget);
    expect(find.text(lagnaDms), findsOneWidget);
    expect(find.text(resolvedPeriod.timeRange), findsNothing);
    expect(find.text('திருவோணம் (3-ஆம் பாதம்)'), findsWidgets);
    expect(find.text('திருவோணம்-3'), findsOneWidget);

    // Verify Birth Chart (/birth_chart) remains untouched and still shows natal Sidereal Ascendant கடகம்
    AuthService.updateCurrentUser(dec13User);
    await tester.pumpWidget(
      const MaterialApp(
        home: BirthChartScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.textContaining('Lagna: கடகம் (Cancer)'), findsOneWidget);
    expect(find.text('மிதுனம் (Gemini)'), findsNothing);
  });

  testWidgets('Live today synchronization & dynamic updates across time, location, and date match Daily Calendar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    tester.view.devicePixelRatio = 1.0;
    final prevUser = AuthService.currentUser;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      if (prevUser != null) {
        AuthService.updateCurrentUser(prevUser);
      } else {
        AuthService.logout();
      }
    });

    final now = DateTime.now();
    final todayStr = DateFormat('yyyy-MM-dd').format(now);
    final pastToday = DateTime(now.year, now.month, now.day, 0, 15);
    final todayUser = buildTestUser(
      id: 'sync_today',
      dob: todayStr,
      timeOfBirth: DateFormat('hh:mm a').format(pastToday),
      placeOfBirth: 'Chennai',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
    );
    AuthService.updateCurrentUser(todayUser);

    // 1. Render DailyCalendarScreen for today and capture displayed currentTransitLagna
    await tester.pumpWidget(
      const MaterialApp(
        home: DailyCalendarScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    final dailyTodayData = DailyCalendarEngine.calculate(
      targetDate: now,
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    );
    expect(find.text('நடப்பு கோச்சார லக்னம்: ${dailyTodayData.currentTransitLagna}'), findsOneWidget);

    // 2. Render JaathagaKurippugalScreen for today -> must match Daily Calendar's live currentTransitLagna
    await tester.pumpWidget(
      MaterialApp(
        home: JaathagaKurippugalScreen(user: todayUser),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining(dailyTodayData.currentTransitLagna), findsWidgets);

    // 3. When Transit Lagna changes across 2-hour slots on today's date (morning vs evening), General Panchangam updates cleanly
    final morningNow = DateTime(now.year, now.month, now.day, 7, 30);
    final eveningNow = DateTime(now.year, now.month, now.day, 21, 0);
    final morningPeriod = DailyCalendarEngine.resolveTransitLagna(
      dateTime: todayUser.dob.isNotEmpty ? morningNow : now,
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
      now: morningNow,
    );
    final eveningPeriod = DailyCalendarEngine.resolveTransitLagna(
      dateTime: eveningNow,
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
      now: eveningNow,
    );
    expect(morningPeriod.rasiIndex, isNot(equals(eveningPeriod.rasiIndex)));

    await tester.pumpWidget(
      MaterialApp(
        home: JaathagaKurippugalScreen(
          user: todayUser,
          nowProvider: () => morningNow,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('${morningPeriod.rasiNameTa} (${morningPeriod.rasiNameEn}) (${morningPeriod.timeRange})'), findsNWidgets(2));

    await tester.pumpWidget(
      MaterialApp(
        home: JaathagaKurippugalScreen(
          user: todayUser,
          nowProvider: () => eveningNow,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('${eveningPeriod.rasiNameTa} (${eveningPeriod.rasiNameEn}) (${eveningPeriod.timeRange})'), findsNWidgets(2));

    // 4. Location change updates Transit Lagna identically (at 08:40 AM Dec 13: Chennai has shifted past sunrise+2h while Mumbai has not)
    final dtBoundary = DateTime(2026, 12, 13, 8, 40);
    final chennaiLag = DailyCalendarEngine.resolveTransitLagna(
      dateTime: dtBoundary,
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    );
    final mumbaiLag = DailyCalendarEngine.resolveTransitLagna(
      dateTime: dtBoundary,
      latitude: 19.0760,
      longitude: 72.8777,
      utcOffsetHours: 5.5,
    );
    expect(chennaiLag.rasiIndex, isNot(equals(mumbaiLag.rasiIndex)));

    final mumbaiUser = buildTestUser(
      id: 'sync_mumbai',
      dob: '2026-12-13',
      timeOfBirth: '08:40 AM',
      placeOfBirth: 'Mumbai',
      latitude: 19.0760,
      longitude: 72.8777,
      timezone: 5.5,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: JaathagaKurippugalScreen(user: mumbaiUser),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('${mumbaiLag.rasiNameTa} (${mumbaiLag.rasiNameEn}) (${mumbaiLag.timeRange})'), findsNWidgets(2));

    // 5. Historical pre-sunrise timestamp (02:30 AM) maps to prior Vedic day's matching 2h Transit Lagna slot
    final preSunriseDt = DateTime(2026, 12, 13, 2, 30);
    final preSunriseLag = DailyCalendarEngine.resolveTransitLagna(
      dateTime: preSunriseDt,
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    );
    final dec12Schedule = DailyCalendarEngine.calculate(
      targetDate: DateTime(2026, 12, 12),
      latitude: 13.0827,
      longitude: 80.2707,
      utcOffsetHours: 5.5,
    ).transitLagnas;
    expect(
      dec12Schedule.any((p) => !preSunriseDt.isBefore(p.startTime) && preSunriseDt.isBefore(p.endTime) && p.rasiIndex == preSunriseLag.rasiIndex),
      isTrue,
    );

    // Verify Sun/Moon sign check (sanity) & all planets untouched
    final horo = AstrologyCalculator.calculateHoroscope(
      dateOfBirth: dtBoundary,
      latitude: 19.0760,
      longitude: 72.8777,
      utcOffsetHours: 5.5,
    );
    expect(horo.moon.nakshatraNameTa, isNotEmpty);
  });
}

