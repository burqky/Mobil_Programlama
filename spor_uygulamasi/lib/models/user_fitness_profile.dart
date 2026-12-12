/// Kullanıcının kişisel program ve kalori hesaplaması için tutulan fiziksel profil modeli
/// 2. Hafta PDF (Sınıflar, Getter) ve 10. Hafta PDF (Map / Firestore dönüşümü)
class UserFitnessProfile {
  String gender; // 'Erkek' veya 'Kadın'
  int age;
  double heightCm;
  double weightKg;
  String goal; // 'Kilo Verme', 'Form Koruma', 'Kas Kazanma'
  String level; // 'Başlangıç', 'Orta', 'İleri'
  int weeklyDays; // 3, 4 veya 5
  double? bodyFatPercent; // İsteğe bağlı yağ oranı (%)
  double? waistCm; // İsteğe bağlı bel çevresi (cm)
  double? armCm; // İsteğe bağlı kol çevresi (cm)

  UserFitnessProfile({
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.level,
    required this.weeklyDays,
    this.bodyFatPercent,
    this.waistCm,
    this.armCm,
  });

  /// Vücut Kitle İndeksi (VKİ / BMI) hesaplar
  double get bmi {
    final double heightM = heightCm / 100.0;
    if (heightM <= 0) return 0.0;
    return weightKg / (heightM * heightM);
  }

  /// VKİ değerine göre kategori döndürür
  String get bmiCategory {
    final double value = bmi;
    if (value < 18.5) {
      return 'Zayıf';
    } else if (value < 25.0) {
      return 'Normal';
    } else if (value < 30.0) {
      return 'Fazla Kilolu';
    } else {
      return 'Obez';
    }
  }

  String get summaryText {
    return '${weightKg.toStringAsFixed(0)} kg • ${heightCm.toStringAsFixed(0)} cm • $goal ($weeklyDays Gün)';
  }

  Map<String, dynamic> toMap() {
    return {
      'gender': gender,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'goal': goal,
      'level': level,
      'weeklyDays': weeklyDays,
      'bodyFatPercent': bodyFatPercent,
      'waistCm': waistCm,
      'armCm': armCm,
    };
  }

  factory UserFitnessProfile.fromMap(Map<String, dynamic> map) {
    return UserFitnessProfile(
      gender: (map['gender'] as String?) ?? 'Erkek',
      age: (map['age'] as num?)?.toInt() ?? 22,
      heightCm: (map['heightCm'] as num?)?.toDouble() ?? 175.0,
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 75.0,
      goal: (map['goal'] as String?) ?? 'Form Koruma',
      level: (map['level'] as String?) ?? 'Başlangıç',
      weeklyDays: (map['weeklyDays'] as num?)?.toInt() ?? 3,
      bodyFatPercent: (map['bodyFatPercent'] as num?)?.toDouble(),
      waistCm: (map['waistCm'] as num?)?.toDouble(),
      armCm: (map['armCm'] as num?)?.toDouble(),
    );
  }
}
