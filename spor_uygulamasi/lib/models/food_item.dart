/// Yerel Türkçe besin veritabanındaki (assets/data/foods_tr.json) tek bir gıda/yemek kaydı.
/// 100 gram değerleri üzerinden istenilen gramaja göre kalori ve makro hesaplar.
class FoodItem {
  final String id;
  final String name;
  final String category;
  final String defaultMealType;
  final String portionLabel;
  final double portionGrams;
  final double calPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;

  const FoodItem({
    required this.id,
    required this.name,
    required this.category,
    required this.defaultMealType,
    required this.portionLabel,
    required this.portionGrams,
    required this.calPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
  });

  int caloriesForGrams(double grams) {
    if (grams <= 0) return 0;
    return ((calPer100g * grams) / 100.0).round();
  }

  double proteinForGrams(double grams) {
    if (grams <= 0) return 0.0;
    return double.parse(((proteinPer100g * grams) / 100.0).toStringAsFixed(1));
  }

  double carbsForGrams(double grams) {
    if (grams <= 0) return 0.0;
    return double.parse(((carbsPer100g * grams) / 100.0).toStringAsFixed(1));
  }

  double fatForGrams(double grams) {
    if (grams <= 0) return 0.0;
    return double.parse(((fatPer100g * grams) / 100.0).toStringAsFixed(1));
  }

  factory FoodItem.fromJson(Map<String, dynamic> json) {
    return FoodItem(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      defaultMealType: (json['defaultMealType'] as String?) ?? 'Öğle',
      portionLabel: (json['portionLabel'] as String?) ?? '1 Porsiyon',
      portionGrams: (json['portionGrams'] as num?)?.toDouble() ?? 100.0,
      calPer100g: (json['calPer100g'] as num?)?.toDouble() ?? 0.0,
      proteinPer100g: (json['proteinPer100g'] as num?)?.toDouble() ?? 0.0,
      carbsPer100g: (json['carbsPer100g'] as num?)?.toDouble() ?? 0.0,
      fatPer100g: (json['fatPer100g'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
