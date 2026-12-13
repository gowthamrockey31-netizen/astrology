import '../services/astrology_calculator.dart';

/// Single Gowri Time Period (உத்தி, அமிர்தம், ரோகம், லாபம், தனம், விஷம், சுகம், சோரம்)
class GowriPeriod {
  final int periodNumber;
  final String nameTa;
  final String timeRange;
  final bool isGood;
  final String natureTa;
  final DateTime? startTime;
  final DateTime? endTime;
  final bool isDay;
  final bool isCurrent;

  const GowriPeriod({
    this.periodNumber = 1,
    required this.nameTa,
    required this.timeRange,
    required this.isGood,
    required this.natureTa,
    this.startTime,
    this.endTime,
    this.isDay = true,
    this.isCurrent = false,
  });
}

/// Represents a General Panchangam Nakshatra Pada interval overlapping a Transit Lagna period
class TransitLagnaNakshatraPada {
  final int nakshatraIndex;
  final String nakshatraNameTa;
  final int pada; // 1..4
  final DateTime startTime;
  final DateTime endTime;
  final String timeRange;

  const TransitLagnaNakshatraPada({
    required this.nakshatraIndex,
    required this.nakshatraNameTa,
    required this.pada,
    required this.startTime,
    required this.endTime,
    required this.timeRange,
  });

  String get labelTa => '$nakshatraNameTa - $pada பாதம் ($timeRange)';
}

/// Represents a 2-hour Transit Lagna period (கோச்சார லக்னம்)
class DailyLagnaPeriod {
  final int rasiIndex;
  final String rasiNameTa;
  final String rasiNameEn;
  final String timeRange;
  final DateTime startTime;
  final DateTime endTime;
  final bool isCurrent;
  final List<TransitLagnaNakshatraPada> nakshatraPadas;
  final String? padaWarning;

  const DailyLagnaPeriod({
    required this.rasiIndex,
    required this.rasiNameTa,
    required this.rasiNameEn,
    required this.timeRange,
    required this.startTime,
    required this.endTime,
    required this.isCurrent,
    this.nakshatraPadas = const [],
    this.padaWarning,
  });
}

/// Transition info for Tithi, Nakshatra, Yoga, Karana
class PanchangamTransition {
  final String currentName;
  final String currentTiming;
  final String previousName;
  final String previousTiming;
  final String nextName;
  final String nextTiming;

  const PanchangamTransition({
    required this.currentName,
    required this.currentTiming,
    required this.previousName,
    required this.previousTiming,
    required this.nextName,
    required this.nextTiming,
  });
}

/// Canonical 4 Nama Yogam (அமிர்தாதி யோகம்) categories
enum NamaYogaType {
  amirtha(tamilName: 'அமிர்தயோகம்', englishName: 'Amirtha Yogam'),
  siddha(tamilName: 'சித்தயோகம்', englishName: 'Siddha Yogam'),
  marana(tamilName: 'மரணயோகம்', englishName: 'Marana Yogam'),
  prabalaArishta(tamilName: 'பிரபலாரிஷ்ட யோகம்', englishName: 'Prabala Arishta Yogam');

  final String tamilName;
  final String englishName;

  const NamaYogaType({required this.tamilName, required this.englishName});
}

/// Planet transit detail for Daily Calendar
class DailyPlanetTransit {
  final String planetKey;
  final String nameTa;
  final String nameEn;
  final String rasiNameTa;
  final String rasiNameEn;
  final int rasiIndex;
  final double degreeInRasi;
  final String formattedDegree;
  final String formattedDMS;
  final String nakshatraNameTa;
  final int pada;
  final bool isRetrograde;
  final String transitSummaryTa;

  const DailyPlanetTransit({
    required this.planetKey,
    required this.nameTa,
    required this.nameEn,
    required this.rasiNameTa,
    required this.rasiNameEn,
    required this.rasiIndex,
    required this.degreeInRasi,
    required this.formattedDegree,
    required this.formattedDMS,
    required this.nakshatraNameTa,
    required this.pada,
    required this.isRetrograde,
    required this.transitSummaryTa,
  });
}

/// Comprehensive Daily Calendar (தினசரி நாள்காட்டி) Result Data Model
class DailyCalendarData {
  final DateTime date;
  final String englishDate;
  final String weekdayTa;
  final String weekdayEn;
  final String tamilMonth;
  final int tamilDay;
  final String tamilDateFormatted;
  final String pakshaTa;
  final String nokkuNaalTa;
  final String naalVisheshamTa;

  // Sunrise / Sunset
  final String sunriseStr;
  final String sunsetStr;
  final DateTime sunriseTime;
  final DateTime sunsetTime;
  final DateTime? nextSunriseTime;
  final DateTime? prevSunsetTime;

  // Good Time periods
  final String morningNallaNeram;
  final String eveningNallaNeram;
  final String nallaNeramNote;
  final String? marriageWarning;
  final List<GowriPeriod> dayGowriPeriods;
  final List<GowriPeriod> nightGowriPeriods;

  // Panchangam
  final String tithiNameTa;
  final String tithiPakshaTa;
  final int tithiNumber;
  final PanchangamTransition tithiTransition;

  final String nakshatraNameTa;
  final int nakshatraPada;
  final String nakshatraLordTa;
  final PanchangamTransition nakshatraTransition;

  final String yogaNameTa;
  final PanchangamTransition yogaTransition;

  final String amirthathiYogaTa;
  final String? amirthathiYogaEn;

  final String karanaNameTa;
  final PanchangamTransition karanaTransition;

  // Chandrashtama
  final String chandrashtamaRasiTa;
  final String chandrashtamaNakshatrasTa;

  // Nendhiram & Jeevan
  final String nendhiramTa;
  final String jeevanTa;

  // Inauspicious & Muhurtha Timings
  final String rahuKalam;
  final String gulikaiKalam;
  final String yamaGandam;
  final String abhijitMuhurtham;

  // Soolam & Pariharam
  final String soolamDirectionTa;
  final String pariharamTa;

  // Nazhigai Traditional Timings
  final String udayathiNazhigai;
  final String nakshatraNazhigai;

  // Transit Lagna (கோச்சார லக்னம் - சூரியன் இருக்கும் ராசியிலிருந்து 2 மணி நேர சுழற்சி)
  final String currentTransitLagna;
  final String? currentTransitLagnaPada;
  final String? transitLagnaPadaWarning;
  final List<DailyLagnaPeriod> transitLagnas;

  // Transits
  final Map<String, PlanetDetail> rawPlanets;
  final List<DailyPlanetTransit> transits;
  final List<String> padaSaramNotes;
  final List<String> specialEvents;

  const DailyCalendarData({
    required this.date,
    required this.englishDate,
    required this.weekdayTa,
    required this.weekdayEn,
    required this.tamilMonth,
    required this.tamilDay,
    required this.tamilDateFormatted,
    required this.pakshaTa,
    required this.nokkuNaalTa,
    required this.naalVisheshamTa,
    required this.sunriseStr,
    required this.sunsetStr,
    required this.sunriseTime,
    required this.sunsetTime,
    this.nextSunriseTime,
    this.prevSunsetTime,
    required this.morningNallaNeram,
    required this.eveningNallaNeram,
    this.nallaNeramNote = 'குறிப்பு: மேற்கண்ட நேரம் தோராயமானது. அதனால் அன்றைய தின சூரிய உதயத்திற்கு ஏற்ப மதிப்பீடு செய்து நல்ல நேரம் காண்க...',
    this.marriageWarning,
    required this.dayGowriPeriods,
    required this.nightGowriPeriods,
    required this.tithiNameTa,
    required this.tithiPakshaTa,
    required this.tithiNumber,
    required this.tithiTransition,
    required this.nakshatraNameTa,
    required this.nakshatraPada,
    required this.nakshatraLordTa,
    required this.nakshatraTransition,
    required this.yogaNameTa,
    required this.yogaTransition,
    required this.amirthathiYogaTa,
    this.amirthathiYogaEn,
    required this.karanaNameTa,
    required this.karanaTransition,
    required this.chandrashtamaRasiTa,
    required this.chandrashtamaNakshatrasTa,
    required this.nendhiramTa,
    required this.jeevanTa,
    required this.rahuKalam,
    required this.gulikaiKalam,
    required this.yamaGandam,
    required this.abhijitMuhurtham,
    required this.soolamDirectionTa,
    required this.pariharamTa,
    required this.udayathiNazhigai,
    required this.nakshatraNazhigai,
    required this.rawPlanets,
    required this.transits,
    required this.padaSaramNotes,
    required this.specialEvents,
    required this.currentTransitLagna,
    this.currentTransitLagnaPada,
    this.transitLagnaPadaWarning,
    required this.transitLagnas,
  });
}
