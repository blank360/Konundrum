import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:unipulse_mobile/controllers/mode_controller.dart';
import 'package:unipulse_mobile/data/bootstrap_fallback.dart';
import 'package:unipulse_mobile/data/gym_storage_repository.dart';
import 'package:unipulse_mobile/models/gym_models.dart';

void main() {
  group('ModeController Night Lock', () {
    test('starts in Day Mode and locks into Night Mode only after waiver acceptance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(modeControllerProvider).isNightMode, isFalse);

      container.read(modeControllerProvider.notifier).unlockNightMode(waiverVersion: 2);
      expect(container.read(modeControllerProvider).isNightMode, isTrue);
      expect(container.read(modeControllerProvider).waiverAcceptedVersion, 2);

      container.read(modeControllerProvider.notifier).exitNightMode();
      expect(container.read(modeControllerProvider).isNightMode, isFalse);
    });
  });

  group('Strict Posting Permissions & Day/Night Separation', () {
    test('only cab_share, sell_stuff, and anon_tea allow user posts', () {
      final snap = BootstrapFallback.create();
      final writable = snap.modules
          .where((m) => m.isStrictlyUserWritable)
          .map((m) => m.id)
          .toSet();

      expect(writable, {'cab_share', 'sell_stuff', 'anon_tea'});
    });

    test('night modules are strictly separated from day modules with 4 read-only modules', () {
      final snap = BootstrapFallback.create();
      final nightMods = snap.modules.where((m) => m.isNightOnly).toList();
      final nightIds = nightMods.map((m) => m.id).toSet();
      final dayIds = snap.modules.where((m) => !m.isNightOnly).map((m) => m.id).toSet();

      expect(nightIds, {
        'house_parties',
        'clubbing_guestlist',
        'live_vibes',
        'club_deals',
      });
      expect(nightMods.every((m) => !m.isStrictlyUserWritable), isTrue);
      expect(nightIds.intersection(dayIds), isEmpty);

      for (final id in ['live_vibes', 'club_deals']) {
        expect(snap.itemsByModule[id]?.length, 2, reason: 'Expected 2 items in $id');
      }

      expect(snap.modules.any((m) => m.id == 'gym_nutrition' && !m.isNightOnly), isTrue);
    });
  });

  group('Gym & Mess Macro Lab Calculations', () {
    test('calculates mess dish calories from macros and Epley 1RM accurately', () {
      final kcal = GymStorageRepository.computeCaloriesFromMacros(
        proteinG: 25,
        carbsG: 50,
        fatG: 10,
      );
      expect(kcal, 390); // 25*4 + 50*4 + 10*9

      final targets = GymStorageRepository.calculateTargets(
        weightKg: 70,
        heightCm: 175,
        age: 20,
        isMale: true,
        activityMultiplier: 1.55,
        goalPhase: 'Lean Bulk',
        activeSplit: 'Push / Pull / Legs',
      );
      expect(targets.proteinGoalG, 140);
      expect(targets.calorieGoal, greaterThan(2500));

      const lift = WorkoutLogEntry(
        id: 'w1',
        dateKey: '2026-12-23',
        exercise: 'Bench Press',
        sets: 4,
        reps: 10,
        weightKg: 60,
        splitTag: 'Push',
      );
      expect(lift.estimatedOneRm, closeTo(80.0, 0.1));
    });
  });
}
