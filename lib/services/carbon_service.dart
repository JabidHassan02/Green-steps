// lib/services/carbon_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';

class CarbonService {
  final _sb = Supabase.instance.client;

  // Transport emission factors (kg CO2e)
  // - Car: ~0.167 kg/km per vehicle; per-person calculated by dividing by occupancy [39].
  // - Train: ~0.035 kg per passenger-km (UK national rail average order) [39].
  // - Bus: ~0.089 kg per passenger-km (UK DEFRA-based synthesis) [9].
  static const double carPerKm = 0.167; // kg/km vehicle [39]
  static const double trainPerPkm = 0.035; // kg/pkm [39]
  static const double busPerPkm = 0.089; // kg/pkm [9]

  // Electricity factor (kg CO2 per kWh). EIA 2023 ≈ 0.81 lb/kWh ≈ 0.367 kg/kWh (1 lb = 0.453592 kg) [10].
  static const double electricityPerKwh = 0.367; // kg/kWh [10]

  // Diet per-meal rough scalars (kg CO2e per meal). Relative ordering and magnitude reflect global syntheses
  // (meat/dairy >> plant-based) from Our World in Data and similar sources; adjust as needed for locale [19].
  static const Map<String, double> dietPerMeal = {
    'vegan': 0.5,       // kg/meal (lower bound plant-based) [19]
    'vegetarian': 1.0,  // kg/meal (plant + dairy/eggs) [19]
    'chicken': 1.7,     // kg/meal (poultry much lower than beef) [19]
    'mixed': 2.5,       // kg/meal (mixed average) [19]
    'beef': 5.0,        // kg/meal (beef-heavy meal higher footprint) [19]
  };

  double computeTransport(String mode, double km, double occupancy) {
    if (km <= 0) return 0;
    switch (mode) {
      case 'car':
        final perPerson = occupancy <= 0 ? carPerKm : (carPerKm / occupancy);
        return km * perPerson; // kg CO2e [39]
      case 'bus':
        return km * busPerPkm; // kg CO2e [9]
      case 'train':
        return km * trainPerPkm; // kg CO2e [39][36]
      case 'bike':
      case 'walk':
      case 'none':
      default:
        return 0;
    }
  }

  double computeElectricity(double kwh) {
    return kwh <= 0 ? 0 : kwh * electricityPerKwh; // kg CO2e [10]
  }

  double computeDiet(String dietType, int meals) {
    final factor = dietPerMeal[dietType] ?? dietPerMeal['mixed']!;
    return meals <= 0 ? 0 : factor * meals.toDouble(); // kg CO2e [19]
  }

  Future<Map<String, dynamic>> insertCarbonLog({
    required String userId,
    required DateTime date,
    required String transportMode,
    required double transportKm,
    required double carOccupancy,
    required double electricityKwh,
    required String dietType,
    required int dietMeals,
    String? notes,
  }) async {
    final t = computeTransport(transportMode, transportKm, carOccupancy);
    final e = computeElectricity(electricityKwh);
    final d = computeDiet(dietType, dietMeals);
    final total = t + e + d;

    final payload = {
      'user_id': userId,
      'log_date': date.toIso8601String().substring(0, 10),
      'transport_mode': transportMode,
      'transport_distance_km': transportKm,
      'car_occupancy': carOccupancy,
      'electricity_kwh': electricityKwh,
      'diet_type': dietType,
      'notes': notes,
      'total_kg_co2e': double.parse(total.toStringAsFixed(3)),
    };

    // Insert and return the inserted row
    final row = await _sb.from('carbon_logs').insert(payload).select().single();
    return Map<String, dynamic>.from(row);
  }
}
