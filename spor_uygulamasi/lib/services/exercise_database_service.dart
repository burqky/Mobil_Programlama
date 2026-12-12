import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../data/app_state_data.dart';
import '../models/catalog_exercise.dart';
import 'food_database_service.dart';

/// Ücretsiz açık kaynaklı egzersiz veritabanından (assets/data/exercises_db.json)
/// 870+ hareketi, kas/ekipman bilgilerini ve başlangıç-bitiş animasyon karelerini yükleyen servis.
class ExerciseDatabaseService {
  static const String imageBaseUrl =
      'https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/exercises/';

  static List<CatalogExercise>? _cachedExercises;

  static bool get isLoaded => _cachedExercises != null;

  static String imageUrl(String relativePath) {
    final String trimmed = relativePath.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    return '$imageBaseUrl$trimmed';
  }

  static Future<List<CatalogExercise>> loadExercises() async {
    if (_cachedExercises != null) {
      return _cachedExercises!;
    }

    final String rawJson = await rootBundle.loadString(
      'assets/data/exercises_db.json',
    );
    final List<dynamic> decoded = json.decode(rawJson) as List<dynamic>;
    final List<CatalogExercise> loaded = [];
    for (final item in decoded) {
      if (item is Map<String, dynamic>) {
        loaded.add(CatalogExercise.fromJson(item));
      }
    }

    _cachedExercises = loaded;
    AppStateData.catalogExercises
      ..clear()
      ..addAll(loaded);
    return loaded;
  }

  static List<CatalogExercise> searchExercises({
    String query = '',
    String region = 'Tümü',
    List<CatalogExercise>? source,
  }) {
    final List<CatalogExercise> pool =
        source ?? _cachedExercises ?? AppStateData.catalogExercises;
    final String q = FoodDatabaseService.normalizeTurkish(query);

    final List<CatalogExercise> prefixMatches = [];
    final List<CatalogExercise> nameMatches = [];
    final List<CatalogExercise> metaMatches = [];

    for (final CatalogExercise ex in pool) {
      if (region != 'Tümü' && ex.region != region) {
        continue;
      }
      if (q.isEmpty) {
        prefixMatches.add(ex);
        continue;
      }

      final String normName = FoodDatabaseService.normalizeTurkish(ex.name);
      if (normName.startsWith(q)) {
        prefixMatches.add(ex);
      } else if (normName.contains(q)) {
        nameMatches.add(ex);
      } else if (_matchesMetadata(ex, q)) {
        metaMatches.add(ex);
      }
    }

    final List<CatalogExercise> combined = [];
    for (final CatalogExercise ex in prefixMatches) {
      combined.add(ex);
    }
    for (final CatalogExercise ex in nameMatches) {
      combined.add(ex);
    }
    for (final CatalogExercise ex in metaMatches) {
      combined.add(ex);
    }
    return combined;
  }

  static bool _matchesMetadata(CatalogExercise ex, String normalizedQuery) {
    if (FoodDatabaseService.normalizeTurkish(ex.region)
        .contains(normalizedQuery)) {
      return true;
    }
    if (FoodDatabaseService.normalizeTurkish(ex.equipment)
        .contains(normalizedQuery)) {
      return true;
    }
    for (final String muscle in ex.primaryMuscles) {
      if (FoodDatabaseService.normalizeTurkish(muscle)
          .contains(normalizedQuery)) {
        return true;
      }
    }
    for (final String muscle in ex.secondaryMuscles) {
      if (FoodDatabaseService.normalizeTurkish(muscle)
          .contains(normalizedQuery)) {
        return true;
      }
    }
    return false;
  }

  static CatalogExercise? findById(String id) {
    final List<CatalogExercise> pool =
        _cachedExercises ?? AppStateData.catalogExercises;
    for (final CatalogExercise ex in pool) {
      if (ex.id == id) {
        return ex;
      }
    }
    return null;
  }

  static CatalogExercise? findByName(String name) {
    final String normTarget = FoodDatabaseService.normalizeTurkish(name);
    if (normTarget.isEmpty) return null;

    final List<CatalogExercise> pool =
        _cachedExercises ?? AppStateData.catalogExercises;
    for (final CatalogExercise ex in pool) {
      if (FoodDatabaseService.normalizeTurkish(ex.name) == normTarget) {
        return ex;
      }
    }
    return null;
  }

  /// Eski Firestore kayıtlarında veya başlangıç listesinde görsel/açıklama eksikse
  /// yerel veritabanından eşleşen detaylarla zenginleştirir.
  static CatalogExercise enrichExercise(CatalogExercise exercise) {
    if (exercise.images.isNotEmpty && exercise.instructions.isNotEmpty) {
      return exercise;
    }

    final CatalogExercise? matched =
        findById(exercise.id) ?? findByName(exercise.name);
    if (matched == null) {
      return exercise;
    }

    return CatalogExercise(
      id: exercise.id,
      name: exercise.name,
      region: exercise.region.isNotEmpty ? exercise.region : matched.region,
      sets: exercise.sets.isNotEmpty ? exercise.sets : matched.sets,
      isCardio: exercise.isCardio,
      defaultLastWeek: exercise.defaultLastWeek,
      defaultTarget: exercise.defaultTarget,
      customUnit: exercise.customUnit ?? matched.customUnit,
      equipment:
          exercise.equipment.isNotEmpty ? exercise.equipment : matched.equipment,
      level: exercise.level.isNotEmpty ? exercise.level : matched.level,
      primaryMuscles: exercise.primaryMuscles.isNotEmpty
          ? exercise.primaryMuscles
          : matched.primaryMuscles,
      secondaryMuscles: exercise.secondaryMuscles.isNotEmpty
          ? exercise.secondaryMuscles
          : matched.secondaryMuscles,
      images: exercise.images.isNotEmpty ? exercise.images : matched.images,
      instructions: exercise.instructions.isNotEmpty
          ? exercise.instructions
          : matched.instructions,
    );
  }
}
