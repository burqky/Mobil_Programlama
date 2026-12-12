import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/food_item.dart';

/// Doğrulanmış yerel Türkçe besin veritabanını (assets/data/foods_tr.json)
/// belleğe yükleyip hızlı ve Türkçe karakter uyumlu arama sağlayan servis.
class FoodDatabaseService {
  static List<FoodItem>? _cachedFoods;

  static Future<List<FoodItem>> loadFoods() async {
    if (_cachedFoods != null) {
      return _cachedFoods!;
    }
    final String rawJson = await rootBundle.loadString(
      'assets/data/foods_tr.json',
    );
    final List<dynamic> decoded = json.decode(rawJson) as List<dynamic>;
    _cachedFoods = decoded
        .map((e) => FoodItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return _cachedFoods!;
  }

  /// Türkçe karakterleri normalleştirerek arama yapar ('köfte' <-> 'kofte', 'İ' <-> 'i').
  static String normalizeTurkish(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .toLowerCase()
        .trim();
  }

  static Future<List<FoodItem>> searchFoods(
    String query, {
    int limit = 6,
  }) async {
    final String q = normalizeTurkish(query);
    if (q.isEmpty) {
      return [];
    }

    final List<FoodItem> all = await loadFoods();
    final List<FoodItem> prefixMatches = [];
    final List<FoodItem> otherMatches = [];

    for (final FoodItem item in all) {
      final String normName = normalizeTurkish(item.name);
      final String normCategory = normalizeTurkish(item.category);

      if (normName.startsWith(q)) {
        prefixMatches.add(item);
      } else if (normName.contains(q) || normCategory.contains(q)) {
        otherMatches.add(item);
      }
    }

    final List<FoodItem> combined = [];
    for (final FoodItem item in prefixMatches) {
      if (combined.length >= limit) break;
      combined.add(item);
    }
    for (final FoodItem item in otherMatches) {
      if (combined.length >= limit) break;
      combined.add(item);
    }
    return combined;
  }
}
