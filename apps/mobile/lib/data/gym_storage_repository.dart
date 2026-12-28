import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

import '../models/gym_models.dart';

/// 100% On-Device Storage for Gym & Mess Macro Lab.
/// Never sends or stores personal nutrition, body measurements, workouts, or R&D notes on Firebase.
class GymStorageRepository {
  GymStorageRepository(this._box);

  static const String gymBoxName = 'konundrum_gym_local';
  static const String _stateKey = '@konundrum_gym_state_v1';

  final Box<dynamic> _box;

  static const List<MessPreset> builtInMessPresets = [
    MessPreset(id: 'm_eggs', name: '2 Boiled Eggs', servingLabel: '2 eggs', calories: 156, proteinG: 12.6, carbsG: 1.1, fatG: 10.6),
    MessPreset(id: 'm_omelette', name: '2-Egg Mess Omelette', servingLabel: '1 plate', calories: 190, proteinG: 13.0, carbsG: 2.0, fatG: 14.0),
    MessPreset(id: 'm_paneer', name: 'Mess Paneer Bhurji', servingLabel: '150 g', calories: 340, proteinG: 21.0, carbsG: 9.0, fatG: 24.0),
    MessPreset(id: 'm_chicken', name: 'Hostel Chicken Curry', servingLabel: '200 g', calories: 320, proteinG: 28.0, carbsG: 8.0, fatG: 18.0),
    MessPreset(id: 'm_dal', name: 'Dal Tadka / Yellow Dal', servingLabel: '1 bowl', calories: 180, proteinG: 9.0, carbsG: 24.0, fatG: 5.0),
    MessPreset(id: 'm_roti', name: '2 Whole Wheat Rotis', servingLabel: '2 rotis', calories: 210, proteinG: 6.5, carbsG: 42.0, fatG: 1.5),
    MessPreset(id: 'm_rice', name: 'Steamed Mess Rice', servingLabel: '1 plate', calories: 260, proteinG: 5.0, carbsG: 57.0, fatG: 0.6),
    MessPreset(id: 'm_rajma', name: 'Rajma Chawal Bowl', servingLabel: '1 full plate', calories: 390, proteinG: 14.0, carbsG: 68.0, fatG: 6.5),
    MessPreset(id: 'm_curd', name: 'Fresh Curd / Dahi', servingLabel: '150 g cup', calories: 95, proteinG: 5.2, carbsG: 7.0, fatG: 4.8),
    MessPreset(id: 'm_whey', name: '1 Scoop Whey Protein', servingLabel: '30 g scoop', calories: 120, proteinG: 24.0, carbsG: 2.5, fatG: 1.5),
    MessPreset(id: 'm_poha', name: 'Mess Poha + Peanuts', servingLabel: '1 plate', calories: 250, proteinG: 5.5, carbsG: 42.0, fatG: 6.5),
    MessPreset(id: 'm_sprouts', name: 'Moong Sprouts Chaat', servingLabel: '1 bowl', calories: 165, proteinG: 11.5, carbsG: 26.0, fatG: 1.2),
    MessPreset(id: 'm_pb', name: 'Banana + 1 Tbsp Peanut Butter', servingLabel: 'pre-workout', calories: 205, proteinG: 5.5, carbsG: 30.0, fatG: 8.2),
    MessPreset(id: 'm_idli', name: '3 Idlis + Sambar', servingLabel: '1 plate', calories: 240, proteinG: 8.0, carbsG: 46.0, fatG: 2.5),
  ];

  static const List<String> dailyHabitsCatalog = [
    'Hit Protein Goal',
    'Creatine 5g Taken',
    '8,000+ Steps',
    '7.5h+ Sleep',
    'Mess Hydration Target',
  ];

  static int computeCaloriesFromMacros({
    required double proteinG,
    required double carbsG,
    required double fatG,
  }) {
    return (proteinG * 4 + carbsG * 4 + fatG * 9).round();
  }

  /// Mifflin-St Jeor TDEE + Goal adjustment
  static GymTargets calculateTargets({
    required double weightKg,
    required double heightCm,
    required int age,
    required bool isMale,
    required double activityMultiplier,
    required String goalPhase,
    required String activeSplit,
  }) {
    final bmr = (10 * weightKg) +
        (6.25 * heightCm) -
        (5 * age) +
        (isMale ? 5 : -161);
    final tdee = bmr * activityMultiplier;

    final double adjustedCalories;
    switch (goalPhase) {
      case 'Cut':
        adjustedCalories = tdee - 400;
        break;
      case 'Lean Bulk':
        adjustedCalories = tdee + 300;
        break;
      case 'Recomp':
        adjustedCalories = tdee - 100;
        break;
      default:
        adjustedCalories = tdee;
    }

    final calories = adjustedCalories.clamp(1400, 4500).round();
    final protein = (weightKg * 2.0).round().clamp(70, 260);
    final fat = ((calories * 0.25) / 9).round().clamp(35, 140);
    final remainingKcal = (calories - (protein * 4) - (fat * 9)).clamp(200, 3000);
    final carbs = (remainingKcal / 4).round();
    final waterMl = (weightKg * 45).round().clamp(2500, 5500);

    return GymTargets(
      calorieGoal: calories,
      proteinGoalG: protein,
      carbsGoalG: carbs,
      fatGoalG: fat,
      waterGoalMl: waterMl,
      goalPhase: goalPhase,
      activeSplit: activeSplit,
    );
  }

  GymLocalState loadSync() {
    final raw = _box.get(_stateKey) as String?;
    if (raw != null && raw.isNotEmpty) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final waterRaw = (json['waterByDate'] as Map<String, dynamic>?) ?? const {};
        final habitsRaw = (json['habitsByDate'] as Map<String, dynamic>?) ?? const {};

        return GymLocalState(
          targets: GymTargets.fromJson(
            (json['targets'] as Map<String, dynamic>?) ?? const {},
          ),
          meals: (json['meals'] as List<dynamic>? ?? const [])
              .map((e) => MessMealEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
          customPresets: (json['customPresets'] as List<dynamic>? ?? const [])
              .map((e) => MessPreset.fromJson(e as Map<String, dynamic>))
              .toList(),
          measurements: (json['measurements'] as List<dynamic>? ?? const [])
              .map((e) => BodyMeasurementEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
          workouts: (json['workouts'] as List<dynamic>? ?? const [])
              .map((e) => WorkoutLogEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
          rndNotes: (json['rndNotes'] as List<dynamic>? ?? const [])
              .map((e) => GymRnDNote.fromJson(e as Map<String, dynamic>))
              .toList(),
          waterByDate: waterRaw.map((k, v) => MapEntry(k, (v as num).toInt())),
          habitsByDate: habitsRaw.map(
            (k, v) => MapEntry(
              k,
              (v as List<dynamic>).map((item) => item.toString()).toList(),
            ),
          ),
        );
      } catch (_) {
        // Fall through to clean local seed
      }
    }

    return GymLocalState(
      targets: GymTargets.defaults(),
      meals: const [],
      customPresets: const [],
      measurements: const [],
      workouts: const [],
      rndNotes: [
        GymRnDNote(
          id: 'rnd_seed_1',
          title: 'Hostel Mess Protein Boost Protocol',
          hypothesis:
              'Pairing 1 bowl Dal + 150g Curd at lunch and adding 1 scoop Whey after evening lift reliably hits 135g+ protein on mess food.',
          category: 'Mess Hack',
          status: 'Validated',
          updatedAt: DateTime.now().toIso8601String(),
        ),
      ],
      waterByDate: const {},
      habitsByDate: const {},
    );
  }

  Future<void> save(GymLocalState state) async {
    final encoded = jsonEncode({
      'targets': state.targets.toJson(),
      'meals': state.meals.map((e) => e.toJson()).toList(),
      'customPresets': state.customPresets.map((e) => e.toJson()).toList(),
      'measurements': state.measurements.map((e) => e.toJson()).toList(),
      'workouts': state.workouts.map((e) => e.toJson()).toList(),
      'rndNotes': state.rndNotes.map((e) => e.toJson()).toList(),
      'waterByDate': state.waterByDate,
      'habitsByDate': state.habitsByDate,
    });
    await _box.put(_stateKey, encoded);
  }
}
