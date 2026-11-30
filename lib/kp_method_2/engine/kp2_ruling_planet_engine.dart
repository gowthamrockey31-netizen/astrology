import '../models/kp2_birth_data.dart';
import '../models/kp2_planet.dart';
import '../models/kp2_planet_position.dart';
import '../models/kp2_cusp.dart';
import '../models/kp2_ruling_planet.dart';
import 'kp2_rasi_engine.dart';
import 'kp2_sub_sub_lord_engine.dart';

/// Ruling Planets Calculation Engine for KP Method 2
class KP2RulingPlanetEngine {
  static const Map<int, KP2Planet> weekdayLords = {
    DateTime.sunday: KP2Planet.sun,
    DateTime.monday: KP2Planet.moon,
    DateTime.tuesday: KP2Planet.mars,
    DateTime.wednesday: KP2Planet.mercury,
    DateTime.thursday: KP2Planet.jupiter,
    DateTime.friday: KP2Planet.venus,
    DateTime.saturday: KP2Planet.saturn,
  };

  /// Build complete 8-attribute KP point details from an Ascendant cusp
  static KP2PointDetails buildPointDetailsFromCusp(KP2Cusp ascCusp) {
    final double lon = ascCusp.longitude;
    return KP2PointDetails(
      siderealLongitude: lon,
      rasiIndex: ascCusp.rasiIndex,
      rasiNameTa: ascCusp.rasiNameTa,
      rasiNameEn: ascCusp.rasiNameEn,
      formattedDms: ascCusp.formattedDms,
      nakshatraIndex: ascCusp.nakshatraIndex,
      nakshatraNameTa: ascCusp.nakshatraNameTa,
      pada: ascCusp.pada,
      signLord: ascCusp.signLord,
      starLord: ascCusp.starLord,
      subLord: ascCusp.subLord,
      subSubLord: KP2SubSubLordEngine.calculateSubSubLord(lon),
      subSubSubLord: KP2SubSubLordEngine.calculateSubSubSubLord(lon),
    );
  }

  /// Build complete 8-attribute KP point details from a Moon planet position
  static KP2PointDetails buildPointDetailsFromPlanet(KP2PlanetPosition moonPos) {
    final double lon = moonPos.siderealLongitude;
    return KP2PointDetails(
      siderealLongitude: lon,
      rasiIndex: moonPos.rasiIndex,
      rasiNameTa: moonPos.rasiNameTa,
      rasiNameEn: moonPos.rasiNameEn,
      formattedDms: moonPos.formattedDms,
      nakshatraIndex: moonPos.nakshatraIndex,
      nakshatraNameTa: moonPos.nakshatraNameTa,
      pada: moonPos.pada,
      signLord: KP2RasiEngine.getRasiLord(moonPos.rasiIndex),
      starLord: moonPos.starLord,
      subLord: moonPos.subLord,
      subSubLord: KP2SubSubLordEngine.calculateSubSubLord(lon),
      subSubSubLord: KP2SubSubLordEngine.calculateSubSubSubLord(lon),
    );
  }

  static KP2RulingPlanets calculate({
    required DateTime localDateTime,
    required KP2PlanetPosition moonPosition,
    required KP2Cusp ascendantCusp,
    double? moonLongitude,
    double? ascendantLongitude,
    KP2Cusp? birthAscendantCusp,
    KP2PlanetPosition? birthMoonPosition,
    KP2BirthData? transitData,
  }) {
    final dayLord = weekdayLords[localDateTime.weekday] ?? KP2Planet.sun;

    // 1. Transit Ascendant — Complete Details & Five Ruling Planets
    final double ascLong = ascendantLongitude ?? ascendantCusp.longitude;
    final ascSignLord = ascendantCusp.signLord;
    final ascStarLord = ascendantCusp.starLord;
    final ascSubLord = ascendantCusp.subLord;
    final ascSubSubLord = KP2SubSubLordEngine.calculateSubSubLord(ascLong);
    final ascSubSubSubLord = KP2SubSubLordEngine.calculateSubSubSubLord(ascLong);
    final transitAscDetails = buildPointDetailsFromCusp(ascendantCusp);

    // 2. Transit Moon — Complete Details & Five Ruling Planets
    final double moonLong = moonLongitude ?? moonPosition.siderealLongitude;
    final moonSignLord = KP2RasiEngine.getRasiLord(moonPosition.rasiIndex);
    final moonStarLord = moonPosition.starLord;
    final moonSubLord = moonPosition.subLord;
    final moonSubSubLord = KP2SubSubLordEngine.calculateSubSubLord(moonLong);
    final moonSubSubSubLord = KP2SubSubLordEngine.calculateSubSubSubLord(moonLong);
    final transitMoonDetails = buildPointDetailsFromPlanet(moonPosition);

    // 3. Birth Ascendant & Birth Moon — Complete Details for Comparison
    final birthAscDetails =
        birthAscendantCusp != null ? buildPointDetailsFromCusp(birthAscendantCusp) : null;
    final birthMoonDetails =
        birthMoonPosition != null ? buildPointDetailsFromPlanet(birthMoonPosition) : null;

    return KP2RulingPlanets(
      dayLord: dayLord,
      ascSignLord: ascSignLord,
      ascStarLord: ascStarLord,
      ascSubLord: ascSubLord,
      ascSubSubLord: ascSubSubLord,
      ascSubSubSubLord: ascSubSubSubLord,
      moonSignLord: moonSignLord,
      moonStarLord: moonStarLord,
      moonSubLord: moonSubLord,
      moonSubSubLord: moonSubSubLord,
      moonSubSubSubLord: moonSubSubSubLord,
      transitAscendant: transitAscDetails,
      transitMoon: transitMoonDetails,
      birthAscendant: birthAscDetails,
      birthMoon: birthMoonDetails,
      transitData: transitData,
    );
  }
}
