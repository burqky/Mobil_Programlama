class BodyMeasurement {
  String id;
  String dateLabel;
  double weight;
  double fatRatio = 16.0;
  double armCircumference = 37.0;
  double waistCircumference = 80.0;
  int createdAtMs;

  BodyMeasurement({
    required this.id,
    required this.dateLabel,
    required this.weight,
    required this.fatRatio,
    required this.armCircumference,
    required this.waistCircumference,
    int? createdAtMs,
  }) : createdAtMs = createdAtMs ?? DateTime.now().millisecondsSinceEpoch;

  // İsimli Yapıcı - Sadece kilo ve tarih girildiğinde varsayılan değerlerle ölçüm oluşturur (2. Hafta PDF Syf 86-89)
  BodyMeasurement.standard({
    required this.id,
    required this.dateLabel,
    required this.weight,
    int? createdAtMs,
  }) : createdAtMs = createdAtMs ?? DateTime.now().millisecondsSinceEpoch {
    fatRatio = 16.0;
    armCircumference = 37.0;
    waistCircumference = 80.0;
  }

  String get summaryInfo {
    return '$dateLabel — ${weight.toStringAsFixed(1)} kg (%${fatRatio.toStringAsFixed(1)} Yağ)';
  }

  set updateWeight(double newWeight) {
    if (newWeight > 0) {
      weight = newWeight;
    }
  }

  // Firestore'a Map<String, dynamic> olarak yazmak için (10. Hafta PDF)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dateLabel': dateLabel,
      'weight': weight,
      'fatRatio': fatRatio,
      'armCircumference': armCircumference,
      'waistCircumference': waistCircumference,
      'createdAtMs': createdAtMs,
    };
  }

  // Firestore'dan okunan Map verisini BodyMeasurement nesnesine dönüştürmek için
  factory BodyMeasurement.fromMap(Map<String, dynamic> map, {String? docId}) {
    return BodyMeasurement(
      id: (map['id'] as String?) ?? docId ?? '',
      dateLabel: (map['dateLabel'] as String?) ?? '',
      weight: (map['weight'] as num?)?.toDouble() ?? 0.0,
      fatRatio: (map['fatRatio'] as num?)?.toDouble() ?? 16.0,
      armCircumference: (map['armCircumference'] as num?)?.toDouble() ?? 37.0,
      waistCircumference:
          (map['waistCircumference'] as num?)?.toDouble() ?? 80.0,
      createdAtMs: (map['createdAtMs'] as num?)?.toInt(),
    );
  }
}
