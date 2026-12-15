import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:astrocall/models/user_model.dart';
import 'package:astrocall/screens/daily_calendar/daily_calendar_screen.dart';
import 'package:astrocall/services/aadhi_antha_nazhigai_calculator.dart';
import 'package:astrocall/services/auth_service.dart';
import 'package:astrocall/services/daily_calendar_engine.dart';
import 'package:astrocall/services/astrology_calculator.dart';
import 'package:astrocall/services/swiss_ephemeris_calculator.dart';
import 'package:astrocall/widgets/south_indian_rasi_chart.dart';

void main() {
  group('Daily Calendar (தினசரி நாள்காட்டி) Unit Tests', () {
    test('TEST 1: Today calculation returns complete non-empty dataset', () {
      final now = DateTime(2026, 8, 26, 12, 0);
      final result = DailyCalendarEngine.calculate(
        targetDate: now,
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
      );

      // Section 1: Dates & Weekday
      expect(result.englishDate, '26 / 08 / 2026');
      expect(result.weekdayTa, 'புதன்');
      expect(result.weekdayEn, 'Wednesday');
      expect(result.tamilMonth.isNotEmpty, true);
      expect(result.tamilDay > 0, true);
      expect(result.pakshaTa.isNotEmpty, true);
      expect(result.nokkuNaalTa.isNotEmpty, true);

      // Section 2: Nalla Neram
      expect(result.morningNallaNeram.contains('காலை'), true);
      expect(result.eveningNallaNeram.contains('மாலை'), true);

      // Section 3: Gowri Periods
      expect(result.dayGowriPeriods.length, 8);
      expect(result.nightGowriPeriods.length, 8);

      // Section 4: Daily Panchangam
      expect(result.tithiNameTa.isNotEmpty, true);
      expect(result.nakshatraNameTa.isNotEmpty, true);
      expect(result.nakshatraPada >= 1 && result.nakshatraPada <= 4, true);
      expect(result.yogaNameTa.isNotEmpty, true);
      expect(result.karanaNameTa.isNotEmpty, true);

      // Section 5 & 6: Chandrashtama & Nendhiram / Jeevan
      expect(result.chandrashtamaRasiTa.isNotEmpty, true);
      expect(result.chandrashtamaNakshatrasTa.isNotEmpty, true);
      expect(result.nendhiramTa.isNotEmpty, true);
      expect(result.jeevanTa.isNotEmpty, true);

      // Section 7: Daily Time Periods
      expect(result.rahuKalam.isNotEmpty, true);
      expect(result.gulikaiKalam.isNotEmpty, true);
      expect(result.yamaGandam.isNotEmpty, true);
      expect(result.abhijitMuhurtham.isNotEmpty, true);

      // Section 8: Soolam & Pariharam
      expect(result.soolamDirectionTa.contains('வடக்கு'), true); // Wednesday Soolam is North
      expect(result.pariharamTa.contains('பால்'), true);

      // Section 10: 9 Planet Transits
      expect(result.transits.length, 9);
      final transitKeys = result.transits.map((t) => t.nameEn).toList();
      expect(transitKeys, containsAll(['Sun', 'Moon', 'Mars', 'Mercury', 'Jupiter', 'Venus', 'Saturn', 'Rahu', 'Ketu']));
    });

    test('TEST 2 & 3: Date Change & Previous/Next Day recalculation', () {
      final dateA = DateTime(2026, 8, 26, 12, 0);
      final dateB = DateTime(2026, 8, 27, 12, 0);

      final resA = DailyCalendarEngine.calculate(targetDate: dateA);
      final resB = DailyCalendarEngine.calculate(targetDate: dateB);

      expect(resA.weekdayTa, 'புதன்');
      expect(resB.weekdayTa, 'வியாழன்');

      expect(resA.englishDate, isNot(equals(resB.englishDate)));
      expect(resA.soolamDirectionTa, isNot(equals(resB.soolamDirectionTa)));
      expect(resA.eveningNallaNeram, isNot(equals(resB.eveningNallaNeram)));
      expect(resA.rahuKalam, isNot(equals(resB.rahuKalam)));
    });

    test('TEST 4: Planet Accuracy matches Authoritative Astrology Calculator at Sunrise', () {
      final dt = DateTime(2026, 8, 26, 12, 0);
      final res = DailyCalendarEngine.calculate(targetDate: dt, latitude: 13.0827, longitude: 80.2707, utcOffsetHours: 5.5);
      final astroData = AstrologyCalculator.calculateHoroscope(dateOfBirth: res.sunriseTime, latitude: 13.0827, longitude: 80.2707, utcOffsetHours: 5.5);

      for (final transit in res.transits) {
        final p = astroData.planets[transit.planetKey]!;
        expect(transit.degreeInRasi, closeTo(p.degreeInRasi, 0.001));
        expect(transit.rasiIndex, p.rasiIndex);
        expect(transit.nakshatraNameTa, p.nakshatraNameTa);
        expect(transit.pada, p.pada);
      }
    });

    test('TEST 5: Tithi & Paksha calculation integrity', () {
      // Shukla Paksha date
      final shuklaDate = DateTime(2026, 8, 15, 12, 0);
      final resShukla = DailyCalendarEngine.calculate(targetDate: shuklaDate);
      expect(resShukla.tithiNumber >= 1 && resShukla.tithiNumber <= 30, true);

      // Krishna Paksha date
      final krishnaDate = DateTime(2026, 8, 29, 12, 0);
      final resKrishna = DailyCalendarEngine.calculate(targetDate: krishnaDate);
      expect(resKrishna.tithiNumber >= 1 && resKrishna.tithiNumber <= 30, true);
    });

    test('TEST 6: Location Change updates Sunrise, Sunset & Rahu Kalam', () {
      final dt = DateTime(2026, 8, 26, 12, 0);
      // Chennai vs Delhi
      final chennai = DailyCalendarEngine.calculate(targetDate: dt, latitude: 13.0827, longitude: 80.2707, utcOffsetHours: 5.5);
      final delhi = DailyCalendarEngine.calculate(targetDate: dt, latitude: 28.6139, longitude: 77.2090, utcOffsetHours: 5.5);

      expect(chennai.sunriseStr, isNot(equals(delhi.sunriseStr)));
      expect(chennai.sunsetStr, isNot(equals(delhi.sunsetStr)));
      expect(chennai.rahuKalam, isNot(equals(delhi.rahuKalam)));
    });

    test('TEST 7: Karana transition contains real Tamil names and dynamic timing without placeholder indices', () {
      final dt = DateTime(2026, 9, 5, 12, 30);
      final res = DailyCalendarEngine.calculate(targetDate: dt);

      // Must not contain hardcoded placeholder 'Index'
      expect(res.karanaTransition.previousName.contains('Index'), false);
      expect(res.karanaTransition.nextName.contains('Index'), false);

      // Must contain real Tamil names
      expect(res.karanaTransition.currentName.isNotEmpty, true);
      expect(res.karanaTransition.previousName.isNotEmpty, true);
      expect(res.karanaTransition.nextName.isNotEmpty, true);

      // Must contain dynamic timing (e.g. 'இன்று ... வரை')
      expect(res.karanaTransition.currentTiming.contains('வரை'), true);
      expect(res.karanaTransition.nextTiming.contains('முதல்'), true);
    });

    test('TEST 8: September 6, 2026 Dindigul Reference Panchangam Exact Match', () {
      final dt = DateTime(2026, 9, 6);
      final res = DailyCalendarEngine.calculate(
        targetDate: dt,
        latitude: 10.3626,
        longitude: 77.9920,
        utcOffsetHours: 5.5,
      );

      // Sunrise: 06:08 AM, Sunset: 06:24 PM or 06:25 PM
      expect(res.sunriseStr, '06:08 AM');
      expect(res.sunsetStr.contains('06:2'), true);

      // Tithi: Krishna Dashami until ~07:30 PM (ref: 7:29 PM)
      expect(res.tithiNameTa, 'தசமி');
      expect(res.tithiTransition.currentName, contains('தசமி'));
      expect(res.tithiTransition.currentTiming, contains('07:30 PM'));
      expect(res.tithiTransition.nextName, 'ஏகாதசி');

      // Nakshatra: Thiruvathirai until ~07:53 PM (ref: 7:52 PM), next Punarvasu
      expect(res.nakshatraNameTa, 'திருவாதிரை');
      expect(res.nakshatraTransition.currentTiming, contains('07:53 PM'));
      expect(res.nakshatraTransition.nextName, 'புனர்பூசம்');

      // Nama Yoga: Siddhi until ~09:45 AM (ref: 9:45 AM), next Vyatipata
      expect(res.yogaNameTa, 'சித்தி');
      expect(res.yogaTransition.currentTiming, contains('09:45 AM'));
      expect(res.yogaTransition.nextName, 'வியதீபாதம்');

      // Karana: Vanija until 08:42 AM (ref: 8:42 AM), next Bhadra until ~07:30 PM, next Bava
      expect(res.karanaNameTa, 'வனசை');
      expect(res.karanaTransition.currentTiming, contains('08:42 AM'));
      expect(res.karanaTransition.nextName, contains('பத்திரை'));
      expect(res.karanaTransition.nextName, contains('பவம்'));
    });

    test('TEST 9: September 7, 2026 (Tomorrow) Panchangam Exact Match', () {
      final dt = DateTime(2026, 9, 7);
      final res = DailyCalendarEngine.calculate(
        targetDate: dt,
        latitude: 10.3626,
        longitude: 77.9920,
        utcOffsetHours: 5.5,
      );

      // Sunrise: 06:08 AM
      expect(res.sunriseStr, '06:08 AM');

      // Tithi: Krishna Ekadashi until ~05:05 PM (ref: 5:04 PM), next Dvadashi
      expect(res.tithiNameTa, 'ஏகாதசி');
      expect(res.tithiTransition.currentTiming, contains('05:05 PM'));
      expect(res.tithiTransition.nextName, 'துவாதசி');

      // Nakshatra: Punarvasu until ~06:14 PM (ref: 6:14 PM), next Pushya
      expect(res.nakshatraNameTa, 'புனர்பூசம்');
      expect(res.nakshatraTransition.currentTiming, contains('06:14 PM'));
      expect(res.nakshatraTransition.nextName, 'பூசம்');

      // Nama Yoga: Vyatipata until ~06:41 AM (ref: 6:41 AM), next Variyan
      expect(res.yogaNameTa, 'வியதீபாதம்');
      expect(res.yogaTransition.currentTiming, contains('06:41 AM'));
      expect(res.yogaTransition.nextName, 'வரீயான்');

      // Karana: Bava until 06:17 AM (ref: 6:17 AM), next Balava until 05:05 PM, next Kaulava
      expect(res.karanaNameTa, 'பவம்');
      expect(res.karanaTransition.currentTiming, contains('06:17 AM'));
      expect(res.karanaTransition.nextName, contains('பாலவம்'));
    });

    test('TEST 10: Sunday Nalla Neram and Gowri order verification (Matching Page 151)', () {
      final sunday = DateTime(2026, 9, 6); // Sunday
      final res = DailyCalendarEngine.calculate(targetDate: sunday);

      // Sunday Morning Nalla Neram must be 07:30 AM - 09:00 AM, NOT 07:00 AM - 10:00 AM
      expect(res.morningNallaNeram, 'காலை 07:30 AM - 09:00 AM');
      expect(res.morningNallaNeram.contains('10:00'), false);
      expect(res.morningNallaNeram.contains('07:30 AM - 09:00 AM'), true);

      // Sunday Evening Nalla Neram must be 02:00 PM - 03:00 PM per handwritten table
      expect(res.eveningNallaNeram, 'மாலை 02:00 PM - 03:00 PM');

      // Nalla Neram sunrise-based approximation note
      expect(res.nallaNeramNote, contains('குறிப்பு: மேற்கண்ட நேரம் தோராயமானது'));

      // Sunday Day Gowri progression: உத்தி, அமிர்தம், ரோகம், லாபம், தனம், சுகம், சோரம், விஷம்
      final dayGowriNames = res.dayGowriPeriods.map((p) => p.nameTa).toList();
      expect(dayGowriNames, ['உத்தி', 'அமிர்தம்', 'ரோகம்', 'லாபம்', 'தனம்', 'சுகம்', 'சோரம்', 'விஷம்']);

      // 1st period must be உத்தி (சுபம்)
      expect(res.dayGowriPeriods[0].nameTa, 'உத்தி');
      expect(res.dayGowriPeriods[0].isGood, true);

      // 6th period must be சுகம் (சுபம்)
      expect(res.dayGowriPeriods[5].nameTa, 'சுகம்');
      expect(res.dayGowriPeriods[5].isGood, true);

      // 7th period must be சோரம் (அசுபம்)
      expect(res.dayGowriPeriods[6].nameTa, 'சோரம்');
      expect(res.dayGowriPeriods[6].isGood, false);

      // 8th period must be விஷம் (அசுபம்)
      expect(res.dayGowriPeriods[7].nameTa, 'விஷம்');
      expect(res.dayGowriPeriods[7].isGood, false);

      // Sunday Night Gowri progression matching Page 151: தனம், சுகம், சோரம், விஷம், உத்தி, அமிர்தம், ரோகம், லாபம்
      final nightGowriNames = res.nightGowriPeriods.map((p) => p.nameTa).toList();
      expect(nightGowriNames, ['தனம்', 'சுகம்', 'சோரம்', 'விஷம்', 'உத்தி', 'அமிர்தம்', 'ரோகம்', 'லாபம்']);
      expect(res.nightGowriPeriods[0].isGood, true); // தனம்
      expect(res.nightGowriPeriods[3].isGood, false); // விஷம்
      expect(res.nightGowriPeriods[7].isGood, true); // லாபம்

      // Saturday (Sep 12, 2026) Gowri verification matching Page 151
      final saturday = DateTime(2026, 9, 12);
      final satRes = DailyCalendarEngine.calculate(targetDate: saturday);
      expect(satRes.dayGowriPeriods.map((p) => p.nameTa).toList(),
          ['சோரம்', 'உத்தி', 'விஷம்', 'அமிர்தம்', 'ரோகம்', 'லாபம்', 'தனம்', 'சுகம்']);
      expect(satRes.nightGowriPeriods.map((p) => p.nameTa).toList(),
          ['லாபம்', 'தனம்', 'சுகம்', 'சோரம்', 'உத்தி', 'விஷம்', 'அமிர்தம்', 'ரோகம்']);
    });

    test('TEST 11: Authentic 27-count Nendhiram & Jeevan verification', () {
      // In early Avani, Sun is in Magha (index 9)
      // When Moon is in Swati (index 14): distance k = (14 - 9) + 1 = 6 -> Netram 1, Jeevan 1/2
      final dtAvani = DateTime(2026, 8, 18);
      final resAvani = DailyCalendarEngine.calculate(targetDate: dtAvani);
      expect(resAvani.nendhiramTa, contains('1 நேந்திரம்'));
      expect(resAvani.jeevanTa, contains('½ ஜீவன்'));

      // Reference test for Sep 7, 2026 (Panchangam book exact match: N=1, J=1/2)
      final dtSep7 = DateTime(2026, 9, 7);
      final resSep7 = DailyCalendarEngine.calculate(targetDate: dtSep7);
      expect(resSep7.nendhiramTa, contains('1 நேந்திரம்'));
      expect(resSep7.jeevanTa, contains('½ ஜீவன்'));

      // Reference test for Sep 8, 2026 (Panchangam book: Pushya, N=0, J=1/2)
      final dtSep8 = DateTime(2026, 9, 8);
      final resSep8 = DailyCalendarEngine.calculate(targetDate: dtSep8);
      expect(resSep8.nendhiramTa, contains('0 நேந்திரம்'));
      expect(resSep8.jeevanTa, contains('½ ஜீவன்'));

      // Reference test for Aug 24, 2026 (Panchangam book: Purvashada, N=2, J=1)
      final dtAug24 = DateTime(2026, 8, 24);
      final resAug24 = DailyCalendarEngine.calculate(targetDate: dtAug24);
      expect(resAug24.nendhiramTa, contains('2 நேந்திரம்'));
      expect(resAug24.jeevanTa, contains('1 ஜீவன்'));
    });

    test('TEST 12: Transit Lagna progression continuously covers 24h from Sunrise matching Sidereal Ascendant', () {
      final dt = DateTime(2026, 8, 26);
      final res = DailyCalendarEngine.calculate(targetDate: dt);

      // Covers all 12 Zodiac Rasis continuously across 24 hours from sunrise
      expect(res.transitLagnas.length, greaterThanOrEqualTo(12));
      expect(res.currentTransitLagna.isNotEmpty, true);
      expect(res.transitLagnas.first.startTime, res.sunriseTime);
      expect(res.transitLagnas.last.endTime, res.sunriseTime.add(const Duration(hours: 24)));

      // 1st period starts with the Sunrise Sidereal Ascendant Rasi and advances sequentially
      final sunRasiIdx = res.rawPlanets['Sun']!.rasiIndex;
      expect(res.transitLagnas.first.rasiIndex, sunRasiIdx);
      for (int i = 0; i < res.transitLagnas.length; i++) {
        expect(res.transitLagnas[i].rasiIndex, (sunRasiIdx + i) % 12);
        if (i > 0) {
          expect(res.transitLagnas[i].startTime, res.transitLagnas[i - 1].endTime);
        }
      }
    });

    test('TEST 13: Complete 7-Day Date-Wise Nalla Neram Verification', () {
      // 1. Sunday (Sep 6, 2026)
      final sun1 = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 6));
      expect(sun1.weekdayTa, 'ஞாயிறு');
      expect(sun1.morningNallaNeram, 'காலை 07:30 AM - 09:00 AM');
      expect(sun1.morningNallaNeram.contains('10:00'), false);
      expect(sun1.eveningNallaNeram, 'மாலை 02:00 PM - 03:00 PM');
      expect(sun1.nallaNeramNote, contains('குறிப்பு: மேற்கண்ட நேரம் தோராயமானது'));

      // 2. Monday (Sep 7, 2026)
      final mon = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 7));
      expect(mon.weekdayTa, 'திங்கள்');
      expect(mon.morningNallaNeram, 'காலை 06:00 AM - 07:00 AM');
      expect(mon.eveningNallaNeram, 'பகல் 12:00 PM - 01:30 PM');

      // 3. Tuesday (Sep 8, 2026)
      final tue = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 8));
      expect(tue.weekdayTa, 'செவ்வாய்');
      expect(tue.morningNallaNeram, 'காலை 10:30 AM - 11:00 AM');
      expect(tue.eveningNallaNeram, 'மாலை 05:30 PM - 06:00 PM');

      // 4. Wednesday (Sep 9, 2026)
      final wed = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 9));
      expect(wed.weekdayTa, 'புதன்');
      expect(wed.marriageWarning, isNull);
      expect(wed.morningNallaNeram, 'காலை 09:00 AM - 10:00 AM');
      expect(wed.eveningNallaNeram, 'பகல் 01:30 PM - 03:00 PM, மாலை 04:30 PM - 06:00 PM');

      // 5. Thursday (Sep 10, 2026)
      final thu = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 10));
      expect(thu.weekdayTa, 'வியாழன்');
      expect(thu.marriageWarning, isNull);
      expect(thu.morningNallaNeram, 'காலை 09:00 AM - 10:30 AM');
      expect(thu.morningNallaNeram.contains('திருமணத்தை தவிர்க்க'), false);
      expect(thu.eveningNallaNeram, 'பகல் 01:00 PM - 01:30 PM, மாலை 04:30 PM - 06:00 PM');

      // 6. Friday (Sep 11, 2026)
      final fri = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 11));
      expect(fri.weekdayTa, 'வெள்ளி');
      expect(fri.morningNallaNeram, 'காலை 06:00 AM - 07:30 AM');
      expect(fri.eveningNallaNeram, 'பகல் 01:00 PM - 01:30 PM, மாலை 05:00 PM - 06:00 PM');

      // 7. Saturday (Sep 12, 2026)
      final sat = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 12));
      expect(sat.weekdayTa, 'சனி');
      expect(sat.morningNallaNeram, 'காலை 10:30 AM - 12:00 PM');
      expect(sat.eveningNallaNeram, 'மாலை 05:00 PM - 06:00 PM');

      // Another Sunday (Sep 13, 2026) to test multiple dates
      final sun2 = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 9, 13));
      expect(sun2.weekdayTa, 'ஞாயிறு');
      expect(sun2.morningNallaNeram, 'காலை 07:30 AM - 09:00 AM');
      expect(sun2.morningNallaNeram.contains('10:00'), false);
      expect(sun2.eveningNallaNeram, 'மாலை 02:00 PM - 03:00 PM');
    });

    test('TEST 14: Confirmed Tamil Date Validation Cases (Uniform 12-Month Mapping)', () {
      // Case 1: 04-08-1998 -> Aadi 19 (Aadi starts July 17: 15 + 4 = 19)
      final case1 = DailyCalendarEngine.calculate(targetDate: DateTime(1998, 8, 4));
      expect(case1.tamilMonth, equals('ஆடி'));
      expect(case1.tamilDay, equals(19));
      expect(case1.tamilDateFormatted, equals('ஆடி - 19'));

      // Case 2: 21 October -> Aippasi 4 uniformly across years (Aippasi starts Oct 18)
      for (final y in [1998, 2020, 2024, 2025, 2026]) {
        final case2 = DailyCalendarEngine.calculate(targetDate: DateTime(y, 10, 21));
        expect(case2.tamilMonth, equals('ஐப்பசி'));
        expect(case2.tamilDay, equals(4));
        expect(case2.tamilDateFormatted, equals('ஐப்பசி - 4'));
      }

      // First & Last day boundaries across all 12 Tamil months (2026-2027)
      final transitions = [
        (DateTime(2026, 4, 14), 'சித்திரை', 1),
        (DateTime(2026, 5, 14), 'சித்திரை', 31),
        (DateTime(2026, 5, 15), 'வைகாசி', 1),
        (DateTime(2026, 6, 14), 'வைகாசி', 31),
        (DateTime(2026, 6, 15), 'ஆனி', 1),
        (DateTime(2026, 7, 16), 'ஆனி', 32),
        (DateTime(2026, 7, 17), 'ஆடி', 1),
        (DateTime(2026, 8, 17), 'ஆடி', 32),
        (DateTime(2026, 8, 18), 'ஆவணி', 1),
        (DateTime(2026, 9, 17), 'ஆவணி', 31),
        (DateTime(2026, 9, 18), 'புரட்டாசி', 1),
        (DateTime(2026, 10, 17), 'புரட்டாசி', 30),
        (DateTime(2026, 10, 18), 'ஐப்பசி', 1),
        (DateTime(2026, 11, 16), 'ஐப்பசி', 30),
        (DateTime(2026, 11, 17), 'கார்த்திகை', 1),
        (DateTime(2026, 12, 15), 'கார்த்திகை', 29),
        (DateTime(2026, 12, 16), 'மார்கழி', 1),
        (DateTime(2027, 1, 14), 'மார்கழி', 30),
        (DateTime(2027, 1, 15), 'தை', 1),
        (DateTime(2027, 2, 12), 'தை', 29),
        (DateTime(2027, 2, 13), 'மாசி', 1),
        (DateTime(2027, 3, 14), 'மாசி', 30),
        (DateTime(2027, 3, 15), 'பங்குனி', 1),
        (DateTime(2027, 4, 13), 'பங்குனி', 30),
        // Leap year Feb 13 - Mar 14 (2028) -> Maasi has 31 days
        (DateTime(2028, 2, 13), 'மாசி', 1),
        (DateTime(2028, 2, 29), 'மாசி', 17),
        (DateTime(2028, 3, 14), 'மாசி', 31),
        (DateTime(2028, 3, 15), 'பங்குனி', 1),
      ];
      for (final t in transitions) {
        final res = DailyCalendarEngine.calculate(targetDate: t.$1);
        expect(res.tamilMonth, equals(t.$2), reason: 'Failed for ${t.$1}');
        expect(res.tamilDay, equals(t.$3), reason: 'Failed for ${t.$1}');
      }
    });

    test('TEST 15: Wednesday Marriage Warning Verification (Only on Wednesday)', () {
      // Test across a full 7-day week
      final wednesday = DateTime(2026, 9, 9);
      final thu = DateTime(2026, 9, 10);
      final fri = DateTime(2026, 9, 11);
      final sat = DateTime(2026, 9, 12);
      final sun = DateTime(2026, 9, 13);
      final mon = DateTime(2026, 9, 14);
      final tue = DateTime(2026, 9, 15);

      // 1. Wednesday: MUST NOT display "புதன்கிழமை அன்று திருமணத்தை தவிர்க்க" (marriageWarning is null)
      final wedRes = DailyCalendarEngine.calculate(targetDate: wednesday);
      expect(wedRes.weekdayTa, equals('புதன்'));
      expect(wedRes.marriageWarning, isNull);

      // 2. Thursday: MUST NOT display warning and MUST have null marriageWarning
      final thuRes = DailyCalendarEngine.calculate(targetDate: thu);
      expect(thuRes.weekdayTa, equals('வியாழன்'));
      expect(thuRes.marriageWarning, isNull);
      expect(thuRes.morningNallaNeram.contains('திருமணத்தை தவிர்க்க'), isFalse);
      expect(thuRes.nallaNeramNote.contains('வியாழன்'), isFalse);

      // 3. Other weekdays: MUST NOT display the warning
      for (final d in [fri, sat, sun, mon, tue]) {
        final res = DailyCalendarEngine.calculate(targetDate: d);
        expect(res.marriageWarning, isNull);
        expect(res.morningNallaNeram.contains('திருமணத்தை தவிர்க்க'), isFalse);
        expect(res.eveningNallaNeram.contains('திருமணத்தை தவிர்க்க'), isFalse);
      }

      // 4. Multiple Wednesdays across different months and years: all must have null marriageWarning
      final otherWednesdays = [
        DateTime(2024, 1, 3),
        DateTime(2025, 6, 18),
        DateTime(2026, 10, 7),
        DateTime(2026, 10, 14),
        DateTime(2026, 10, 21),
      ];
      for (final w in otherWednesdays) {
        final res = DailyCalendarEngine.calculate(targetDate: w);
        expect(res.weekdayTa, equals('புதன்'));
        expect(res.marriageWarning, isNull);
      }
    });

    test('TEST 14: 11 October 2026 Sandhitra/Chandrashtama Rasi displays Meenam (Pisces)', () {
      final oct11 = DateTime(2026, 10, 11);
      final res = DailyCalendarEngine.calculate(
        targetDate: oct11,
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
      );

      // Verify Chandrashtama Rasi displays Meenam (Pisces)
      expect(res.chandrashtamaRasiTa, contains('மீனம்'));
      expect(res.chandrashtamaRasiTa, contains('Pisces'));

      // Verify Chandrashtama Nakshatras for Meenam
      expect(res.chandrashtamaNakshatrasTa, contains('பூரட்டாதி'));
      expect(res.chandrashtamaNakshatrasTa, contains('உத்தரட்டாதி'));
      expect(res.chandrashtamaNakshatrasTa, contains('ரேவதி'));

      // Verify adjacent dates transition consistency
      final oct10 = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 10, 10));
      expect(oct10.chandrashtamaRasiTa, contains('கும்பம்')); // Aquarius before Libra entry

      final oct12 = DailyCalendarEngine.calculate(targetDate: DateTime(2026, 10, 12));
      expect(oct12.chandrashtamaRasiTa, contains('மீனம்')); // Pisces while Moon is in Libra

      // Verify other fields remain completely intact
      expect(res.englishDate, '11 / 10 / 2026');
      expect(res.weekdayTa, 'ஞாயிறு');
      expect(res.weekdayEn, 'Sunday');
      expect(res.nakshatraNameTa, 'சித்திரை');
      expect(res.tithiNameTa, isNotEmpty);
      expect(res.yogaNameTa, isNotEmpty);
      expect(res.karanaNameTa, isNotEmpty);
    });

    test('TEST 16: Transit Lagna integrates General Panchangam Nakshatra Pada & handles transitions', () {
      // Dec 13, 2026: verify all 12 Transit Lagna windows remain unchanged & map to AadhiAnthaNazhigaiCalculator Padas
      final targetDate = DateTime(2026, 12, 13);
      final res = DailyCalendarEngine.calculate(
        targetDate: targetDate,
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
      );

      expect(res.transitLagnas.length, greaterThanOrEqualTo(12));
      expect(res.currentTransitLagnaPada, isNotNull);
      expect(res.currentTransitLagnaPada, isNotEmpty);
      expect(res.transitLagnaPadaWarning, isNull);

      int totalMidDayPadaTransitions = 0;
      for (int i = 0; i < res.transitLagnas.length; i++) {
        final lagna = res.transitLagnas[i];
        // Sidereal Ascendant duration is positive and sums continuously to 24h
        expect(lagna.endTime.isAfter(lagna.startTime), true);
        expect(lagna.nakshatraPadas, isNotEmpty);
        expect(lagna.padaWarning, isNull);

        // Verify continuous coverage across [lagna.startTime, lagna.endTime] with no gaps
        expect(lagna.nakshatraPadas.first.startTime, lagna.startTime);
        expect(lagna.nakshatraPadas.last.endTime, lagna.endTime);

        if (lagna.nakshatraPadas.length > 1) {
          totalMidDayPadaTransitions++;
          for (int k = 0; k < lagna.nakshatraPadas.length - 1; k++) {
            expect(lagna.nakshatraPadas[k].endTime, lagna.nakshatraPadas[k + 1].startTime);
          }
        }

        // Verify midpoint of each Pada interval agrees with General Panchangam (AadhiAnthaNazhigaiCalculator)
        for (final seg in lagna.nakshatraPadas) {
          expect(seg.pada >= 1 && seg.pada <= 4, true);
          final midTime = seg.startTime.add(
            Duration(milliseconds: seg.endTime.difference(seg.startTime).inMilliseconds ~/ 2),
          );
          final smMid = SwissEphemerisCalculator.calculateSunMoonSidereal(midTime, utcOffsetHours: 5.5);
          final nakIdxMid = ((smMid.moon % 360.0 + 360.0) % 360.0 / (360.0 / 27.0)).floor() % 27;
          final aadhi = AadhiAnthaNazhigaiCalculator.calculate(
            moonLongitude: smMid.moon,
            nakshatraNameTa: AstrologyCalculator.nakshatrasTa[nakIdxMid],
            birthDateTime: midTime,
            utcOffsetHours: 5.5,
          );
          expect(seg.nakshatraNameTa, aadhi.nakshatraNameTa);
          // Pada must come from General Panchangam timeline, NOT derived from Lagna Rasi
          expect(seg.nakshatraIndex, nakIdxMid);
        }
      }

      // Over a full 24h day, Moon traverses ~4 Padas (~6h each), so multiple 2h Lagna slots experience a Pada change
      expect(totalMidDayPadaTransitions, greaterThanOrEqualTo(2));

      // Verify changing selected date updates both Transit Lagna and Nakshatra Pada data
      final nextDayRes = DailyCalendarEngine.calculate(
        targetDate: DateTime(2026, 12, 16),
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
      );
      expect(nextDayRes.transitLagnas.first.nakshatraPadas.first.nakshatraNameTa, isNot(equals(res.transitLagnas.first.nakshatraPadas.first.nakshatraNameTa)));
    });

    test('TEST 17: Missing or unavailable Nakshatra Pada timing produces explicit warning without guessing', () {
      final res = DailyCalendarEngine.calculate(
        targetDate: DateTime(2026, 12, 13),
        nakshatraPadaTimelineOverride: const [],
      );

      expect(res.transitLagnas.length, greaterThanOrEqualTo(12));
      expect(res.currentTransitLagnaPada, isNull);
      expect(res.transitLagnaPadaWarning, DailyCalendarEngine.missingPadaTimingWarning);

      for (final lagna in res.transitLagnas) {
        expect(lagna.nakshatraPadas, isEmpty);
        expect(lagna.padaWarning, DailyCalendarEngine.missingPadaTimingWarning);
      }
    });

    testWidgets('TEST 18: DailyCalendarScreen displays Nakshatra Pada under Transit Lagna and renders warning when unavailable', (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final sampleDate = DateTime(2026, 12, 13);
      // DailyCalendarScreen defaults to Dindigul (10.3626, 77.9920, 5.5) when AuthService.currentUser is null
      final normalData = DailyCalendarEngine.calculate(
        targetDate: sampleDate,
        latitude: 10.3626,
        longitude: 77.9920,
        utcOffsetHours: 5.5,
      );
      final firstLagna = normalData.transitLagnas.first;
      final firstPadaLabel = firstLagna.nakshatraPadas.first.labelTa;

      await tester.pumpWidget(
        MaterialApp(
          home: DailyCalendarScreen(initialDate: sampleDate),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('கோச்சார லக்னம் (Transit Lagna)'), findsOneWidget);
      expect(find.textContaining('நட்சத்திர பாதம்: ${normalData.currentTransitLagnaPada}'), findsOneWidget);
      expect(find.text(firstPadaLabel), findsWidgets);

      // Now verify missing Pada timing warning renders cleanly on DailyCalendarScreen
      await tester.pumpWidget(
        MaterialApp(
          home: DailyCalendarScreen(
            key: const ValueKey('warning'),
            initialDate: sampleDate,
            calculatorOverride: ({
              required DateTime targetDate,
              required double latitude,
              required double longitude,
              required double utcOffsetHours,
            }) =>
                DailyCalendarEngine.calculate(
              targetDate: targetDate,
              latitude: latitude,
              longitude: longitude,
              utcOffsetHours: utcOffsetHours,
              nakshatraPadaTimelineOverride: const [],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text(DailyCalendarEngine.missingPadaTimingWarning), findsWidgets);
    });

    test('TEST 19: Daily Calendar Transit Lagna matches Daily Transit Chart Ascendant across times, transitions, and locations', () {
      final refCases = <({DateTime dt, double lat, double lon, double tz, String label})>[
        (dt: DateTime(2026, 12, 13, 6, 25), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 13 sunrise+3m'),
        (dt: DateTime(2026, 12, 13, 8, 31), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 13 08:31 AM'),
        (dt: DateTime(2026, 12, 13, 9, 26), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 13 09:26 AM'),
        (dt: DateTime(2026, 12, 13, 14, 45), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 13 afternoon'),
        (dt: DateTime(2026, 12, 13, 21, 15), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 13 night'),
        (dt: DateTime(2026, 12, 13, 2, 30), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 13 pre-sunrise'),
        (dt: DateTime(2026, 12, 15, 9, 7), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 15 09:07 AM'),
        (dt: DateTime(2026, 12, 15, 10, 20), lat: 13.0827, lon: 80.2707, tz: 5.5, label: 'Chennai Dec 15 10:20 AM'),
        (dt: DateTime(2026, 12, 13, 8, 40), lat: 19.0760, lon: 72.8777, tz: 5.5, label: 'Mumbai 08:40 AM'),
        (dt: DateTime(2026, 6, 15, 11, 20), lat: 10.3626, lon: 77.9920, tz: 5.5, label: 'Dindigul June'),
      ];

      for (final c in refCases) {
        final actualDaily = DailyCalendarEngine.calculate(
          targetDate: c.dt,
          latitude: c.lat,
          longitude: c.lon,
          utcOffsetHours: c.tz,
          transitLagnaNow: c.dt,
        );
        final expectedChartLagna = actualDaily.rawPlanets['Lagna']!;

        expect(actualDaily.transitLagnas.length, greaterThanOrEqualTo(12), reason: c.label);
        expect(expectedChartLagna.symbol, 'Asc', reason: c.label);
        expect(
          actualDaily.currentTransitLagna,
          '${expectedChartLagna.rasiNameTa} (${expectedChartLagna.rasiNameEn})',
          reason: '${c.label}: Transit Lagna banner must match Daily Transit Chart Ascendant',
        );

        if (!c.dt.isBefore(actualDaily.sunriseTime)) {
          final currentRows = actualDaily.transitLagnas.where((p) => p.isCurrent).toList();
          expect(currentRows.length, 1, reason: c.label);
          expect(currentRows.single.rasiIndex, expectedChartLagna.rasiIndex, reason: c.label);
          expect(currentRows.single.rasiNameTa, expectedChartLagna.rasiNameTa, reason: c.label);
        }
      }

      // Verify transition consistency across all intervals of a full Vedic day (Chennai)
      final base = DailyCalendarEngine.calculate(
        targetDate: DateTime(2026, 11, 15, 12, 0),
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
        transitLagnaNow: DateTime(2026, 11, 15, 12, 0),
      );
      for (final period in base.transitLagnas) {
        final midMs = period.endTime.difference(period.startTime).inMilliseconds ~/ 2;
        final inside = period.startTime.add(Duration(milliseconds: midMs));
        final beforeEnd = period.endTime.subtract(const Duration(seconds: 5));
        for (final probe in [inside, beforeEnd]) {
          final calcAtProbe = DailyCalendarEngine.calculate(
            targetDate: probe,
            latitude: 13.0827,
            longitude: 80.2707,
            utcOffsetHours: 5.5,
            transitLagnaNow: probe,
          );
          final chartLagna = calcAtProbe.rawPlanets['Lagna']!;
          expect(calcAtProbe.currentTransitLagna, '${chartLagna.rasiNameTa} (${chartLagna.rasiNameEn})');
          expect(chartLagna.rasiIndex, period.rasiIndex);
        }
      }
    });

    testWidgets('TEST 20: DailyCalendarScreen renders matching Transit Lagna banner and active row with Daily Transit Chart', (tester) async {
      tester.view.physicalSize = const Size(900, 2200);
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

      final chennaiUser = UserModel(
        id: 'test_chennai_daily',
        name: 'Test User',
        mobile: '+919876543210',
        gender: 'Male',
        dob: '2026-12-13',
        timeOfBirth: '08:31 AM',
        placeOfBirth: 'Chennai',
        city: 'Chennai',
        state: 'Tamil Nadu',
        country: 'India',
        zodiac: 'Makaram',
        nakshatra: 'Thiruvonam',
        lagna: 'Dhanusu',
        walletBalance: 0,
        profilePhoto: '',
        latitude: 13.0827,
        longitude: 80.2707,
        timezone: 5.5,
      );
      AuthService.updateCurrentUser(chennaiUser);

      final targetDt = DateTime(2026, 12, 13, 8, 31);
      final expectedData = DailyCalendarEngine.calculate(
        targetDate: targetDt,
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
        transitLagnaNow: targetDt,
      );
      final chartLagna = expectedData.rawPlanets['Lagna']!;
      expect(expectedData.currentTransitLagna, '${chartLagna.rasiNameTa} (${chartLagna.rasiNameEn})');

      await tester.pumpWidget(
        MaterialApp(
          home: DailyCalendarScreen(initialDate: targetDt),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.text('நடப்பு கோச்சார லக்னம்: ${chartLagna.rasiNameTa} (${chartLagna.rasiNameEn})'),
        findsOneWidget,
      );
    });

    testWidgets('TEST 21: Daily Transit Chart Asc and Transit Lagna section both show மகரம் on Dec 15 10:20 AM & sync dynamically', (tester) async {
      tester.view.physicalSize = const Size(900, 2200);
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

      final chennaiUser = UserModel(
        id: 'test_dec15_chart',
        name: 'Test User',
        mobile: '+919876543210',
        gender: 'Male',
        dob: '2026-12-15',
        timeOfBirth: '10:20 AM',
        placeOfBirth: 'Chennai',
        city: 'Chennai',
        state: 'Tamil Nadu',
        country: 'India',
        zodiac: 'Kumbam',
        nakshatra: 'Avittam',
        lagna: 'Makaram',
        walletBalance: 0,
        profilePhoto: '',
        latitude: 13.0827,
        longitude: 80.2707,
        timezone: 5.5,
      );
      AuthService.updateCurrentUser(chennaiUser);

      // 1. Screenshot scenario: Dec 15, 2026 10:20 AM Chennai
      final dec15Morning = DateTime(2026, 12, 15, 10, 20);
      final calDec15 = DailyCalendarEngine.calculate(
        targetDate: dec15Morning,
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
        transitLagnaNow: dec15Morning,
      );

      // Both Daily Transit Chart and Transit Lagna banner/active row show மகரம் (9) ~08:40 AM - 10:33 AM
      expect(calDec15.rawPlanets['Lagna']!.rasiIndex, 9);
      expect(calDec15.rawPlanets['Lagna']!.rasiNameTa, 'மகரம்');
      expect(calDec15.rawPlanets['Lagna']!.symbol, 'Asc');
      expect(calDec15.currentTransitLagna, 'மகரம் (Capricorn)');
      final activeRows = calDec15.transitLagnas.where((p) => p.isCurrent).toList();
      expect(activeRows.length, 1);
      expect(activeRows.single.rasiIndex, 9);
      expect(activeRows.single.rasiNameTa, 'மகரம்');
      expect(!dec15Morning.isBefore(activeRows.single.startTime) && dec15Morning.isBefore(activeRows.single.endTime), isTrue);

      // Existing sunrise planet placements remain untouched
      expect(calDec15.rawPlanets['Sun']!.rasiNameTa, 'விருச்சிகம்');
      expect(calDec15.rawPlanets['Moon']!.rasiNameTa, 'கும்பம்');
      expect(calDec15.rawPlanets['Rahu']!.rasiNameTa, 'மகரம்');
      expect(calDec15.rawPlanets['Ketu']!.rasiNameTa, 'கடகம்');
      expect(calDec15.rawPlanets['Venus']!.rasiNameTa, 'துலாம்');
      expect(calDec15.rawPlanets['Saturn']!.rasiNameTa, 'மீனம்');
      expect(calDec15.rawPlanets['Mandi']!.rasiNameTa, 'மிதுனம்');

      // 2. Render DailyCalendarScreen with deterministic calculatorOverride for dec15Morning
      await tester.pumpWidget(
        MaterialApp(
          home: DailyCalendarScreen(
            initialDate: dec15Morning,
            calculatorOverride: ({
              required DateTime targetDate,
              required double latitude,
              required double longitude,
              required double utcOffsetHours,
            }) =>
                DailyCalendarEngine.calculate(
              targetDate: targetDate,
              latitude: latitude,
              longitude: longitude,
              utcOffsetHours: utcOffsetHours,
              transitLagnaNow: dec15Morning,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify Daily Transit Chart has red 'Asc' in மகரம் AND Transit Lagna banner displays மகரம்
      final rasiChartFinder = find.byType(SouthIndianRasiChart);
      await tester.ensureVisible(rasiChartFinder);
      await tester.pump();

      final ascFinder = find.descendant(of: rasiChartFinder, matching: find.text('Asc'));
      expect(ascFinder, findsOneWidget);

      final makaramLabel = find.descendant(of: rasiChartFinder, matching: find.text('மகரம்'));
      final dhanusuLabel = find.descendant(of: rasiChartFinder, matching: find.text('தனுசு'));
      final rahuLabel = find.descendant(of: rasiChartFinder, matching: find.text('ரா'));
      expect(makaramLabel, findsOneWidget);
      expect(dhanusuLabel, findsOneWidget);
      expect(rahuLabel, findsOneWidget);

      final ascCenter = tester.getCenter(ascFinder);
      final makaramCenter = tester.getCenter(makaramLabel);
      final dhanusuCenter = tester.getCenter(dhanusuLabel);
      final rahuCenter = tester.getCenter(rahuLabel);
      expect((ascCenter - makaramCenter).distance < (ascCenter - dhanusuCenter).distance, isTrue);
      expect((ascCenter - rahuCenter).distance < 60.0, isTrue);

      final transitSectionContainer = find
          .ancestor(
            of: find.text('கோச்சார லக்னம் (Transit Lagna)'),
            matching: find.byType(Container),
          )
          .first;
      expect(
        find.descendant(
          of: transitSectionContainer,
          matching: find.text('நடப்பு கோச்சார லக்னம்: மகரம் (Capricorn)'),
        ),
        findsOneWidget,
      );
      final activeRowContainer = find
          .ancestor(
            of: find.text(activeRows.single.timeRange),
            matching: find.byType(Container),
          )
          .first;
      expect(find.descendant(of: activeRowContainer, matching: find.text('மகரம் (Capricorn)')), findsOneWidget);
      expect(find.descendant(of: activeRowContainer, matching: find.text('தற்போது')), findsOneWidget);
      expect(find.descendant(of: transitSectionContainer, matching: find.text('தற்போது')), findsOneWidget);

      // 3. Verify both Daily Transit Chart & Transit Lagna move together when time or location changes
      final timesToCheck = [
        DateTime(2026, 12, 15, 6, 25), // விருச்சிகம்
        DateTime(2026, 12, 15, 7, 30), // தனுசு
        DateTime(2026, 12, 15, 9, 7),  // மகரம்
        DateTime(2026, 12, 15, 11, 0), // கும்பம்
      ];
      final Set<int> distinctRasis = {};
      for (final t in timesToCheck) {
        final resT = DailyCalendarEngine.calculate(
          targetDate: t,
          latitude: 13.0827,
          longitude: 80.2707,
          utcOffsetHours: 5.5,
          transitLagnaNow: t,
        );
        final lagna = resT.rawPlanets['Lagna']!;
        expect(resT.currentTransitLagna, '${lagna.rasiNameTa} (${lagna.rasiNameEn})');
        expect(resT.transitLagnas.singleWhere((p) => p.isCurrent).rasiIndex, lagna.rasiIndex);
        distinctRasis.add(lagna.rasiIndex);
      }
      expect(distinctRasis.length, 4);

      // Location shift (Mumbai vs Chennai at cusp time 08:45 AM IST: Chennai is மகரம், Mumbai is தனுசு)
      final cuspIst = DateTime(2026, 12, 15, 8, 45);
      final chennaiCusp = DailyCalendarEngine.calculate(
        targetDate: cuspIst,
        latitude: 13.0827,
        longitude: 80.2707,
        utcOffsetHours: 5.5,
        transitLagnaNow: cuspIst,
      );
      final mumbaiCusp = DailyCalendarEngine.calculate(
        targetDate: cuspIst,
        latitude: 19.0760,
        longitude: 72.8777,
        utcOffsetHours: 5.5,
        transitLagnaNow: cuspIst,
      );
      expect(chennaiCusp.rawPlanets['Lagna']!.rasiNameTa, 'மகரம்');
      expect(chennaiCusp.currentTransitLagna, 'மகரம் (Capricorn)');
      expect(chennaiCusp.transitLagnas.singleWhere((p) => p.isCurrent).rasiNameTa, 'மகரம்');
      expect(mumbaiCusp.rawPlanets['Lagna']!.rasiNameTa, 'தனுசு');
      expect(mumbaiCusp.currentTransitLagna, 'தனுசு (Sagittarius)');
      expect(mumbaiCusp.transitLagnas.singleWhere((p) => p.isCurrent).rasiNameTa, 'தனுசு');
    });
  });
}
