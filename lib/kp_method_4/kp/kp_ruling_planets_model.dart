// AstroDashaCare - KP Ruling Planets Model
// No external astrology package required.

class KPLordInfo {
  final String rasi;
  final String rasiLord;
  final String star;
  final int pada;
  final String starLord;
  final String subLord;
  final String subSubLord;
  final String subSubSubLord;
  final double longitude;

  const KPLordInfo({
    required this.rasi,
    required this.rasiLord,
    required this.star,
    required this.pada,
    required this.starLord,
    required this.subLord,
    required this.subSubLord,
    required this.subSubSubLord,
    required this.longitude,
  });
}

class KPComparisonInfo {
  final String title;
  final KPLordInfo first;
  final KPLordInfo second;
  final String firstLabel;
  final String secondLabel;

  const KPComparisonInfo({
    required this.title,
    required this.first,
    required this.second,
    required this.firstLabel,
    required this.secondLabel,
  });
}

class KPRulingPlanetsResult {
  final DateTime queryTime;
  final String place;

  final KPLordInfo transitLagna;
  final KPLordInfo transitMoon;
  final KPLordInfo birthLagna;
  final KPLordInfo birthMoon;

  final KPComparisonInfo moonVsBirthLagna;
  final KPComparisonInfo lagnaVsBirthMoon;

  final List<String> combinedRulingPlanets;

  const KPRulingPlanetsResult({
    required this.queryTime,
    required this.place,
    required this.transitLagna,
    required this.transitMoon,
    required this.birthLagna,
    required this.birthMoon,
    required this.moonVsBirthLagna,
    required this.lagnaVsBirthMoon,
    required this.combinedRulingPlanets,
  });
}

class KPRulingPlanetsCalculator {
  static const double signLength = 30.0;
  static const double starLength = 13.0 + (20.0 / 60.0);
  static const double padaLength = 3.0 + (20.0 / 60.0);

  // விம்சோத்தரி தசா வரிசை
  static const List<String> planetOrder = [
    'கேது',
    'சுக்கிரன்',
    'சூரியன்',
    'சந்திரன்',
    'செவ்வாய்',
    'ராகு',
    'குரு',
    'சனி',
    'புதன்',
  ];

  static const Map<String, double> dashaYears = {
    'கேது': 7,
    'சுக்கிரன்': 20,
    'சூரியன்': 6,
    'சந்திரன்': 10,
    'செவ்வாய்': 7,
    'ராகு': 18,
    'குரு': 16,
    'சனி': 19,
    'புதன்': 17,
  };

  static const double totalDashaYears = 120.0;

  static const List<String> rasiNames = [
    'மேஷம்',
    'ரிஷபம்',
    'மிதுனம்',
    'கடகம்',
    'சிம்மம்',
    'கன்னி',
    'துலாம்',
    'விருச்சிகம்',
    'தனுசு',
    'மகரம்',
    'கும்பம்',
    'மீனம்',
  ];

  static const List<String> rasiLords = [
    'செவ்வாய்', // மேஷம்
    'சுக்கிரன்', // ரிஷபம்
    'புதன்', // மிதுனம்
    'சந்திரன்', // கடகம்
    'சூரியன்', // சிம்மம்
    'புதன்', // கன்னி
    'சுக்கிரன்', // துலாம்
    'செவ்வாய்', // விருச்சிகம்
    'குரு', // தனுசு
    'சனி', // மகரம்
    'சனி', // கும்பம்
    'குரு', // மீனம்
  ];

  static const List<String> starNames = [
    'அசுவினி',
    'பரணி',
    'கார்த்திகை',
    'ரோகிணி',
    'மிருகசீரிடம்',
    'திருவாதிரை',
    'புனர்பூசம்',
    'பூசம்',
    'ஆயில்யம்',
    'மகம்',
    'பூரம்',
    'உத்திரம்',
    'அஸ்தம்',
    'சித்திரை',
    'சுவாதி',
    'விசாகம்',
    'அனுஷம்',
    'கேட்டை',
    'மூலம்',
    'பூராடம்',
    'உத்திராடம்',
    'திருவோணம்',
    'அவிட்டம்',
    'சதயம்',
    'பூரட்டாதி',
    'உத்திரட்டாதி',
    'ரேவதி',
  ];

  static const List<String> starLords = [
    'கேது',
    'சுக்கிரன்',
    'சூரியன்',
    'சந்திரன்',
    'செவ்வாய்',
    'ராகு',
    'குரு',
    'சனி',
    'புதன்',
    'கேது',
    'சுக்கிரன்',
    'சூரியன்',
    'சந்திரன்',
    'செவ்வாய்',
    'ராகு',
    'குரு',
    'சனி',
    'புதன்',
    'கேது',
    'சுக்கிரன்',
    'சூரியன்',
    'சந்திரன்',
    'செவ்வாய்',
    'ராகு',
    'குரு',
    'சனி',
    'புதன்',
  ];

  /// 0 முதல் 360 வரை நிராயண தீர்க்கரேகையை சரிசெய்கிறது.
  static double normalizeLongitude(double longitude) {
    double value = longitude % 360.0;
    if (value < 0) value += 360.0;
    return value;
  }

  /// கொடுக்கப்பட்ட நட்சத்திர/உபப் பகுதியின் அதிபதியைக் கண்டறிதல்.
  ///
  /// segmentOffset = அந்தப் பகுதியின் தொடக்கத்திலிருந்து உள்ள இடைவெளி
  /// segmentLength = அந்தப் பகுதியின் மொத்த நீளம்
  /// startingLord = அந்தப் பிரிவின் முதல் தசா அதிபதி
  static Map<String, dynamic> _findSubSegment({
    required double segmentOffset,
    required double segmentLength,
    required String startingLord,
  }) {
    final startIndex = planetOrder.indexOf(startingLord);

    if (startIndex < 0) {
      throw ArgumentError('தவறான கிரக அதிபதி: $startingLord');
    }

    double cursor = 0;

    for (int i = 0; i < 9; i++) {
      final lord = planetOrder[(startIndex + i) % 9];

      final length =
          segmentLength * (dashaYears[lord]! / totalDashaYears);

      if (segmentOffset < cursor + length ||
          i == 8) {
        return {
          'lord': lord,
          'offset': segmentOffset - cursor,
          'length': length,
        };
      }

      cursor += length;
    }

    throw StateError('KP sub division கணக்கீட்டுப் பிழை');
  }

  /// நட்சத்திரத்திலிருந்து தொடங்கி:
  /// 1. உபம்
  /// 2. உப உபம்
  /// 3. உப உப உபம்
  /// கணக்கிடுகிறது.
  static List<String> _calculateNestedLords({
    required double starOffset,
    required String starLord,
  }) {
    double localOffset = starOffset;
    double currentLength = starLength;
    String currentLord = starLord;

    final result = <String>[];

    for (int level = 0; level < 3; level++) {
      final selected = _findSubSegment(
        segmentOffset: localOffset,
        segmentLength: currentLength,
        startingLord: currentLord,
      );

      final selectedLord = selected['lord'] as String;

      result.add(selectedLord);

      localOffset = selected['offset'] as double;
      currentLength = selected['length'] as double;
      currentLord = selectedLord;
    }

    return result;
  }

  /// ஒரு நிராயண கிரக தீர்க்கரேகையிலிருந்து
  /// முழு KP விவரங்களைக் கணக்கிடுகிறது.
  KPLordInfo calculatePosition(double inputLongitude) {
    final longitude = normalizeLongitude(inputLongitude);

    // ராசி
    final rasiIndex = (longitude / signLength).floor();

    final rasi = rasiNames[rasiIndex];
    final rasiLord = rasiLords[rasiIndex];

    // நட்சத்திரம்
    final starIndex = (longitude / starLength).floor();

    final star = starNames[starIndex];
    final starLord = starLords[starIndex];

    // நட்சத்திரத்திற்குள் உள்ள பாகை
    final starStart = starIndex * starLength;
    final starOffset = longitude - starStart;

    // நட்சத்திர பாதம்
    int pada = (starOffset / padaLength).floor() + 1;
    if (pada > 4) pada = 4;

    // உப / உப உப / உப உப உப
    final nested = _calculateNestedLords(
      starOffset: starOffset,
      starLord: starLord,
    );

    return KPLordInfo(
      rasi: rasi,
      rasiLord: rasiLord,
      star: star,
      pada: pada,
      starLord: starLord,
      subLord: nested[0],
      subSubLord: nested[1],
      subSubSubLord: nested[2],
      longitude: longitude,
    );
  }

  /// நான்கு நிலைகளையும் இணைத்து முடிவை உருவாக்குகிறது.
  KPRulingPlanetsResult calculate({
    required DateTime queryTime,
    required String place,
    required double transitLagnaLongitude,
    required double transitMoonLongitude,
    required double birthLagnaLongitude,
    required double birthMoonLongitude,
  }) {
    final transitLagna =
        calculatePosition(transitLagnaLongitude);

    final transitMoon =
        calculatePosition(transitMoonLongitude);

    final birthLagna =
        calculatePosition(birthLagnaLongitude);

    final birthMoon =
        calculatePosition(birthMoonLongitude);

    // ஒப்பீடு 1:
    // கோச்சார சந்திரன் - பிறந்த நேர லக்னம்
    final comparison1 = KPComparisonInfo(
      title: 'கோச்சார சந்திரன் / பிறந்த நேர லக்னம்',
      first: transitMoon,
      second: birthLagna,
      firstLabel: 'கோச்சார சந்திரன்',
      secondLabel: 'பிறந்த நேர லக்னம்',
    );

    // ஒப்பீடு 2:
    // ஆளும் கிரக லக்னம் - பிறந்த நேர சந்திரன்
    final comparison2 = KPComparisonInfo(
      title: 'கோச்சார லக்னம் / பிறந்த நேர சந்திரன்',
      first: transitLagna,
      second: birthMoon,
      firstLabel: 'ஆளும் கிரக லக்னம்',
      secondLabel: 'பிறந்த நேர சந்திரன்',
    );

    // ஆளும் கிரகங்கள்:
    // ராசி அதிபதி, நட்சத்திர அதிபதி,
    // உப, உப உப, உப உப உப அதிபதிகள்.
    final ruling = <String>[];

    void addInfo(KPLordInfo info) {
      final planets = [
        info.rasiLord,
        info.starLord,
        info.subLord,
        info.subSubLord,
        info.subSubSubLord,
      ];

      for (final planet in planets) {
        if (!ruling.contains(planet)) {
          ruling.add(planet);
        }
      }
    }

    addInfo(transitLagna);
    addInfo(transitMoon);

    return KPRulingPlanetsResult(
      queryTime: queryTime,
      place: place,
      transitLagna: transitLagna,
      transitMoon: transitMoon,
      birthLagna: birthLagna,
      birthMoon: birthMoon,
      moonVsBirthLagna: comparison1,
      lagnaVsBirthMoon: comparison2,
      combinedRulingPlanets: ruling,
    );
  }
}
