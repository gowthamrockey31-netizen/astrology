import '../models/kp2_birth_data.dart';
import '../models/kp2_planet.dart';
import '../models/kp2_result.dart';
import 'kp2_astronomy_engine.dart';
import 'kp2_cusp_engine.dart';
import 'kp2_ruling_planet_engine.dart';
import 'kp2_significator_engine.dart';
import 'kp2_dasha_engine.dart';

/// Top-Level Complete Calculation Engine for KP Method 2
class KP2CompleteEngine {
  /// Calculate all KP Method 2 results for a given birth profile and optional transit data
  static KP2Result calculate(KP2BirthData data, {KP2BirthData? transitData}) {
    // 1. Compute Birth Julian Day & Lahiri Ayanamsa
    final jd = KP2AstronomyEngine.getJulianDay(data);
    final ayanamsa = KP2AstronomyEngine.getLahiriAyanamsa(jd);
    final ayanamsaDms = KP2AstronomyEngine.formatAyanamsa(ayanamsa);

    // 2. Compute 12 Placidus Cusps for Birth Horoscope (sidereal with Lahiri Ayanamsa)
    final cusps = KP2CuspEngine.calculateCusps(
      birthData: data,
      jd: jd,
      ayanamsa: ayanamsa,
    );

    // 3. Compute 9 Planetary Positions for Birth Horoscope
    final planetPositions = KP2AstronomyEngine.calculatePlanets(
      birthData: data,
      jd: jd,
      ayanamsa: ayanamsa,
      cusps: cusps,
    );

    // 4. Extract Birth Ascendant & Birth Moon
    final birthMoonPos = planetPositions.firstWhere((p) => p.planet == KP2Planet.moon);
    final birthAscCusp = cusps.firstWhere((c) => c.house == 1);

    // 5. Compute Transit Ascendant & Transit Moon using the same KP Lahiri Ayanamsa
    final effectiveTransit = transitData ?? data;
    final transitMoonPos = transitData != null
        ? () {
            final tJd = KP2AstronomyEngine.getJulianDay(effectiveTransit);
            final tAyanamsa = KP2AstronomyEngine.getLahiriAyanamsa(tJd);
            final tCusps = KP2CuspEngine.calculateCusps(
              birthData: effectiveTransit,
              jd: tJd,
              ayanamsa: tAyanamsa,
            );
            final tPlanets = KP2AstronomyEngine.calculatePlanets(
              birthData: effectiveTransit,
              jd: tJd,
              ayanamsa: tAyanamsa,
              cusps: tCusps,
            );
            return (
              ascCusp: tCusps.firstWhere((c) => c.house == 1),
              moonPos: tPlanets.firstWhere((p) => p.planet == KP2Planet.moon),
            );
          }()
        : (ascCusp: birthAscCusp, moonPos: birthMoonPos);

    // 6. Compute Ruling Planets (Transit Ruling Planets + Birth-Transit Comparison Details)
    final rulingPlanets = KP2RulingPlanetEngine.calculate(
      localDateTime: effectiveTransit.localDateTime,
      moonPosition: transitMoonPos.moonPos,
      ascendantCusp: transitMoonPos.ascCusp,
      birthAscendantCusp: birthAscCusp,
      birthMoonPosition: birthMoonPos,
      transitData: effectiveTransit,
    );

    // 7. Compute Planet & House Significators with Advantage Filter (Birth Horoscope)
    final (planetSigs, houseSigs) = KP2SignificatorEngine.calculate(
      positions: planetPositions,
      cusps: cusps,
    );

    // 8. Compute Vimshottari Dasha Balance and 4-Level Timeline (Birth Horoscope)
    final (dashaBalance, dashaTimeline) = KP2DashaEngine.calculate(
      moonLongitude: birthMoonPos.siderealLongitude,
      birthDateTime: data.localDateTime,
    );

    return KP2Result(
      birthData: data,
      transitData: effectiveTransit,
      julianDay: jd,
      ayanamsa: ayanamsa,
      ayanamsaDms: ayanamsaDms,
      planetPositions: planetPositions,
      cusps: cusps,
      rulingPlanets: rulingPlanets,
      planetSignificators: planetSigs,
      houseSignificators: houseSigs,
      dashaBalance: dashaBalance,
      dashaTimeline: dashaTimeline,
    );
  }
}
