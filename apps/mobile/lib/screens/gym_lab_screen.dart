import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../controllers/gym_controller.dart';
import '../core/theme.dart';
import '../data/gym_storage_repository.dart';
import '../models/gym_models.dart';

class GymLabScreen extends ConsumerStatefulWidget {
  const GymLabScreen({super.key});

  @override
  ConsumerState<GymLabScreen> createState() => _GymLabScreenState();
}

class _GymLabScreenState extends ConsumerState<GymLabScreen> {
  int _tabIndex = 0; // 0: Mess & Kcal, 1: Measure, 2: Follow, 3: R&D Lab

  static const _emerald = Color(0xFF10B981);
  static const _amber = Color(0xFFF59E0B);
  static const _blue = Color(0xFF3B82F6);
  static const _violet = Color(0xFF8B5CF6);

  Future<void> _openTdeeCalculatorModal(GymTargets current) async {
    final weightCtrl = TextEditingController(text: '70');
    final heightCtrl = TextEditingController(text: '175');
    final ageCtrl = TextEditingController(text: '20');
    bool isMale = true;
    double activity = 1.55;
    String goalPhase = current.goalPhase;
    String split = current.activeSplit;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TDEE & Macro Goal Calculator',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Saved privately on your device (never sent to Firebase).',
                  style: TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: heightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Height (cm)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: ageCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Age',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Male'),
                      selected: isMale,
                      onSelected: (_) => setModalState(() => isMale = true),
                    ),
                    ChoiceChip(
                      label: const Text('Female'),
                      selected: !isMale,
                      onSelected: (_) => setModalState(() => isMale = false),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text('Goal Phase', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: ['Cut', 'Recomp', 'Maintain', 'Lean Bulk']
                      .map(
                        (p) => ChoiceChip(
                          label: Text(p),
                          selected: goalPhase == p,
                          onSelected: (_) => setModalState(() => goalPhase = p),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<double>(
                  initialValue: activity,
                  decoration: InputDecoration(
                    labelText: 'Gym Activity Level',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  items: const [
                    DropdownMenuItem(value: 1.375, child: Text('Light (2–3 gym days/wk)')),
                    DropdownMenuItem(value: 1.55, child: Text('Moderate (4–5 gym days/wk)')),
                    DropdownMenuItem(value: 1.725, child: Text('High (6+ gym days + steps)')),
                  ],
                  onChanged: (v) => setModalState(() => activity = v ?? 1.55),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final w = double.tryParse(weightCtrl.text) ?? 70;
                      final h = double.tryParse(heightCtrl.text) ?? 175;
                      final age = int.tryParse(ageCtrl.text) ?? 20;
                      final nextTargets = GymStorageRepository.calculateTargets(
                        weightKg: w,
                        heightCm: h,
                        age: age,
                        isMale: isMale,
                        activityMultiplier: activity,
                        goalPhase: goalPhase,
                        activeSplit: split,
                      );
                      await ref.read(gymControllerProvider.notifier).updateTargets(nextTargets);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Apply Calculated Targets'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPresetLogSheet(MessPreset preset) async {
    String slot = 'Lunch';
    double servings = 1.0;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final totalKcal = (preset.calories * servings).round();
          final totalP = (preset.proteinG * servings).toStringAsFixed(1);
          final totalC = (preset.carbsG * servings).toStringAsFixed(1);
          final totalF = (preset.fatG * servings).toStringAsFixed(1);

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(preset.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                Text(
                  '${preset.servingLabel} • $totalKcal kcal ($totalP g P • $totalC g C • $totalF g F)',
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.dayMuted),
                ),
                const SizedBox(height: 14),
                const Text('Meal Slot', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: ['Breakfast', 'Lunch', 'Pre-Workout', 'Dinner', 'Snacks']
                      .map(
                        (s) => ChoiceChip(
                          label: Text(s, style: const TextStyle(fontSize: 12)),
                          selected: slot == s,
                          onSelected: (_) => setModalState(() => slot = s),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 12),
                const Text('Servings', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  children: [0.5, 1.0, 1.5, 2.0]
                      .map(
                        (mult) => ChoiceChip(
                          label: Text('${mult}x'),
                          selected: servings == mult,
                          onSelected: (_) => setModalState(() => servings = mult),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      await ref.read(gymControllerProvider.notifier).logMessMeal(
                            slot: slot,
                            name: preset.name,
                            servings: servings,
                            calories: preset.calories,
                            proteinG: preset.proteinG,
                            carbsG: preset.carbsG,
                            fatG: preset.fatG,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Add $totalKcal kcal to $slot'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openCustomMessCalculatorSheet() async {
    final nameCtrl = TextEditingController();
    final proteinCtrl = TextEditingController(text: '20');
    final carbsCtrl = TextEditingController(text: '45');
    final fatCtrl = TextEditingController(text: '10');
    final kcalCtrl = TextEditingController(text: '350');
    bool autoCalc = true;
    bool savePreset = true;
    String slot = 'Lunch';

    void recalc() {
      if (!autoCalc) return;
      final p = double.tryParse(proteinCtrl.text) ?? 0;
      final c = double.tryParse(carbsCtrl.text) ?? 0;
      final f = double.tryParse(fatCtrl.text) ?? 0;
      kcalCtrl.text = GymStorageRepository.computeCaloriesFromMacros(
        proteinG: p,
        carbsG: c,
        fatG: f,
      ).toString();
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mess Dish & Calorie Calculator',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Put your hostel mess dish & macros — calories auto-calculate via 4P + 4C + 9F.',
                  style: TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Mess Dish Name (e.g. Chole + 3 Roti)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Breakfast', 'Lunch', 'Pre-Workout', 'Dinner', 'Snacks']
                      .map(
                        (s) => ChoiceChip(
                          label: Text(s, style: const TextStyle(fontSize: 12)),
                          selected: slot == s,
                          onSelected: (_) => setModalState(() => slot = s),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: proteinCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(recalc),
                        decoration: InputDecoration(
                          labelText: 'Protein (g)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: carbsCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(recalc),
                        decoration: InputDecoration(
                          labelText: 'Carbs (g)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fatCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setModalState(recalc),
                        decoration: InputDecoration(
                          labelText: 'Fat (g)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: kcalCtrl,
                        keyboardType: TextInputType.number,
                        readOnly: autoCalc,
                        decoration: InputDecoration(
                          labelText: 'Calculated Calories (kcal)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilterChip(
                      label: const Text('Auto 4·4·9'),
                      selected: autoCalc,
                      onSelected: (v) => setModalState(() {
                        autoCalc = v;
                        recalc();
                      }),
                    ),
                  ],
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: savePreset,
                  onChanged: (v) => setModalState(() => savePreset = v ?? true),
                  title: const Text(
                    'Save to My Mess Presets for 1-tap reuse',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) return;
                      await ref.read(gymControllerProvider.notifier).logMessMeal(
                            slot: slot,
                            name: name,
                            servings: 1.0,
                            calories: int.tryParse(kcalCtrl.text) ?? 0,
                            proteinG: double.tryParse(proteinCtrl.text) ?? 0,
                            carbsG: double.tryParse(carbsCtrl.text) ?? 0,
                            fatG: double.tryParse(fatCtrl.text) ?? 0,
                            saveAsCustomPreset: savePreset,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _emerald,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Log Mess Meal Locally'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openMeasureSheet() async {
    final weightCtrl = TextEditingController();
    final bfCtrl = TextEditingController();
    final waistCtrl = TextEditingController();
    final chestCtrl = TextEditingController();
    final armsCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Log Body Measurements',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: weightCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Weight (kg)*',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: bfCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Body Fat %',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: waistCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Waist (cm)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: chestCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Chest (cm)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: armsCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Arms (cm)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(
                  labelText: 'Optional Check-in Note (e.g. Fasted morning)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final w = double.tryParse(weightCtrl.text);
                    if (w == null || w <= 0) return;
                    await ref.read(gymControllerProvider.notifier).logMeasurement(
                          weightKg: w,
                          bodyFatPct: double.tryParse(bfCtrl.text),
                          waistCm: double.tryParse(waistCtrl.text),
                          chestCm: double.tryParse(chestCtrl.text),
                          armsCm: double.tryParse(armsCtrl.text),
                          note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
                        );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Save Measurement Locally'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openWorkoutSheet() async {
    final exCtrl = TextEditingController();
    final setsCtrl = TextEditingController(text: '4');
    final repsCtrl = TextEditingController(text: '8');
    final weightCtrl = TextEditingController(text: '60');
    String splitTag = 'Push';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Log Strength Lift',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Push', 'Pull', 'Legs', 'Upper', 'Lower', 'Cardio']
                      .map(
                        (s) => ChoiceChip(
                          label: Text(s),
                          selected: splitTag == s,
                          onSelected: (_) => setModalState(() => splitTag = s),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: exCtrl,
                  decoration: InputDecoration(
                    labelText: 'Exercise (e.g. Incline Dumbbell Press)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: setsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Sets',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: repsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Reps',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final ex = exCtrl.text.trim();
                      if (ex.isEmpty) return;
                      await ref.read(gymControllerProvider.notifier).logWorkout(
                            exercise: ex,
                            sets: int.tryParse(setsCtrl.text) ?? 3,
                            reps: int.tryParse(repsCtrl.text) ?? 8,
                            weightKg: double.tryParse(weightCtrl.text) ?? 0,
                            splitTag: splitTag,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _violet,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Save Lift & Calculate 1RM'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openRnDSheet() async {
    final titleCtrl = TextEditingController();
    final hypCtrl = TextEditingController();
    String category = 'Mess Hack';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'New Fitness R&D Experiment',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['Mess Hack', 'Nutrition', 'Training', 'Recovery']
                      .map(
                        (c) => ChoiceChip(
                          label: Text(c),
                          selected: category == c,
                          onSelected: (_) => setModalState(() => category = c),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: 'Experiment Title',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hypCtrl,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: 'Hypothesis, protocol & measurable observation',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () async {
                      final t = titleCtrl.text.trim();
                      final h = hypCtrl.text.trim();
                      if (t.isEmpty || h.isEmpty) return;
                      await ref.read(gymControllerProvider.notifier).addRnDNote(
                            title: t,
                            hypothesis: h,
                            category: category,
                          );
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _amber,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Save R&D Note Locally'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gym = ref.watch(gymControllerProvider);
    final today = GymController.todayKey();
    final todayMeals = gym.meals.where((m) => m.dateKey == today).toList();
    final todayWater = gym.waterByDate[today] ?? 0;
    final todayHabits = gym.habitsByDate[today] ?? const <String>[];

    final totalKcal = todayMeals.fold<int>(0, (sum, m) => sum + m.calories);
    final totalP = todayMeals.fold<double>(0, (sum, m) => sum + m.proteinG);
    final totalC = todayMeals.fold<double>(0, (sum, m) => sum + m.carbsG);
    final totalF = todayMeals.fold<double>(0, (sum, m) => sum + m.fatG);
    final kcalProgress = (totalKcal / math.max(1, gym.targets.calorieGoal)).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Gym & Mess Macro Lab',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: () => _openTdeeCalculatorModal(gym.targets),
            icon: const Icon(LucideIcons.activity, size: 20),
            tooltip: 'TDEE & Macro Targets',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 36),
        children: [
          // Local-Only Privacy Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
            decoration: BoxDecoration(
              color: _emerald.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _emerald.withValues(alpha: 0.25)),
            ),
            child: const Row(
              children: [
                Icon(LucideIcons.smartphone, size: 16, color: _emerald),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '100% Stored on Device (Hive) • Zero Firebase or cloud tracking',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF047857),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Macro Ring & Water Hero Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.dayBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 96,
                      height: 96,
                      child: CustomPaint(
                        painter: _MacroRingPainter(
                          progress: kcalProgress,
                          color: totalKcal > gym.targets.calorieGoal ? _amber : _emerald,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$totalKcal',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.dayInk,
                                ),
                              ),
                              Text(
                                '/ ${gym.targets.calorieGoal}',
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  color: AppTheme.dayMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Phase: ${gym.targets.goalPhase}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.dayInk,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _openTdeeCalculatorModal(gym.targets),
                                child: const Text(
                                  'Edit Goal',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _emerald,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _MacroBar(
                            label: 'Protein',
                            value: totalP,
                            goal: gym.targets.proteinGoalG.toDouble(),
                            color: _emerald,
                          ),
                          const SizedBox(height: 6),
                          _MacroBar(
                            label: 'Carbs',
                            value: totalC,
                            goal: gym.targets.carbsGoalG.toDouble(),
                            color: _blue,
                          ),
                          const SizedBox(height: 6),
                          _MacroBar(
                            label: 'Fat',
                            value: totalF,
                            goal: gym.targets.fatGoalG.toDouble(),
                            color: _amber,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F9FF),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.droplets, size: 17, color: Color(0xFF0284C7)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Water: ${(todayWater / 1000).toStringAsFixed(2)}L / ${(gym.targets.waterGoalMl / 1000).toStringAsFixed(1)}L',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0369A1),
                          ),
                        ),
                      ),
                      _WaterChip(
                        label: '+250ml',
                        onTap: () => ref.read(gymControllerProvider.notifier).addWaterMl(250),
                      ),
                      const SizedBox(width: 6),
                      _WaterChip(
                        label: '+500ml',
                        onTap: () => ref.read(gymControllerProvider.notifier).addWaterMl(500),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Smooth Segmented Navigation
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.dayBorder),
            ),
            child: Row(
              children: [
                _LabTab(label: 'Mess & Kcal', selected: _tabIndex == 0, onTap: () => setState(() => _tabIndex = 0)),
                _LabTab(label: 'Measure', selected: _tabIndex == 1, onTap: () => setState(() => _tabIndex = 1)),
                _LabTab(label: 'Follow', selected: _tabIndex == 2, onTap: () => setState(() => _tabIndex = 2)),
                _LabTab(label: 'R&D Lab', selected: _tabIndex == 3, onTap: () => setState(() => _tabIndex = 3)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_tabIndex) {
              0 => _buildMessTab(gym, todayMeals),
              1 => _buildMeasureTab(gym),
              2 => _buildFollowTab(gym, today, todayHabits),
              _ => _buildRnDTab(gym),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMessTab(GymLocalState gym, List<MessMealEntry> todayMeals) {
    final allPresets = [...gym.customPresets, ...GymStorageRepository.builtInMessPresets];
    return Column(
      key: const ValueKey('mess_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '1-Tap Hostel Mess & Presets',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            FilledButton.icon(
              onPressed: _openCustomMessCalculatorSheet,
              icon: const Icon(LucideIcons.plus, size: 15),
              label: const Text('Custom Dish'),
              style: FilledButton.styleFrom(
                backgroundColor: _emerald,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: allPresets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, idx) {
              final p = allPresets[idx];
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _openPresetLogSheet(p),
                child: Container(
                  width: 162,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: p.isCustom ? _emerald.withValues(alpha: 0.5) : AppTheme.dayBorder,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${p.calories} kcal',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: _emerald,
                            ),
                          ),
                          Text(
                            '${p.proteinG.toStringAsFixed(0)}g P',
                            style: const TextStyle(fontSize: 11, color: AppTheme.dayMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Today\'s Mess Log (${todayMeals.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        if (todayMeals.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Center(
                child: Text(
                  'Tap any hostel mess preset above or "+ Custom Dish" to calculate today\'s calories.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppTheme.dayMuted),
                ),
              ),
            ),
          )
        else
          ...todayMeals.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                  title: Text(
                    m.name,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: Text(
                    '${m.slot} • ${m.servings}x  |  ${m.proteinG}g P · ${m.carbsG}g C · ${m.fatG}g F',
                    style: const TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${m.calories} kcal',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: _emerald,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.trash2, size: 16, color: AppTheme.dayMuted),
                        onPressed: () => ref.read(gymControllerProvider.notifier).deleteMeal(m.id),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMeasureTab(GymLocalState gym) {
    final entries = gym.measurements;
    return Column(
      key: const ValueKey('measure_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Body & Weight Progress',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            FilledButton.icon(
              onPressed: _openMeasureSheet,
              icon: const Icon(LucideIcons.scale, size: 15),
              label: const Text('Log Stats'),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (entries.length >= 2) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Weight Trend (kg)',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 90,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WeightSparklinePainter(
                        weights: entries.reversed.take(10).map((e) => e.weightKg).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (entries.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(
                child: Text(
                  'Log your morning weight, waist, chest & arms to track lean progress privately.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppTheme.dayMuted),
                ),
              ),
            ),
          )
        else
          ...entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  title: Text(
                    '${e.weightKg.toStringAsFixed(1)} kg'
                    '${e.bodyFatPct != null ? ' • ${e.bodyFatPct!.toStringAsFixed(1)}% BF' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                  ),
                  subtitle: Text(
                    [
                      e.dateKey,
                      if (e.waistCm != null) 'Waist ${e.waistCm}cm',
                      if (e.chestCm != null) 'Chest ${e.chestCm}cm',
                      if (e.armsCm != null) 'Arms ${e.armsCm}cm',
                      if (e.note != null) e.note!,
                    ].join(' · '),
                    style: const TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                  ),
                  trailing: IconButton(
                    icon: const Icon(LucideIcons.trash2, size: 16, color: AppTheme.dayMuted),
                    onPressed: () =>
                        ref.read(gymControllerProvider.notifier).deleteMeasurement(e.id),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildFollowTab(GymLocalState gym, String today, List<String> todayHabits) {
    final todayWorkouts = gym.workouts.where((w) => w.dateKey == today).toList();
    return Column(
      key: const ValueKey('follow_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Daily Gym Routine Checklist',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: GymStorageRepository.dailyHabitsCatalog.map((habit) {
              final done = todayHabits.contains(habit);
              return CheckboxListTile(
                value: done,
                activeColor: _emerald,
                onChanged: (_) => ref.read(gymControllerProvider.notifier).toggleHabit(habit),
                title: Text(
                  habit,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done ? AppTheme.dayMuted : AppTheme.dayInk,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Workout & 1RM Tracker',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            FilledButton.icon(
              onPressed: _openWorkoutSheet,
              icon: const Icon(LucideIcons.dumbbell, size: 15),
              label: const Text('Log Lift'),
              style: FilledButton.styleFrom(
                backgroundColor: _violet,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (todayWorkouts.isEmpty && gym.workouts.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(22),
              child: Center(
                child: Text(
                  'Log your compound & isolation lifts to track progressive overload and Est. 1RM.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppTheme.dayMuted),
                ),
              ),
            ),
          )
        else
          ...gym.workouts.take(20).map(
                (w) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: ListTile(
                      title: Text(
                        w.exercise,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${w.splitTag} · ${w.sets}x${w.reps} @ ${w.weightKg}kg (${w.dateKey})',
                        style: const TextStyle(fontSize: 12, color: AppTheme.dayMuted),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: _violet.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '1RM ${w.estimatedOneRm.toStringAsFixed(0)}kg',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: _violet,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.trash2, size: 16, color: AppTheme.dayMuted),
                            onPressed: () =>
                                ref.read(gymControllerProvider.notifier).deleteWorkout(w.id),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
      ],
    );
  }

  Widget _buildRnDTab(GymLocalState gym) {
    return Column(
      key: const ValueKey('rnd_tab'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Personal R&D Lab',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
            ),
            FilledButton.icon(
              onPressed: _openRnDSheet,
              icon: const Icon(LucideIcons.flaskConical, size: 15),
              label: const Text('New Note'),
              style: FilledButton.styleFrom(
                backgroundColor: _amber,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ...gym.rndNotes.map((n) {
          final statusColor = n.status == 'Validated'
              ? _emerald
              : (n.status == 'Dropped' ? const Color(0xFFEF4444) : _amber);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            n.category,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => ref.read(gymControllerProvider.notifier).cycleRnDStatus(n.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${n.status} (tap)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(LucideIcons.trash2, size: 15, color: AppTheme.dayMuted),
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              ref.read(gymControllerProvider.notifier).deleteRnDNote(n.id),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(n.title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      n.hypothesis,
                      style: const TextStyle(fontSize: 13, color: AppTheme.dayMuted, height: 1.45),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _LabTab extends StatelessWidget {
  const _LabTab({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFF0F172A) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.dayMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.value,
    required this.goal,
    required this.color,
  });

  final String label;
  final double value;
  final double goal;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = (value / math.max(1, goal)).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            Text(
              '${value.toStringAsFixed(0)} / ${goal.toStringAsFixed(0)}g',
              style: const TextStyle(fontSize: 11, color: AppTheme.dayMuted),
            ),
          ],
        ),
        const SizedBox(height: 3),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 6,
            backgroundColor: const Color(0xFFF1F5F9),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _WaterChip extends StatelessWidget {
  const _WaterChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFBAE6FD)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0284C7),
          ),
        ),
      ),
    );
  }
}

class _MacroRingPainter extends CustomPainter {
  _MacroRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 6;

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..color = const Color(0xFFF1F5F9);
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _MacroRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _WeightSparklinePainter extends CustomPainter {
  _WeightSparklinePainter({required this.weights});

  final List<double> weights;

  @override
  void paint(Canvas canvas, Size size) {
    if (weights.length < 2) return;
    final minW = weights.reduce(math.min);
    final maxW = weights.reduce(math.max);
    final span = math.max(0.5, maxW - minW);

    final path = Path();
    final points = <Offset>[];

    for (var i = 0; i < weights.length; i++) {
      final x = (i / (weights.length - 1)) * size.width;
      final y = size.height - (((weights[i] - minW) / span) * (size.height - 16)) - 8;
      final pt = Offset(x, y);
      points.add(pt);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3B82F6);
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = const Color(0xFF2563EB);
    for (final pt in points) {
      canvas.drawCircle(pt, 3.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WeightSparklinePainter oldDelegate) =>
      oldDelegate.weights != weights;
}
