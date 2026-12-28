import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:uuid/uuid.dart';

import '../data/gym_storage_repository.dart';
import '../models/gym_models.dart';

final gymHiveBoxProvider = Provider<Box<dynamic>>((ref) {
  throw UnimplementedError('gymHiveBoxProvider must be overridden in main()');
});

final gymStorageRepositoryProvider = Provider<GymStorageRepository>((ref) {
  return GymStorageRepository(ref.watch(gymHiveBoxProvider));
});

class GymController extends Notifier<GymLocalState> {
  final Uuid _uuid = const Uuid();

  static String todayKey([DateTime? dt]) {
    final d = dt ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  @override
  GymLocalState build() {
    final repo = ref.watch(gymStorageRepositoryProvider);
    return repo.loadSync();
  }

  Future<void> _commit(GymLocalState next) async {
    state = next;
    await ref.read(gymStorageRepositoryProvider).save(next);
  }

  Future<void> updateTargets(GymTargets targets) async {
    await _commit(state.copyWith(targets: targets));
  }

  Future<void> logMessMeal({
    required String slot,
    required String name,
    required double servings,
    required int calories,
    required double proteinG,
    required double carbsG,
    required double fatG,
    bool saveAsCustomPreset = false,
  }) async {
    final entry = MessMealEntry(
      id: 'meal_${_uuid.v4().substring(0, 8)}',
      dateKey: todayKey(),
      slot: slot,
      name: name,
      servings: servings,
      calories: (calories * servings).round(),
      proteinG: double.parse((proteinG * servings).toStringAsFixed(1)),
      carbsG: double.parse((carbsG * servings).toStringAsFixed(1)),
      fatG: double.parse((fatG * servings).toStringAsFixed(1)),
      createdAt: DateTime.now().toIso8601String(),
    );

    final nextPresets = [...state.customPresets];
    if (saveAsCustomPreset) {
      nextPresets.insert(
        0,
        MessPreset(
          id: 'cp_${_uuid.v4().substring(0, 8)}',
          name: name,
          servingLabel: '1 mess serving',
          calories: calories,
          proteinG: proteinG,
          carbsG: carbsG,
          fatG: fatG,
          isCustom: true,
        ),
      );
    }

    await _commit(
      state.copyWith(
        meals: [entry, ...state.meals],
        customPresets: nextPresets,
      ),
    );
  }

  Future<void> deleteMeal(String id) async {
    await _commit(
      state.copyWith(
        meals: state.meals.where((m) => m.id != id).toList(),
      ),
    );
  }

  Future<void> deleteCustomPreset(String id) async {
    await _commit(
      state.copyWith(
        customPresets: state.customPresets.where((p) => p.id != id).toList(),
      ),
    );
  }

  Future<void> addWaterMl(int deltaMl) async {
    final key = todayKey();
    final current = state.waterByDate[key] ?? 0;
    final nextMap = {...state.waterByDate};
    nextMap[key] = (current + deltaMl).clamp(0, 12000);
    await _commit(state.copyWith(waterByDate: nextMap));
  }

  Future<void> logMeasurement({
    required double weightKg,
    double? bodyFatPct,
    double? waistCm,
    double? chestCm,
    double? armsCm,
    String? note,
  }) async {
    final entry = BodyMeasurementEntry(
      id: 'bm_${_uuid.v4().substring(0, 8)}',
      dateKey: todayKey(),
      weightKg: weightKg,
      bodyFatPct: bodyFatPct,
      waistCm: waistCm,
      chestCm: chestCm,
      armsCm: armsCm,
      note: note,
    );
    await _commit(
      state.copyWith(measurements: [entry, ...state.measurements]),
    );
  }

  Future<void> deleteMeasurement(String id) async {
    await _commit(
      state.copyWith(
        measurements: state.measurements.where((m) => m.id != id).toList(),
      ),
    );
  }

  Future<void> logWorkout({
    required String exercise,
    required int sets,
    required int reps,
    required double weightKg,
    required String splitTag,
  }) async {
    final entry = WorkoutLogEntry(
      id: 'wo_${_uuid.v4().substring(0, 8)}',
      dateKey: todayKey(),
      exercise: exercise,
      sets: sets,
      reps: reps,
      weightKg: weightKg,
      splitTag: splitTag,
    );
    await _commit(state.copyWith(workouts: [entry, ...state.workouts]));
  }

  Future<void> deleteWorkout(String id) async {
    await _commit(
      state.copyWith(
        workouts: state.workouts.where((w) => w.id != id).toList(),
      ),
    );
  }

  Future<void> toggleHabit(String habit) async {
    final key = todayKey();
    final current = [...(state.habitsByDate[key] ?? const <String>[])];
    if (current.contains(habit)) {
      current.remove(habit);
    } else {
      current.add(habit);
    }
    final nextMap = {...state.habitsByDate, key: current};
    await _commit(state.copyWith(habitsByDate: nextMap));
  }

  Future<void> addRnDNote({
    required String title,
    required String hypothesis,
    required String category,
  }) async {
    final note = GymRnDNote(
      id: 'rnd_${_uuid.v4().substring(0, 8)}',
      title: title,
      hypothesis: hypothesis,
      category: category,
      status: 'Testing',
      updatedAt: DateTime.now().toIso8601String(),
    );
    await _commit(state.copyWith(rndNotes: [note, ...state.rndNotes]));
  }

  Future<void> cycleRnDStatus(String id) async {
    const order = ['Testing', 'Validated', 'Dropped'];
    final next = state.rndNotes.map((n) {
      if (n.id != id) return n;
      final idx = order.indexOf(n.status);
      final nextStatus = order[(idx + 1) % order.length];
      return n.copyWith(
        status: nextStatus,
        updatedAt: DateTime.now().toIso8601String(),
      );
    }).toList();
    await _commit(state.copyWith(rndNotes: next));
  }

  Future<void> deleteRnDNote(String id) async {
    await _commit(
      state.copyWith(
        rndNotes: state.rndNotes.where((n) => n.id != id).toList(),
      ),
    );
  }
}

final gymControllerProvider =
    NotifierProvider<GymController, GymLocalState>(GymController.new);
