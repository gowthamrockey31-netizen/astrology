import 'kp2_birth_data.dart';
import 'kp2_planet.dart';

/// Complete KP 5-level & Rasi/Nakshatra/Pada details for an Ascendant or Moon position
class KP2PointDetails {
  final double siderealLongitude;
  final int rasiIndex;
  final String rasiNameTa;
  final String rasiNameEn;
  final String formattedDms;
  final int nakshatraIndex;
  final String nakshatraNameTa;
  final int pada;
  final KP2Planet signLord;
  final KP2Planet starLord;
  final KP2Planet subLord;
  final KP2Planet subSubLord;
  final KP2Planet subSubSubLord;

  const KP2PointDetails({
    required this.siderealLongitude,
    required this.rasiIndex,
    required this.rasiNameTa,
    required this.rasiNameEn,
    required this.formattedDms,
    required this.nakshatraIndex,
    required this.nakshatraNameTa,
    required this.pada,
    required this.signLord,
    required this.starLord,
    required this.subLord,
    required this.subSubLord,
    required this.subSubSubLord,
  });

  /// Five ruling planet lords in hierarchical order:
  /// [Sign Lord, Star Lord, Sub Lord, Sub-Sub Lord, Sub-Sub-Sub Lord]
  List<KP2Planet> get fiveLords => [
        signLord,
        starLord,
        subLord,
        subSubLord,
        subSubSubLord,
      ];
}

/// KP Method 2 Ruling Planets (ஆளும் கிரகங்கள்)
/// Contains 5 Transit Ascendant and 5 Transit Moon Ruling Planet levels (Total 10 positions),
/// Day Lord, complete Transit/Birth Ascendant & Moon details, and deduplicated unique list.
class KP2RulingPlanets {
  final KP2Planet dayLord;

  // Transit Ascendant — Five Ruling Planets
  final KP2Planet ascSignLord;
  final KP2Planet ascStarLord;
  final KP2Planet ascSubLord;
  final KP2Planet ascSubSubLord;
  final KP2Planet ascSubSubSubLord;

  // Transit Moon — Five Ruling Planets
  final KP2Planet moonSignLord;
  final KP2Planet moonStarLord;
  final KP2Planet moonSubLord;
  final KP2Planet moonSubSubLord;
  final KP2Planet moonSubSubSubLord;

  // Complete Details for Transit & Birth Comparison
  final KP2PointDetails? transitAscendant;
  final KP2PointDetails? transitMoon;
  final KP2PointDetails? birthAscendant;
  final KP2PointDetails? birthMoon;
  final KP2BirthData? transitData;

  const KP2RulingPlanets({
    required this.dayLord,
    required this.ascSignLord,
    required this.ascStarLord,
    required this.ascSubLord,
    required this.ascSubSubLord,
    required this.ascSubSubSubLord,
    required this.moonSignLord,
    required this.moonStarLord,
    required this.moonSubLord,
    required this.moonSubSubLord,
    required this.moonSubSubSubLord,
    this.transitAscendant,
    this.transitMoon,
    this.birthAscendant,
    this.birthMoon,
    this.transitData,
  });

  /// 5 Transit Ascendant Ruling Planets
  List<KP2Planet> get ascendantRulingPlanets => [
        ascSignLord,
        ascStarLord,
        ascSubLord,
        ascSubSubLord,
        ascSubSubSubLord,
      ];

  /// 5 Transit Moon Ruling Planets
  List<KP2Planet> get moonRulingPlanets => [
        moonSignLord,
        moonStarLord,
        moonSubLord,
        moonSubSubLord,
        moonSubSubSubLord,
      ];

  /// All 10 Transit Ruling Planets in order (5 Transit Ascendant + 5 Transit Moon)
  List<KP2Planet> get tenRulingPlanets => [
        ascSignLord,
        ascStarLord,
        ascSubLord,
        ascSubSubLord,
        ascSubSubSubLord,
        moonSignLord,
        moonStarLord,
        moonSubLord,
        moonSubSubLord,
        moonSubSubSubLord,
      ];

  List<KP2Planet> get allPlanets => [
        dayLord,
        ...tenRulingPlanets,
      ];

  /// Deduplicated ordered list of distinct Ruling Planets from the 10 Transit positions
  List<KP2Planet> get uniqueRulingPlanets {
    final seen = <KP2Planet>{};
    final result = <KP2Planet>[];
    for (final p in tenRulingPlanets) {
      if (seen.add(p)) {
        result.add(p);
      }
    }
    return result;
  }

  List<KP2Planet> get uniquePlanets => uniqueRulingPlanets;
}
