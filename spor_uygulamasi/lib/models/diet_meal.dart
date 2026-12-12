/// Diyet takip ekranındaki tek bir öğünü temsil eden veri modeli
/// 2. Hafta PDF (Sınıflar, İsimli Yapıcı, Getter) ve 10. Hafta PDF (Map / Firestore dönüşümü)
class DietMeal {
  String id;
  String name;
  String mealType; // Kahvaltı, Öğle, Akşam, Ara Öğün
  String day; // Pazartesi..Pazar
  int calories;
  double protein;
  double carbs;
  double fat;
  bool isCompleted;
  int createdAtMs;

  DietMeal({
    required this.id,
    required this.name,
    required this.mealType,
    required this.day,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.isCompleted = false,
    int? createdAtMs,
  }) : createdAtMs = createdAtMs ?? DateTime.now().millisecondsSinceEpoch;

  // İsimli Yapıcı - Hızlı ara öğün eklemek için varsayılan makro değerleri atar (2. Hafta PDF Syf 86-89)
  DietMeal.quickSnack({
    required this.id,
    required this.name,
    required this.day,
    required this.calories,
  })  : mealType = 'Ara Öğün',
        protein = 5.0,
        carbs = 20.0,
        fat = 5.0,
        isCompleted = false,
        createdAtMs = DateTime.now().millisecondsSinceEpoch;

  // Makro özet metnini döndüren getter (2. Hafta PDF Syf 47-49)
  String get macroSummary {
    return 'P: ${protein.toStringAsFixed(0)}g  •  K: ${carbs.toStringAsFixed(0)}g  •  Y: ${fat.toStringAsFixed(0)}g';
  }

  // Firestore'a Map<String, dynamic> olarak yazmak için (10. Hafta PDF)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'mealType': mealType,
      'day': day,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'isCompleted': isCompleted,
      'createdAtMs': createdAtMs,
    };
  }

  // Firestore'dan okunan Map verisini DietMeal nesnesine dönüştürmek için
  factory DietMeal.fromMap(Map<String, dynamic> map, {String? docId}) {
    return DietMeal(
      id: (map['id'] as String?) ?? docId ?? '',
      name: (map['name'] as String?) ?? '',
      mealType: (map['mealType'] as String?) ?? 'Ara Öğün',
      day: (map['day'] as String?) ?? 'Pazartesi',
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      protein: (map['protein'] as num?)?.toDouble() ?? 0.0,
      carbs: (map['carbs'] as num?)?.toDouble() ?? 0.0,
      fat: (map['fat'] as num?)?.toDouble() ?? 0.0,
      isCompleted: (map['isCompleted'] as bool?) ?? false,
      createdAtMs: (map['createdAtMs'] as num?)?.toInt(),
    );
  }
}
