import 'package:flutter/material.dart';
import 'kp_ruling_planets_model.dart';
import 'kp_ruling_planets_screen.dart';

void openKPRulingPlanets({
  required BuildContext context,
  required DateTime consultationDateTime,
  required String consultationPlace,
  required double transitLagnaNirayana,
  required double transitMoonNirayana,
  required double birthLagnaNirayana,
  required double birthMoonNirayana,
}) {
  final calculator = KPRulingPlanetsCalculator();

  final result = calculator.calculate(
    queryTime: consultationDateTime,
    place: consultationPlace,
    transitLagnaLongitude: transitLagnaNirayana,
    transitMoonLongitude: transitMoonNirayana,
    birthLagnaLongitude: birthLagnaNirayana,
    birthMoonLongitude: birthMoonNirayana,
  );

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => KPRulingPlanetsScreen(
        result: result,
      ),
    ),
  );
}
