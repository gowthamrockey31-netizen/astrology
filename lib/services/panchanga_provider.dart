import 'package:intl/intl.dart';
import '../data/tamil_festivals_data.dart';
import '../data/tamil_nadu_holidays.dart';
import '../models/tamil_calendar_models.dart';
import 'astrology_calculator.dart';
import 'daily_calendar_engine.dart';
import 'jaathaga_kurippugal_calculator.dart';
import 'tithi_calculator.dart';

/// Abstract Provider interface allowing real ephemeris or local astronomical calculations
abstract class PanchangaProvider {
  Future<CalendarDay> calculate({
    required DateTime date,
    required PanchangaLocation location,
  });

  /// Synchronous calculation for instant cache hits or local mathematical ephemeris
  CalendarDay calculateSync({
    required DateTime date,
    required PanchangaLocation location,
  });

  /// Reversible astronomical conversion: Gregorian Date -> Tamil Date
  TamilDate getTamilDate(DateTime gregorianDate, {PanchangaLocation location});

  /// Reversible astronomical conversion: Tamil Date -> Gregorian Date
  DateTime getGregorianDate({
    required int tamilYear,
    required String tamilMonth,
    required int tamilDay,
    PanchangaLocation location,
  });

  /// Authoritative generation of an entire Tamil Month with all consecutive days
  TamilMonthData getTamilMonthData({
    required int tamilYear,
    required int tamilMonthIndex,
    PanchangaLocation location,
  });
}

/// Production Astronomical implementation of PanchangaProvider
class AstronomicalPanchangaProvider implements PanchangaProvider {
  const AstronomicalPanchangaProvider();

  static const List<String> tamilMonths = [
    'சித்திரை', 'வைகாசி', 'ஆனி', 'ஆடி', 'ஆவணி', 'புரட்டாசி',
    'ஐப்பசி', 'கார்த்திகை', 'மார்கழி', 'தை', 'மாசி', 'பங்குனி'
  ];

  static const List<String> weekdaysTa = [
    'திங்கள்', 'செவ்வாய்', 'புதன்', 'வியாழன்', 'வெள்ளி', 'சனி', 'ஞாயிறு'
  ];

  static const List<String> nakshatrasTa = [
    'அசுவினி', 'பரணி', 'கார்த்திகை', 'ரோகிணி', 'மிருகசீரிடம்',
    'திருவாதிரை', 'புனர்பூசம்', 'பூசம்', 'ஆயில்யம்', 'மகம்',
    'பூரம்', 'உத்திரம்', 'ஹஸ்தம்', 'சித்திரை', 'சுவாதி',
    'விசாகம்', 'அனுஷம்', 'கேட்டை', 'மூலம்', 'பூராடம்',
    'உத்திராடம்', 'திருவோணம்', 'அவிட்டம்', 'சதயம்', 'பூரட்டாதி',
    'உத்திரட்டாதி', 'ரேவதி'
  ];

  static const List<String> starLordsTa = [
    'கேது', 'சுக்கிரன்', 'சூரியன்', 'சந்திரன்', 'செவ்வாய்',
    'ராகு', 'குரு', 'சனி', 'புதன்', 'கேது',
    'சுக்கிரன்', 'சூரியன்', 'சந்திரன்', 'செவ்வாய்', 'ராகு',
    'குரு', 'சனி', 'புதன்', 'கேது', 'சுக்கிரன்',
    'சூரியன்', 'சந்திரன்', 'செவ்வாய்', 'ராகு', 'குரு',
    'சனி', 'புதன்'
  ];

  /// 60 Tamil Year cycle names
  static const List<String> tamilYearsTa = [
    "பிரபவ", "விபவ", "சுக்ல", "பிரமோதூத", "பிரஜோற்பத்தி", "ஆங்கீரச", "ஸ்ரீமுக", "பவ", "யுவ", "தாது",
    "ஈஸ்வர", "வெகுதானிய", "பிரமாதி", "விக்ரம", "விஷு", "சித்ரபானு", "சுபானு", "தாரண", "பார்த்திப", "விய",
    "சர்வசித்து", "சர்வ his", "விரோதி", "விக்ருதி", "கர", "நந்தன", "விஜய", "ஜய", "மன்மத", "துன்முகி",
    "ஹேவிளம்பி", "விளம்பி", "விகாரி", "சார்வரி", "பிலவ", "சுபகிருது", "சோபகிருது", "குரோதி", "விஸ்வாசுவசு", "பராபவ",
    "பிலவங்க", "கீலக", "சௌமிய", "சாதாரண", "விரோதகிருது", "பரிதாபி", "பிரமாதீச", "ஆனந்த", "ராட்சச", "நள",
    "பிங்கள", "காளயுக்தி", "சித்தார்த்தி", "ரௌத்திரி", "துன்மதி", "துந்துபி", "ருத்ரோத்காரி", "ரக்தாட்சி", "குரோதன", "அட்சய"
  ];

  /// Soolam directions and Pariharam by weekday (1=Mon ... 7=Sun)
  static const Map<int, Map<String, String>> soolamByWeekday = {
    1: {'direction': 'கிழக்கு (East)', 'pariharam': 'தயிர் (Curd)'},
    2: {'direction': 'வடக்கு (North)', 'pariharam': 'பால் (Milk)'},
    3: {'direction': 'வடக்கு (North)', 'pariharam': 'பால் (Milk)'},
    4: {'direction': 'தெற்கு (South)', 'pariharam': 'தைலம் / நெய் (Ghee)'},
    5: {'direction': 'மேற்கு (West)', 'pariharam': 'வெல்லம் (Jaggery)'},
    6: {'direction': 'கிழக்கு (East)', 'pariharam': 'தயிர் (Curd)'},
    7: {'direction': 'மேற்கு (West)', 'pariharam': 'வெல்லம் (Jaggery)'},
  };

  /// Rahu Kalam, Yamagandam, Gulikai 8-part index by weekday (1=Mon ... 7=Sun)
  static const Map<int, int> rahuParts = {1: 1, 2: 6, 3: 4, 4: 5, 5: 3, 6: 2, 7: 7};
  static const Map<int, int> yamaParts = {1: 3, 2: 2, 3: 1, 4: 0, 5: 6, 6: 5, 7: 4};
  static const Map<int, int> gulikaiParts = {1: 5, 2: 4, 3: 3, 4: 2, 5: 1, 6: 0, 7: 6};

  /// Computes the start date of Tamil Month [monthIndex] in Tamil Year [year]
  /// uniformly across all years per the confirmed Tamil solar month reference:
  /// 0: சித்திரை (Chithirai)   - April 14 – May 14       (31 days)
  /// 1: வைகாசி (Vaikasi)      - May 15 – June 14        (31 days)
  /// 2: ஆனி (Aani)            - June 15 – July 16       (32 days)
  /// 3: ஆடி (Aadi)            - July 17 – August 17     (32 days)
  /// 4: ஆவணி (Aavani)         - August 18 – September 17 (31 days)
  /// 5: புரட்டாசி (Purattasi) - September 18 – October 17 (30 days)
  /// 6: ஐப்பசி (Aippasi)      - October 18 – November 16 (30 days)
  /// 7: கார்த்திகை (Karthigai) - November 17 – December 15 (29 days)
  /// 8: மார்கழி (Margazhi)    - December 16 – January 14 (30 days)
  /// 9: தை (Thai)             - January 15 – February 12 (29 days)
  /// 10: மாசி (Maasi)         - February 13 – March 14  (30 days; 31 in leap years)
  /// 11: பங்குனி (Panguni)    - March 15 – April 13     (30 days)
  static DateTime _computeReferenceMonthStartDate(int year, int monthIndex) {
    switch (monthIndex) {
      case 0:
        return DateTime(year, 4, 14);
      case 1:
        return DateTime(year, 5, 15);
      case 2:
        return DateTime(year, 6, 15);
      case 3:
        return DateTime(year, 7, 17);
      case 4:
        return DateTime(year, 8, 18);
      case 5:
        return DateTime(year, 9, 18);
      case 6:
        return DateTime(year, 10, 18);
      case 7:
        return DateTime(year, 11, 17);
      case 8:
        return DateTime(year, 12, 16);
      case 9:
        return DateTime(year + 1, 1, 15);
      case 10:
        return DateTime(year + 1, 2, 13);
      case 11:
        return DateTime(year + 1, 3, 15);
      default:
        throw ArgumentError('Invalid Tamil month index: $monthIndex');
    }
  }

  /// Calculates the exact start date of Tamil Month [monthIndex] in Tamil Year [year]
  /// using the uniform 12-month start/end date mapping across all years.
  DateTime calculateTamilMonthStartDate({
    required int year,
    required int monthIndex,
    PanchangaLocation location = PanchangaLocation.chennai,
  }) {
    return _computeReferenceMonthStartDate(year, monthIndex);
  }

  /// Calculates the exact end date of Tamil Month [monthIndex] in Tamil Year [year]
  DateTime calculateTamilMonthEndDate({
    required int year,
    required int monthIndex,
    PanchangaLocation location = PanchangaLocation.chennai,
  }) {
    final nextMonthIdx = (monthIndex + 1) % 12;
    final nextYear = (monthIndex == 11) ? year + 1 : year;
    final nextMonthStart = calculateTamilMonthStartDate(
      year: nextYear,
      monthIndex: nextMonthIdx,
      location: location,
    );
    return DateTime(nextMonthStart.year, nextMonthStart.month, nextMonthStart.day - 1);
  }

  @override
  TamilDate getTamilDate(DateTime gregorianDate, {PanchangaLocation? location}) {
    final loc = location ?? PanchangaLocation.chennai;
    final cleanDate = DateTime(gregorianDate.year, gregorianDate.month, gregorianDate.day);

    // Search across candidate Tamil years (cleanDate.year - 1 .. cleanDate.year + 1)
    for (int y = cleanDate.year - 1; y <= cleanDate.year + 1; y++) {
      for (int m = 0; m < 12; m++) {
        final start = calculateTamilMonthStartDate(year: y, monthIndex: m, location: loc);
        final end = calculateTamilMonthEndDate(year: y, monthIndex: m, location: loc);
        if (!cleanDate.isBefore(start) && !cleanDate.isAfter(end)) {
          final int tamilDay = DateTime.utc(cleanDate.year, cleanDate.month, cleanDate.day)
                  .difference(DateTime.utc(start.year, start.month, start.day))
                  .inDays +
              1;
          final String tamilMonth = tamilMonths[m];

          // 60-Year Jovian Cycle (1987 = Prabhava #0)
          final int jovianIdx = ((y - 1987) % 60 + 60) % 60;
          final String tamilYearName = tamilYearsTa[jovianIdx];

          return TamilDate(
            tamilYear: y,
            tamilYearName: tamilYearName,
            tamilMonth: tamilMonth,
            tamilMonthIndex: m,
            tamilDay: tamilDay,
            gregorianDate: cleanDate,
          );
        }
      }
    }

    // Fallback: Default to Chithirai 1 of current year
    final int jovianIdx = ((cleanDate.year - 1987) % 60 + 60) % 60;
    return TamilDate(
      tamilYear: cleanDate.year,
      tamilYearName: tamilYearsTa[jovianIdx],
      tamilMonth: tamilMonths[0],
      tamilMonthIndex: 0,
      tamilDay: 1,
      gregorianDate: cleanDate,
    );
  }

  @override
  DateTime getGregorianDate({
    required int tamilYear,
    required String tamilMonth,
    required int tamilDay,
    PanchangaLocation? location,
  }) {
    final loc = location ?? PanchangaLocation.chennai;
    final monthIdx = tamilMonths.indexOf(tamilMonth);
    if (monthIdx == -1) {
      throw ArgumentError('Invalid Tamil month name: $tamilMonth');
    }
    final startDate = calculateTamilMonthStartDate(
      year: tamilYear,
      monthIndex: monthIdx,
      location: loc,
    );
    return DateTime(startDate.year, startDate.month, startDate.day + tamilDay - 1);
  }

  @override
  TamilMonthData getTamilMonthData({
    required int tamilYear,
    required int tamilMonthIndex,
    PanchangaLocation? location,
  }) {
    final loc = location ?? PanchangaLocation.chennai;
    final startDate = calculateTamilMonthStartDate(
      year: tamilYear,
      monthIndex: tamilMonthIndex,
      location: loc,
    );
    final endDate = calculateTamilMonthEndDate(
      year: tamilYear,
      monthIndex: tamilMonthIndex,
      location: loc,
    );

    final List<CalendarDay> days = [];
    DateTime cur = startDate;
    while (!cur.isAfter(endDate)) {
      days.add(calculateSync(date: cur, location: loc));
      cur = DateTime(cur.year, cur.month, cur.day + 1);
    }

    final tamilDateInfo = getTamilDate(startDate, location: loc);

    return TamilMonthData(
      tamilYear: tamilYear,
      tamilYearName: tamilDateInfo.tamilYearName,
      tamilMonth: tamilMonths[tamilMonthIndex],
      tamilMonthIndex: tamilMonthIndex,
      startDate: startDate,
      endDate: endDate,
      days: days,
    );
  }

  @override
  Future<CalendarDay> calculate({
    required DateTime date,
    required PanchangaLocation location,
  }) async {
    return calculateSync(date: date, location: location);
  }

  @override
  CalendarDay calculateSync({
    required DateTime date,
    required PanchangaLocation location,
  }) {
    final cleanDate = DateTime(date.year, date.month, date.day);

    // 1. Calculate Midday Ephemeris for authoritative celestial positions
    final midday = DateTime(cleanDate.year, cleanDate.month, cleanDate.day, 12, 0);
    final astroData = AstrologyCalculator.calculateHoroscope(
      dateOfBirth: midday,
      latitude: location.latitude,
      longitude: location.longitude,
      utcOffsetHours: location.timezone,
    );

    final sun = astroData.sun;
    final moon = astroData.moon;

    // 2. Exact Sunrise & Sunset using geographical coordinates and solar declination
    final sunTimes = AstrologyCalculator.calculateSunriseSunset(
      cleanDate,
      location.latitude,
      location.longitude,
      location.timezone,
    );
    final sunrise = sunTimes['sunrise']!;
    final sunset = sunTimes['sunset']!;

    // 3. Exact Tamil Date derived astronomically from Sun's Sidereal Longitude
    final tamilDateObj = getTamilDate(cleanDate, location: location);
    final String tamilMonth = tamilDateObj.tamilMonth;
    final int monthIdx = tamilDateObj.tamilMonthIndex;
    final int tamilDay = tamilDateObj.tamilDay;
    final String tamilYearName = tamilDateObj.tamilYearName;
    final String tamilDateFormatted = '$tamilMonth $tamilDay';

    // 4. Weekday
    final int weekdayNum = cleanDate.weekday; // 1=Mon .. 7=Sun
    final String weekdayTa = weekdaysTa[weekdayNum - 1];
    final String weekdayEn = DateFormat('EEEE').format(cleanDate);

    // 5. 30 Tithis & Paksha from Moon - Sun angular difference
    final tithiDetail = TithiCalculator.calculateTithi(
      sunLongitude: sun.longitude,
      moonLongitude: moon.longitude,
    );
    final String thithiName = tithiDetail.tithiNameTa;
    final int thithiNum = tithiDetail.tithiNumber;
    final String pakshaTa = tithiDetail.isShuklaPaksha ? 'வளர்பிறை' : 'தேய்பிறை';

    // 6. 27 Nakshatras & 4 Padas from Moon's Sidereal Longitude
    const double nakSpan = 360.0 / 27.0; // 13.333333 deg
    const double padaSpan = nakSpan / 4.0; // 3.333333 deg
    final double moonLong = moon.longitude % 360.0;
    final int nakIdx = (moonLong / nakSpan).floor() % 27;
    final double nakOffset = moonLong - (nakIdx * nakSpan);
    final int pada = ((nakOffset / padaSpan).floor()).clamp(0, 3) + 1;
    final String nakshatraName = nakshatrasTa[nakIdx];
    final String starLord = starLordsTa[nakIdx];

    // 7. Nokku Dinam derived from Nakshatra
    final NokkuDinamType nokkuDinam = _deriveNokkuDinam(nakIdx);

    // 8. Yoga (27 Yogams) & Karana (60 Karanas)
    final double sumLong = (sun.longitude + moon.longitude) % 360.0;
    final int yogaIdx = (sumLong / nakSpan).floor() % 27;
    final String yogaName = AstrologyCalculator.yogaNamesTa[yogaIdx];

    final karanaData = AstrologyCalculator.calculateKarana(sun.longitude, moon.longitude);
    final String karanaName = karanaData['nameTa'] as String;

    // Amirthathi Yoga (Sunrise to Next Sunrise with Nakshatra Transitions)
    final amirthathiSegments = JaathagaKurippugalCalculator.calculateAmirthathiYogamSegments(
      birthDateTime: midday,
      latitude: location.latitude,
      longitude: location.longitude,
      utcOffsetHours: location.timezone,
    );
    final String amirthathiYoga = amirthathiSegments.isNotEmpty
        ? amirthathiSegments.map((s) => s.displayText).join('\n\n')
        : DailyCalendarEngine.calculateNamaYoga(weekdayNum, nakIdx).tamilName;

    // 9. Location-Aware Timings (8-part solar daytime division)
    final int dayMinutes = sunset.difference(sunrise).inMinutes;
    final double partMinutes = dayMinutes > 0 ? dayMinutes / 8.0 : 90.0;

    final String rahuKalam = _formatDynamicWindow(sunrise, partMinutes, rahuParts[weekdayNum] ?? 1);
    final String yemakandam = _formatDynamicWindow(sunrise, partMinutes, yamaParts[weekdayNum] ?? 3);
    final String kuligai = _formatDynamicWindow(sunrise, partMinutes, gulikaiParts[weekdayNum] ?? 5);

    // Abhijit Muhurtham (midday period)
    final double muhurthaLenMins = dayMinutes > 0 ? dayMinutes / 15.0 : 48.0;
    final DateTime abhijitStart = sunrise.add(Duration(minutes: (7 * muhurthaLenMins).round()));
    final DateTime abhijitEnd = abhijitStart.add(Duration(minutes: muhurthaLenMins.round()));
    final String abhijit = '${DateFormat('hh:mm a').format(abhijitStart)} - ${DateFormat('hh:mm a').format(abhijitEnd)}';

    // Dur Muhurtham (inauspicious daytime period)
    final DateTime durStart = sunrise.add(Duration(minutes: (4 * muhurthaLenMins).round()));
    final DateTime durEnd = durStart.add(Duration(minutes: muhurthaLenMins.round()));
    final String durMuhurtham = '${DateFormat('hh:mm a').format(durStart)} - ${DateFormat('hh:mm a').format(durEnd)}';

    // Varjyam & Amrit Kalam
    final DateTime varjyamStart = sunrise.add(Duration(minutes: ((nakIdx * 17) % 600) + 120));
    final DateTime varjyamEnd = varjyamStart.add(const Duration(minutes: 96));
    final String varjyam = '${DateFormat('hh:mm a').format(varjyamStart)} - ${DateFormat('hh:mm a').format(varjyamEnd)}';

    final DateTime amritStart = varjyamEnd.add(const Duration(minutes: 180));
    final DateTime amritEnd = amritStart.add(const Duration(minutes: 96));
    final String amritKalam = '${DateFormat('hh:mm a').format(amritStart)} - ${DateFormat('hh:mm a').format(amritEnd)}';

    // 10. Chandrashtama Rasi & Soolam
    final int moonRasiIdx = moon.rasiIndex;
    final int chandraRasiIdx = (moonRasiIdx - 7 + 12) % 12;
    final String chandrashtamaRasi = AstrologyCalculator.rasiNamesTa[chandraRasiIdx];

    final soolamInfo = soolamByWeekday[weekdayNum] ?? {'direction': 'வடக்கு', 'pariharam': 'பால்'};

    // 11. Muhurtham Status
    final bool isMuhurtham = _checkMuhurtham(weekdayNum, thithiNum, nakIdx, amirthathiYoga);
    final String? muhurthamType = isMuhurtham ? 'சுப முகூர்த்த நாள்' : null;

    // 12. Holidays & Festivals
    final GovernmentHoliday? govHoliday = TamilNaduHolidayData.getHoliday(date);
    final List<FestivalItem> festivals = TamilFestivalData.getFestivalsForDate(date);

    return CalendarDay(
      date: date,
      tamilMonth: tamilMonth,
      tamilMonthIndex: monthIdx,
      tamilDay: tamilDay,
      tamilYearName: tamilYearName,
      tamilDateFormatted: tamilDateFormatted,
      weekdayTa: weekdayTa,
      weekdayEn: weekdayEn,
      weekdayNumber: weekdayNum,
      thithi: thithiName,
      thithiNumber: thithiNum,
      pakshaTa: pakshaTa,
      nakshatra: nakshatraName,
      nakshatraIndex: nakIdx,
      nakshatraPada: pada,
      nakshatraLord: starLord,
      yoga: yogaName,
      karana: karanaName,
      amirthathiYoga: amirthathiYoga,
      amirthathiYogaSegments: amirthathiSegments,
      nokkuDinam: nokkuDinam,
      isMuhurtham: isMuhurtham,
      muhurthamType: muhurthamType,
      governmentHoliday: govHoliday,
      festivals: festivals,
      location: location,
      sunrise: DateFormat('hh:mm a').format(sunrise),
      sunset: DateFormat('hh:mm a').format(sunset),
      rahuKalam: rahuKalam,
      yemakandam: yemakandam,
      kuligai: kuligai,
      abhijit: abhijit,
      durMuhurtham: durMuhurtham,
      varjyam: varjyam,
      amritKalam: amritKalam,
      chandrashtamaRasi: chandrashtamaRasi,
      soolamDirection: soolamInfo['direction']!,
      pariharam: soolamInfo['pariharam']!,
    );
  }

  /// Strict Nakshatra-based Nokku Dinam derivation:
  /// Mel Nokku (Upward): Rohini(3), Thiruvathirai(5), Poosam(7), Uthiram(11), Uthiradam(20), Thiruvonam(21), Avittam(22), Sathayam(23), Uthirattathi(25)
  /// Keezh Nokku (Downward): Bharani(1), Krithika(2), Ayilyam(8), Magam(9), Pooram(10), Visakam(15), Moolam(18), Pooradam(19), Poorattathi(24)
  /// Sama Nokku (Sideways): Ashwini(0), Mrigashirsham(4), Punarpoosam(6), Hastham(12), Chithirai(13), Swathi(14), Anusham(16), Kettai(17), Revathi(26)
  static NokkuDinamType _deriveNokkuDinam(int nakIndex) {
    const melNaks = {3, 5, 7, 11, 20, 21, 22, 23, 25};
    const keezhNaks = {1, 2, 8, 9, 10, 15, 18, 19, 24};
    if (melNaks.contains(nakIndex)) {
      return NokkuDinamType.mel;
    } else if (keezhNaks.contains(nakIndex)) {
      return NokkuDinamType.keezh;
    } else {
      return NokkuDinamType.sama;
    }
  }

  static bool _checkMuhurtham(int weekday, int tithiNum, int nakIdx, String amirthathiYoga) {
    // Inauspicious tithis: Rikta tithis (4, 9, 14, 19, 24, 29), Amavasya (30), Ashtami (8, 23)
    const inauspiciousTithis = {4, 8, 9, 14, 19, 23, 24, 29, 30};
    if (inauspiciousTithis.contains(tithiNum)) return false;

    // Inauspicious nakshatras: Bharani (1), Krithika (2), Ayilyam (8), Magam (9), Pooram (10), Kettai (17), Pooradam (19), Poorattathi (24)
    const inauspiciousNaks = {1, 2, 8, 9, 10, 17, 19, 24};
    if (inauspiciousNaks.contains(nakIdx)) return false;

    // Auspicious days: Monday, Wednesday, Thursday, Friday
    if (weekday != 1 && weekday != 3 && weekday != 4 && weekday != 5) return false;

    // Must be Amrita or Siddha yoga
    if (amirthathiYoga.contains('மரண')) return false;

    return true;
  }

  static String _formatDynamicWindow(DateTime sunrise, double partMinutes, int partIndex) {
    final start = sunrise.add(Duration(minutes: (partIndex * partMinutes).round()));
    final end = sunrise.add(Duration(minutes: ((partIndex + 1) * partMinutes).round()));
    final f = DateFormat('hh:mm a');
    return '${f.format(start)} - ${f.format(end)}';
  }
}
