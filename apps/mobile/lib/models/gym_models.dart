class GymTargets {
  const GymTargets({
    required this.calorieGoal,
    required this.proteinGoalG,
    required this.carbsGoalG,
    required this.fatGoalG,
    required this.waterGoalMl,
    required this.goalPhase,
    required this.activeSplit,
  });

  final int calorieGoal;
  final int proteinGoalG;
  final int carbsGoalG;
  final int fatGoalG;
  final int waterGoalMl;
  final String goalPhase; // 'Lean Bulk' | 'Cut' | 'Recomp' | 'Maintain'
  final String activeSplit; // 'Push / Pull / Legs' | 'Upper / Lower' | 'Full Body'

  factory GymTargets.defaults() => const GymTargets(
        calorieGoal: 2400,
        proteinGoalG: 140,
        carbsGoalG: 270,
        fatGoalG: 70,
        waterGoalMl: 3500,
        goalPhase: 'Recomp',
        activeSplit: 'Push / Pull / Legs',
      );

  GymTargets copyWith({
    int? calorieGoal,
    int? proteinGoalG,
    int? carbsGoalG,
    int? fatGoalG,
    int? waterGoalMl,
    String? goalPhase,
    String? activeSplit,
  }) {
    return GymTargets(
      calorieGoal: calorieGoal ?? this.calorieGoal,
      proteinGoalG: proteinGoalG ?? this.proteinGoalG,
      carbsGoalG: carbsGoalG ?? this.carbsGoalG,
      fatGoalG: fatGoalG ?? this.fatGoalG,
      waterGoalMl: waterGoalMl ?? this.waterGoalMl,
      goalPhase: goalPhase ?? this.goalPhase,
      activeSplit: activeSplit ?? this.activeSplit,
    );
  }

  factory GymTargets.fromJson(Map<String, dynamic> json) => GymTargets(
        calorieGoal: (json['calorieGoal'] as num?)?.toInt() ?? 2400,
        proteinGoalG: (json['proteinGoalG'] as num?)?.toInt() ?? 140,
        carbsGoalG: (json['carbsGoalG'] as num?)?.toInt() ?? 270,
        fatGoalG: (json['fatGoalG'] as num?)?.toInt() ?? 70,
        waterGoalMl: (json['waterGoalMl'] as num?)?.toInt() ?? 3500,
        goalPhase: (json['goalPhase'] as String?) ?? 'Recomp',
        activeSplit: (json['activeSplit'] as String?) ?? 'Push / Pull / Legs',
      );

  Map<String, dynamic> toJson() => {
        'calorieGoal': calorieGoal,
        'proteinGoalG': proteinGoalG,
        'carbsGoalG': carbsGoalG,
        'fatGoalG': fatGoalG,
        'waterGoalMl': waterGoalMl,
        'goalPhase': goalPhase,
        'activeSplit': activeSplit,
      };
}

class MessPreset {
  const MessPreset({
    required this.id,
    required this.name,
    required this.servingLabel,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String servingLabel;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final bool isCustom;

  factory MessPreset.fromJson(Map<String, dynamic> json) => MessPreset(
        id: json['id'] as String,
        name: json['name'] as String,
        servingLabel: (json['servingLabel'] as String?) ?? '1 serving',
        calories: (json['calories'] as num?)?.toInt() ?? 0,
        proteinG: (json['proteinG'] as num?)?.toDouble() ?? 0,
        carbsG: (json['carbsG'] as num?)?.toDouble() ?? 0,
        fatG: (json['fatG'] as num?)?.toDouble() ?? 0,
        isCustom: (json['isCustom'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'servingLabel': servingLabel,
        'calories': calories,
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
        'isCustom': isCustom,
      };
}

class MessMealEntry {
  const MessMealEntry({
    required this.id,
    required this.dateKey,
    required this.slot,
    required this.name,
    required this.servings,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.createdAt,
  });

  final String id;
  final String dateKey; // YYYY-MM-DD
  final String slot; // Breakfast | Lunch | Pre-Workout | Dinner | Snacks
  final String name;
  final double servings;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String createdAt;

  factory MessMealEntry.fromJson(Map<String, dynamic> json) => MessMealEntry(
        id: json['id'] as String,
        dateKey: json['dateKey'] as String,
        slot: (json['slot'] as String?) ?? 'Lunch',
        name: json['name'] as String,
        servings: (json['servings'] as num?)?.toDouble() ?? 1.0,
        calories: (json['calories'] as num?)?.toInt() ?? 0,
        proteinG: (json['proteinG'] as num?)?.toDouble() ?? 0,
        carbsG: (json['carbsG'] as num?)?.toDouble() ?? 0,
        fatG: (json['fatG'] as num?)?.toDouble() ?? 0,
        createdAt: (json['createdAt'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'slot': slot,
        'name': name,
        'servings': servings,
        'calories': calories,
        'proteinG': proteinG,
        'carbsG': carbsG,
        'fatG': fatG,
        'createdAt': createdAt,
      };
}

class BodyMeasurementEntry {
  const BodyMeasurementEntry({
    required this.id,
    required this.dateKey,
    required this.weightKg,
    this.bodyFatPct,
    this.waistCm,
    this.chestCm,
    this.armsCm,
    this.note,
  });

  final String id;
  final String dateKey;
  final double weightKg;
  final double? bodyFatPct;
  final double? waistCm;
  final double? chestCm;
  final double? armsCm;
  final String? note;

  factory BodyMeasurementEntry.fromJson(Map<String, dynamic> json) =>
      BodyMeasurementEntry(
        id: json['id'] as String,
        dateKey: json['dateKey'] as String,
        weightKg: (json['weightKg'] as num).toDouble(),
        bodyFatPct: (json['bodyFatPct'] as num?)?.toDouble(),
        waistCm: (json['waistCm'] as num?)?.toDouble(),
        chestCm: (json['chestCm'] as num?)?.toDouble(),
        armsCm: (json['armsCm'] as num?)?.toDouble(),
        note: json['note'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'weightKg': weightKg,
        if (bodyFatPct != null) 'bodyFatPct': bodyFatPct,
        if (waistCm != null) 'waistCm': waistCm,
        if (chestCm != null) 'chestCm': chestCm,
        if (armsCm != null) 'armsCm': armsCm,
        if (note != null) 'note': note,
      };
}

class WorkoutLogEntry {
  const WorkoutLogEntry({
    required this.id,
    required this.dateKey,
    required this.exercise,
    required this.sets,
    required this.reps,
    required this.weightKg,
    required this.splitTag,
  });

  final String id;
  final String dateKey;
  final String exercise;
  final int sets;
  final int reps;
  final double weightKg;
  final String splitTag;

  /// Epley estimated 1RM: w * (1 + reps / 30)
  double get estimatedOneRm =>
      reps <= 1 ? weightKg : weightKg * (1.0 + reps / 30.0);

  factory WorkoutLogEntry.fromJson(Map<String, dynamic> json) => WorkoutLogEntry(
        id: json['id'] as String,
        dateKey: json['dateKey'] as String,
        exercise: json['exercise'] as String,
        sets: (json['sets'] as num?)?.toInt() ?? 3,
        reps: (json['reps'] as num?)?.toInt() ?? 10,
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0,
        splitTag: (json['splitTag'] as String?) ?? 'Push',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'dateKey': dateKey,
        'exercise': exercise,
        'sets': sets,
        'reps': reps,
        'weightKg': weightKg,
        'splitTag': splitTag,
      };
}

class GymRnDNote {
  const GymRnDNote({
    required this.id,
    required this.title,
    required this.hypothesis,
    required this.category, // 'Nutrition' | 'Training' | 'Recovery' | 'Mess Hack'
    required this.status, // 'Testing' | 'Validated' | 'Dropped'
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String hypothesis;
  final String category;
  final String status;
  final String updatedAt;

  GymRnDNote copyWith({
    String? title,
    String? hypothesis,
    String? category,
    String? status,
    String? updatedAt,
  }) {
    return GymRnDNote(
      id: id,
      title: title ?? this.title,
      hypothesis: hypothesis ?? this.hypothesis,
      category: category ?? this.category,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory GymRnDNote.fromJson(Map<String, dynamic> json) => GymRnDNote(
        id: json['id'] as String,
        title: json['title'] as String,
        hypothesis: (json['hypothesis'] as String?) ?? '',
        category: (json['category'] as String?) ?? 'Mess Hack',
        status: (json['status'] as String?) ?? 'Testing',
        updatedAt: (json['updatedAt'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hypothesis': hypothesis,
        'category': category,
        'status': status,
        'updatedAt': updatedAt,
      };
}

class GymLocalState {
  const GymLocalState({
    required this.targets,
    required this.meals,
    required this.customPresets,
    required this.measurements,
    required this.workouts,
    required this.rndNotes,
    required this.waterByDate,
    required this.habitsByDate,
  });

  final GymTargets targets;
  final List<MessMealEntry> meals;
  final List<MessPreset> customPresets;
  final List<BodyMeasurementEntry> measurements;
  final List<WorkoutLogEntry> workouts;
  final List<GymRnDNote> rndNotes;
  final Map<String, int> waterByDate;
  final Map<String, List<String>> habitsByDate;

  GymLocalState copyWith({
    GymTargets? targets,
    List<MessMealEntry>? meals,
    List<MessPreset>? customPresets,
    List<BodyMeasurementEntry>? measurements,
    List<WorkoutLogEntry>? workouts,
    List<GymRnDNote>? rndNotes,
    Map<String, int>? waterByDate,
    Map<String, List<String>>? habitsByDate,
  }) {
    return GymLocalState(
      targets: targets ?? this.targets,
      meals: meals ?? this.meals,
      customPresets: customPresets ?? this.customPresets,
      measurements: measurements ?? this.measurements,
      workouts: workouts ?? this.workouts,
      rndNotes: rndNotes ?? this.rndNotes,
      waterByDate: waterByDate ?? this.waterByDate,
      habitsByDate: habitsByDate ?? this.habitsByDate,
    );
  }
}
