// Temel egzersiz üst sınıfı (2. Hafta PDF Syf 79-85 - Kalıtım / Inheritance)
class BaseExerciseItem {
  String id;
  String name;

  BaseExerciseItem({required this.id, required this.name});

  String bilgiYazdir() {
    return '$name ($id)';
  }
}

class CatalogExercise extends BaseExerciseItem {
  String region = '';
  String sets = '';
  bool isCardio = false;
  double defaultLastWeek = 0.0;
  double defaultTarget = 0.0;
  String? customUnit;
  String equipment = '';
  String level = 'Orta';
  List<String> primaryMuscles = const [];
  List<String> secondaryMuscles = const [];
  List<String> images = const [];
  List<String> instructions = const [];

  // İsimli parametreli yapıcı (2. Hafta PDF Syf 76)
  CatalogExercise({
    required super.id,
    required super.name,
    required this.region,
    required this.sets,
    required this.isCardio,
    required this.defaultLastWeek,
    required this.defaultTarget,
    this.customUnit,
    this.equipment = '',
    this.level = 'Orta',
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.images = const [],
    this.instructions = const [],
  });

  // İsimli Yapıcı - Named Constructor (2. Hafta PDF Syf 86-89)
  CatalogExercise.cardioDefault({
    required super.id,
    required super.name,
    this.defaultLastWeek = 20.0,
    this.defaultTarget = 30.0,
  }) {
    region = 'Kardiyo';
    sets = '1 Set (Süre)';
    isCardio = true;
  }

  // Factory Yapıcı - Yönlendirici Yapıcı (2. Hafta PDF Syf 90-95)
  factory CatalogExercise.varsayilanAgirlik({
    required String id,
    required String name,
    required String region,
  }) {
    return CatalogExercise(
      id: id,
      name: name,
      region: region,
      sets: '3 Set x 10 Tekrar',
      isCardio: false,
      defaultLastWeek: 40.0,
      defaultTarget: 45.0,
    );
  }

  // Metot Ezme (Overriding) ve super kullanımı (2. Hafta PDF Syf 81-85)
  @override
  String bilgiYazdir() {
    return '${super.bilgiYazdir()} - $region ($sets)';
  }

  // Getter: Özel birim (tekrar, sn) varsa onu, yoksa kardiyo için dk, ağırlık için kg döndürür
  String get unitLabel {
    return customUnit ?? (isCardio ? 'dk' : 'kg');
  }

  // Setter: Hedef değerin sıfırdan büyük olmasını kontrol eder (2. Hafta PDF Syf 47-49)
  set updateDefaultTarget(double value) {
    if (value > 0) {
      defaultTarget = value;
    }
  }

  static List<String> _stringListFromDynamic(dynamic raw) {
    if (raw is List) {
      final List<String> out = [];
      for (final item in raw) {
        final String text = item.toString().trim();
        if (text.isNotEmpty) {
          out.add(text);
        }
      }
      return out;
    }
    return const [];
  }

  // Firestore'a Map<String, dynamic> olarak yazmak için (10. Hafta PDF)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'region': region,
      'sets': sets,
      'isCardio': isCardio,
      'defaultLastWeek': defaultLastWeek,
      'defaultTarget': defaultTarget,
      'customUnit': customUnit,
      'equipment': equipment,
      'level': level,
      'primaryMuscles': primaryMuscles,
      'secondaryMuscles': secondaryMuscles,
      'images': images,
      'instructions': instructions,
    };
  }

  factory CatalogExercise.fromJson(Map<String, dynamic> json) {
    return CatalogExercise.fromMap(json);
  }

  // Firestore'dan okunan Map verisini CatalogExercise nesnesine dönüştürmek için
  factory CatalogExercise.fromMap(Map<String, dynamic> map, {String? docId}) {
    return CatalogExercise(
      id: (map['id'] as String?) ?? docId ?? '',
      name: (map['name'] as String?) ?? '',
      region: (map['region'] as String?) ?? '',
      sets: (map['sets'] as String?) ?? '3 Set x 10 Tekrar',
      isCardio: (map['isCardio'] as bool?) ?? false,
      defaultLastWeek: (map['defaultLastWeek'] as num?)?.toDouble() ?? 0.0,
      defaultTarget: (map['defaultTarget'] as num?)?.toDouble() ?? 0.0,
      customUnit: map['customUnit'] as String?,
      equipment: (map['equipment'] as String?) ?? '',
      level: (map['level'] as String?) ?? 'Orta',
      primaryMuscles: _stringListFromDynamic(map['primaryMuscles']),
      secondaryMuscles: _stringListFromDynamic(map['secondaryMuscles']),
      images: _stringListFromDynamic(map['images']),
      instructions: _stringListFromDynamic(map['instructions']),
    );
  }
}
