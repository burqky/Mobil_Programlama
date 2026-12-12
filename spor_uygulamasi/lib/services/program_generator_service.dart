import 'dart:math' as math;
import '../data/app_state_data.dart';
import '../models/assigned_exercise.dart';
import '../models/body_measurement.dart';
import '../models/catalog_exercise.dart';
import '../models/diet_meal.dart';
import '../models/user_fitness_profile.dart';

/// Kişisel program kurulumunda üretilen tam antrenman, diyet ve başlangıç ölçümü paketi.
class GeneratedPlanResult {
  final UserFitnessProfile profile;
  final int dailyCalorieGoal;
  final int dailyWaterGoal;
  final double targetProtein;
  final double targetCarbs;
  final double targetFat;
  final String splitName;
  final String formulaLabel;
  final Map<String, String> dayFocusMap;
  final List<AssignedExercise> assignedExercises;
  final List<DietMeal> dietMeals;
  final BodyMeasurement initialMeasurement;

  const GeneratedPlanResult({
    required this.profile,
    required this.dailyCalorieGoal,
    required this.dailyWaterGoal,
    required this.targetProtein,
    required this.targetCarbs,
    required this.targetFat,
    required this.splitName,
    required this.formulaLabel,
    required this.dayFocusMap,
    required this.assignedExercises,
    required this.dietMeals,
    required this.initialMeasurement,
  });
}

/// Yapay zeka API'sine bağımlı olmadan bilimsel spor fizyolojisi formülleriyle
/// (Yağ oranı girildiyse Katch-McArdle, girilmediyse Mifflin-St Jeor + Deurenberg)
/// kişiye özel antrenman ve diyet programı üreten kural tabanlı servis.
class ProgramGeneratorService {
  static bool usesKatchMcArdle(UserFitnessProfile profile) {
    final double? fat = profile.bodyFatPercent;
    return fat != null && fat >= 5.0 && fat <= 60.0;
  }

  static bool usesRfmForFat(double? waistCm) {
    return waistCm != null && waistCm >= 45.0 && waistCm <= 160.0;
  }

  /// RFM (Relative Fat Mass - Woolcott & Bergman, 2018) veya bel ölçüsü yoksa Deurenberg formülü ile
  /// tahmini vücut yağ yüzdesini (%) hesaplar.
  /// RFM Erkek: 64 - (20 * boy / bel)
  /// RFM Kadın: 76 - (20 * boy / bel)
  static double estimateBodyFatPercent({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    double? waistCm,
  }) {
    double fatRatio;
    if (usesRfmForFat(waistCm) && heightCm >= 120.0) {
      final double ratio = heightCm / waistCm!;
      fatRatio = gender == 'Kadın' ? (76.0 - 20.0 * ratio) : (64.0 - 20.0 * ratio);
    } else {
      final double heightM = heightCm > 0 ? (heightCm / 100.0) : 1.75;
      final double bmi = weightKg / (heightM * heightM);
      final int sexFlag = gender == 'Erkek' ? 1 : 0;
      fatRatio = (1.20 * bmi) + (0.23 * age) - (10.8 * sexFlag) - 5.4;
    }
    return double.parse(fatRatio.clamp(6.0, 50.0).toStringAsFixed(1));
  }

  static String getFormulaLabel(UserFitnessProfile profile) {
    if (usesKatchMcArdle(profile)) {
      return 'Katch-McArdle (Yağ oranı dahil)';
    }
    return 'Mifflin-St Jeor';
  }

  /// Yağ oranı biliniyorsa Katch-McArdle (370 + 21.6 * Yağsız Kütle),
  /// bilinmiyorsa Mifflin-St Jeor formülü ile Bazal Metabolizma Hızını (BMR - kcal) hesaplar.
  static double calculateBmr(UserFitnessProfile profile) {
    if (usesKatchMcArdle(profile)) {
      final double leanBodyMass =
          profile.weightKg * (1.0 - (profile.bodyFatPercent! / 100.0));
      return 370.0 + (21.6 * leanBodyMass);
    }

    final double base =
        (10.0 * profile.weightKg) + (6.25 * profile.heightCm) - (5.0 * profile.age);
    if (profile.gender == 'Kadın') {
      return base - 161.0;
    }
    return base + 5.0;
  }

  /// Haftalık antrenman günü sayısına göre aktivite katsayısını döndürür.
  static double _activityFactor(int weeklyDays) {
    if (weeklyDays >= 5) {
      return 1.60;
    } else if (weeklyDays == 4) {
      return 1.50;
    } else {
      return 1.375;
    }
  }

  /// BMR * Aktivite Katsayısı (TDEE) üzerinden hedefe uygun günlük kalori hedefini hesaplar.
  static int calculateDailyCalories(UserFitnessProfile profile) {
    final double bmr = calculateBmr(profile);
    final double tdee = bmr * _activityFactor(profile.weeklyDays);

    if (profile.goal == 'Kilo Verme') {
      final int minSafeCalories = profile.gender == 'Kadın' ? 1350 : 1550;
      return math.max(minSafeCalories, (tdee - 400).round());
    } else if (profile.goal == 'Kas Kazanma') {
      return (tdee + 300).round();
    } else {
      return tdee.round();
    }
  }

  /// Vücut ağırlığına göre günlük su hedefini (250 ml bardak cinsinden) hesaplar.
  static int calculateDailyWaterGlasses(double weightKg) {
    final int glasses = ((weightKg * 33.0) / 250.0).round();
    if (glasses < 7) return 7;
    if (glasses > 14) return 14;
    return glasses;
  }

  static String getSplitName(int weeklyDays) {
    if (weeklyDays >= 5) {
      return 'İtiş / Çekiş / Bacak (5 Gün)';
    } else if (weeklyDays == 4) {
      return 'Üst / Alt Vücut (4 Gün)';
    } else {
      return 'Tam Vücut (3 Gün)';
    }
  }

  /// Kullanıcının profiline göre tam antrenman, diyet ve başlangıç ölçüm planı üretir.
  static GeneratedPlanResult generate(
    UserFitnessProfile profile, {
    List<CatalogExercise>? catalog,
    String? measurementLabel,
  }) {
    final int dailyCalories = calculateDailyCalories(profile);
    final int dailyWater = calculateDailyWaterGlasses(profile.weightKg);
    final String splitName = getSplitName(profile.weeklyDays);

    // Hedefe göre makro oranları (Protein: 4 kcal/g, Karb: 4 kcal/g, Yağ: 9 kcal/g)
    double pRatio = 0.28;
    double cRatio = 0.44;
    double fRatio = 0.28;
    if (profile.goal == 'Kilo Verme') {
      pRatio = 0.35;
      cRatio = 0.35;
      fRatio = 0.30;
    } else if (profile.goal == 'Kas Kazanma') {
      pRatio = 0.30;
      cRatio = 0.45;
      fRatio = 0.25;
    }

    final double targetProtein = (dailyCalories * pRatio) / 4.0;
    final double targetCarbs = (dailyCalories * cRatio) / 4.0;
    final double targetFat = (dailyCalories * fRatio) / 9.0;

    final List<CatalogExercise> sourceCatalog =
        (catalog != null && catalog.isNotEmpty)
            ? catalog
            : AppStateData.catalogExercises;
    final Map<String, CatalogExercise> catalogMap = _buildCatalogLookup(
      sourceCatalog,
    );

    final Map<String, String> dayFocusMap = _buildDayFocusMap(profile.weeklyDays);
    final List<AssignedExercise> assignedExercises = _buildAssignedExercises(
      profile: profile,
      catalogMap: catalogMap,
    );
    final List<DietMeal> dietMeals = _buildWeeklyDietMeals(
      profile: profile,
      dailyCalories: dailyCalories,
      targetProtein: targetProtein,
      targetCarbs: targetCarbs,
      targetFat: targetFat,
    );
    final BodyMeasurement initialMeasurement = _buildInitialMeasurement(
      profile,
      dateLabel: measurementLabel ?? 'Başlangıç',
    );

    return GeneratedPlanResult(
      profile: profile,
      dailyCalorieGoal: dailyCalories,
      dailyWaterGoal: dailyWater,
      targetProtein: targetProtein,
      targetCarbs: targetCarbs,
      targetFat: targetFat,
      splitName: splitName,
      formulaLabel: getFormulaLabel(profile),
      dayFocusMap: dayFocusMap,
      assignedExercises: assignedExercises,
      dietMeals: dietMeals,
      initialMeasurement: initialMeasurement,
    );
  }

  static Map<String, CatalogExercise> _buildCatalogLookup(
    List<CatalogExercise> sourceCatalog,
  ) {
    final Map<String, CatalogExercise> map = {};
    for (final CatalogExercise ex in AppStateData.defaultCatalogCopy()) {
      map[ex.id] = ex;
    }
    for (final CatalogExercise ex in sourceCatalog) {
      map[ex.id] = ex;
    }
    return map;
  }

  static Map<String, String> _buildDayFocusMap(int weeklyDays) {
    if (weeklyDays >= 5) {
      return {
        'Pazartesi': 'İtiş Günü (Göğüs, Omuz, Arka Kol)',
        'Salı': 'Çekiş Günü (Sırt & Ön Kol)',
        'Çarşamba': 'Bacak & Karın Günü',
        'Perşembe': 'Üst Vücut Karma Antrenman',
        'Cuma': 'Alt Vücut & Kardiyo',
        'Cumartesi': 'Aktif Dinlenme',
        'Pazar': 'Dinlenme Günü',
      };
    } else if (weeklyDays == 4) {
      return {
        'Pazartesi': 'Üst Vücut A (Temel Güç)',
        'Salı': 'Alt Vücut A (Bacak & Karın)',
        'Çarşamba': 'Dinlenme Günü',
        'Perşembe': 'Üst Vücut B (Hacim & Omuz)',
        'Cuma': 'Alt Vücut B & Kardiyo',
        'Cumartesi': 'Aktif Dinlenme',
        'Pazar': 'Dinlenme Günü',
      };
    } else {
      return {
        'Pazartesi': 'Tam Vücut A (Temel Güç)',
        'Salı': 'Dinlenme & Hafif Yürüyüş',
        'Çarşamba': 'Tam Vücut B (Denge & Kol)',
        'Perşembe': 'Dinlenme Günü',
        'Cuma': 'Tam Vücut C (Form & Dayanıklılık)',
        'Cumartesi': 'Aktif Dinlenme',
        'Pazar': 'Dinlenme Günü',
      };
    }
  }

  static List<AssignedExercise> _buildAssignedExercises({
    required UserFitnessProfile profile,
    required Map<String, CatalogExercise> catalogMap,
  }) {
    final Map<String, List<String>> scheduleIds;

    if (profile.weeklyDays >= 5) {
      scheduleIds = {
        'Pazartesi': ['cat_1', 'cat_2', 'cat_22', 'cat_8', 'cat_10'],
        'Salı': ['cat_3', 'cat_4', 'cat_16', 'cat_17', 'cat_9', 'cat_23'],
        'Çarşamba': ['cat_5', 'cat_6', 'cat_20', 'cat_21', 'cat_24', 'cat_25'],
        'Perşembe': ['cat_13', 'cat_14', 'cat_7', 'cat_18'],
        'Cuma': ['cat_19', 'cat_15', 'cat_25', 'cat_11', 'cat_26'],
      };
      if (profile.goal == 'Kilo Verme') {
        scheduleIds['Çarşamba']!.add('cat_12');
      }
    } else if (profile.weeklyDays == 4) {
      scheduleIds = {
        'Pazartesi': ['cat_1', 'cat_3', 'cat_22', 'cat_4', 'cat_9', 'cat_10'],
        'Salı': ['cat_5', 'cat_6', 'cat_21', 'cat_24', 'cat_25'],
        'Perşembe': ['cat_2', 'cat_16', 'cat_8', 'cat_15', 'cat_17', 'cat_23'],
        'Cuma': ['cat_18', 'cat_19', 'cat_20', 'cat_21', 'cat_12'],
      };
      if (profile.goal == 'Kilo Verme') {
        scheduleIds['Salı']!.add('cat_11');
      }
    } else {
      scheduleIds = {
        'Pazartesi': ['cat_1', 'cat_3', 'cat_5', 'cat_7', 'cat_25'],
        'Çarşamba': ['cat_2', 'cat_4', 'cat_6', 'cat_9', 'cat_10', 'cat_24'],
        'Cuma': ['cat_15', 'cat_16', 'cat_19', 'cat_8', 'cat_23'],
      };
      if (profile.goal == 'Kilo Verme') {
        scheduleIds['Pazartesi']!.add('cat_11');
        scheduleIds['Cuma']!.add('cat_12');
      }
    }

    final List<AssignedExercise> result = [];
    int seq = 1;

    scheduleIds.forEach((String day, List<String> exerciseIds) {
      for (final String exId in exerciseIds) {
        final CatalogExercise? base = catalogMap[exId];
        if (base == null) continue;

        final List<double> scaled = _scaleExerciseValues(base, profile);
        result.add(
          AssignedExercise(
            id: 'asg_gen_$seq',
            exercise: base,
            day: day,
            lastWeekValue: scaled[0],
            targetValue: scaled[1],
            currentValue: null,
            isCompleted: false,
          ),
        );
        seq++;
      }
    });

    return result;
  }

  /// Seviye, cinsiyet ve hareket birimine göre başlangıç ve hedef değerlerini ölçekler.
  static List<double> _scaleExerciseValues(
    CatalogExercise ex,
    UserFitnessProfile profile,
  ) {
    final double genderFactor = profile.gender == 'Kadın' ? 0.65 : 1.0;

    if (ex.isCardio) {
      int baseMin = 20;
      if (profile.level == 'Başlangıç') {
        baseMin = 15;
      } else if (profile.level == 'İleri') {
        baseMin = 25;
      }
      if (profile.goal == 'Kilo Verme') {
        baseMin += 5;
      }
      return [baseMin.toDouble(), (baseMin + 5).toDouble()];
    }

    if (ex.customUnit == 'sn') {
      int sec = 45;
      if (profile.level == 'Başlangıç') {
        sec = 30;
      } else if (profile.level == 'İleri') {
        sec = 60;
      }
      return [sec.toDouble(), (sec + 15).toDouble()];
    }

    if (ex.customUnit == 'tekrar') {
      double levelFactor = 1.0;
      if (profile.level == 'Başlangıç') {
        levelFactor = 0.70;
      } else if (profile.level == 'İleri') {
        levelFactor = 1.30;
      }
      final double repGender = profile.gender == 'Kadın' ? 0.80 : 1.0;
      final int lastRep = math.max(
        5,
        (ex.defaultLastWeek * levelFactor * repGender).round(),
      );
      return [lastRep.toDouble(), (lastRep + 3).toDouble()];
    }

    // Standart ağırlık (kg) hareketleri 2.5 kg adımlarına yuvarlanır
    double levelFactor = 0.85;
    if (profile.level == 'Başlangıç') {
      levelFactor = 0.60;
    } else if (profile.level == 'İleri') {
      levelFactor = 1.10;
    }
    final double rawWeight = ex.defaultLastWeek * levelFactor * genderFactor;
    final double roundedLast = math.max(5.0, (rawWeight / 2.5).round() * 2.5);
    return [roundedLast, roundedLast + 2.5];
  }

  static List<DietMeal> _buildWeeklyDietMeals({
    required UserFitnessProfile profile,
    required int dailyCalories,
    required double targetProtein,
    required double targetCarbs,
    required double targetFat,
  }) {
    final List<List<String>> weeklyMenus = _menuTemplatesForGoal(profile.goal);
    final List<DietMeal> meals = [];
    final int baseTs = DateTime.now().millisecondsSinceEpoch;
    int seq = 1;

    for (int d = 0; d < AppStateData.weekDays.length; d++) {
      final String day = AppStateData.weekDays[d];
      final List<String> names = weeklyMenus[d % weeklyMenus.length];

      // Kahvaltı (%25), Öğle (%35), Ara Öğün (%12), Akşam (%28)
      const List<String> types = ['Kahvaltı', 'Öğle', 'Ara Öğün', 'Akşam'];
      const List<double> shares = [0.25, 0.35, 0.12, 0.28];

      for (int m = 0; m < types.length; m++) {
        final double share = shares[m];
        meals.add(
          DietMeal(
            id: 'meal_gen_$seq',
            name: names[m],
            mealType: types[m],
            day: day,
            calories: (dailyCalories * share).round(),
            protein: (targetProtein * share).roundToDouble(),
            carbs: (targetCarbs * share).roundToDouble(),
            fat: (targetFat * share).roundToDouble(),
            isCompleted: false,
            createdAtMs: baseTs + seq,
          ),
        );
        seq++;
      }
    }

    return meals;
  }

  static List<List<String>> _menuTemplatesForGoal(String goal) {
    if (goal == 'Kilo Verme') {
      return const [
        [
          '2 Haşlanmış Yumurta, Lor & Yeşillik',
          'Izgara Tavuk Salata & 3 Kaşık Bulgur',
          'Yeşil Elma & 10 Çiğ Badem',
          'Izgara Balık & Buharda Brokoli',
        ],
        [
          'Yulaflı Omlet & Salatalık',
          'Ton Balıklı Kinoa Salatası',
          'Süzme Yoğurt & Tarçın',
          'Fırın Tavuk Göğsü & Mevsim Salata',
        ],
        [
          'Menemen (Az Yağlı) & 1 Dilim Tam Buğday',
          'Mercimek Çorbası & Izgara Köfte (3 Adet)',
          '1 Kase Kefir & Salatalık',
          'Zeytinyağlı Kabak & Yoğurt',
        ],
        [
          'Lor Peynirli Yumurta Beyazı Omlet',
          'Hindi Füme & Roka Salatası',
          'Armut & 2 Ceviz İçi',
          'Izgara Levrek & Karışık Yeşillik',
        ],
        [
          'Yulaf Ezmesi (Süt & Chia) & 1 Yumurta',
          'Tavuk Şiş & Cacık',
          'Havuç & Ayran',
          'Sebzeli Et Sote & Salata',
        ],
        [
          'Avokadolu Poşe Yumurta & Domates',
          'Haşlanmış Tavuk & Yoğurtlu Semizotu',
          '10 Fındık & Şekersiz Filtre Kahve',
          'Izgara Somon & Roka',
        ],
        [
          'Hafif Kahvaltı Tabağı (Yumurta, Peynir, Yeşillik)',
          'Kuru Fasulye (Az Yağlı) & Cacık',
          '1 Portakal & Yoğurt',
          'Fırında Hindi & Köz Biber',
        ],
      ];
    } else if (goal == 'Kas Kazanma') {
      return const [
        [
          'Yulaf Ezmesi, 3 Yumurta & Fıstık Ezmesi',
          'Izgara Tavuk Göğsü & Basmati Pilav',
          'Muz, Kefir & Badem',
          'Izgara Köfte, Bulgur Pilavı & Salata',
        ],
        [
          'Kaşarlı Omlet & 2 Dilim Tam Tahıllı Ekmek',
          'Tavuklu Makarna & Yoğurt',
          'Protein Pankek / Süzme Yoğurt & Bal',
          'Fırın Somon & Fırın Patates',
        ],
        [
          '3 Yumurtalı Menemen & Tam Buğday Ekmek',
          'Et Sote & Pirinç Pilavı',
          'Yulaflı Muzlu Smoothie',
          'Izgara Tavuk But & Kuskus',
        ],
        [
          'Lor Peynirli Omlet, Zeytin & Bal',
          'Ton Balıklı Makarna Salatası',
          'Yer Fıstığı & 1 Muz',
          'Izgara Biftek & Patates Püresi',
        ],
        [
          'Protein Yulaf Lapası & 2 Haşlanmış Yumurta',
          'Kuru Fasulye, Pirinç Pilavı & Ayran',
          'Ceviz & Süzme Yoğurt',
          'Tavuk Şiş, Lavaş & Köz Sebze',
        ],
        [
          'Peynirli Tost & 2 Yumurta & Süt',
          'Köfteli Wrap & Ayran',
          'Kuru Üzüm & Fındık',
          'Fırın Levrek & Tereyağlı Bulgur',
        ],
        [
          'Zengin Kahvaltı (3 Yumurta, Peynir, Bal)',
          'Kıymalı Makarna & Yoğurt',
          'Kefir & Granola',
          'Izgara Tavuk & Pirinç Pilavı',
        ],
      ];
    }

    // Form Koruma
    return const [
      [
        'Yulaf Ezmesi & 2 Haşlanmış Yumurta',
        'Izgara Tavuk Göğsü & Bulgur Pilavı',
        'Muz & Çiğ Badem',
        'Izgara Köfte & Yeşil Salata',
      ],
      [
        'Lor Peynirli Omlet & Tam Buğday Ekmek',
        'Ton Balıklı Kinoa Salatası',
        'Yoğurt & Ceviz',
        'Fırın Somon & Buharda Sebze',
      ],
      [
        'Menemen & Peynir & Yeşillik',
        'Tavuklu Makarna & Ayran',
        'Elma & Kefir',
        'Et Sote & Bulgur Pilavı',
      ],
      [
        'Haşlanmış Yumurta, Avokado & Ekmek',
        'Mercimek Çorbası & Izgara Tavuk',
        '10 Fındık & Yeşil Çay',
        'Izgara Levrek & Roka Salatası',
      ],
      [
        'Yulaflı Smoothie & Fıstık Ezmesi',
        'Kuru Fasulye, Pilav & Cacık',
        'Süzme Yoğurt & Meyve',
        'Tavuk Şiş & Közlenmiş Sebze',
      ],
      [
        'Poşe Yumurta & Beyaz Peynir',
        'Hindi Füme Sandviç & Ayran',
        'Muz & Badem',
        'Izgara Biftek & Patates Püresi',
      ],
      [
        'Dengeli Pazar Kahvaltısı',
        'Mercimek Çorbası & Tavuk Salata',
        'Kefir & Ceviz',
        'Fırında Sebzeli Tavuk',
      ],
    ];
  }

  static BodyMeasurement _buildInitialMeasurement(
    UserFitnessProfile profile, {
    String dateLabel = 'Başlangıç',
  }) {
    final String effectiveLabel =
        dateLabel.trim().isEmpty ? 'Başlangıç' : dateLabel.trim();
    final int nowMs = DateTime.now().millisecondsSinceEpoch;
    final String id = BodyMeasurement.isInitialLabel(effectiveLabel)
        ? 'm_baslangic_$nowMs'
        : 'm_$nowMs';

    final double bmi = profile.bmi;
    final double fatRatio = profile.bodyFatPercent ??
        estimateBodyFatPercent(
          weightKg: profile.weightKg,
          heightCm: profile.heightCm,
          age: profile.age,
          gender: profile.gender,
          waistCm: profile.waistCm,
        );

    final double armCm = profile.armCm ??
        (profile.gender == 'Kadın'
            ? (25.0 + (profile.weightKg - 55.0) * 0.18)
            : (31.0 + (profile.weightKg - 65.0) * 0.22));

    final double waistCm = profile.waistCm ??
        (profile.gender == 'Kadın'
            ? (66.0 + (bmi - 20.0) * 2.1)
            : (76.0 + (bmi - 21.0) * 2.2));

    return BodyMeasurement(
      id: id,
      dateLabel: effectiveLabel,
      weight: profile.weightKg,
      fatRatio: double.parse(fatRatio.clamp(6.0, 50.0).toStringAsFixed(1)),
      armCircumference: double.parse(armCm.clamp(18.0, 65.0).toStringAsFixed(1)),
      waistCircumference: double.parse(
        waistCm.clamp(45.0, 160.0).toStringAsFixed(1),
      ),
    );
  }
}
