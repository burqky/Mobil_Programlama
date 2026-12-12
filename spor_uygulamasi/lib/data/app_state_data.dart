import '../models/catalog_exercise.dart';
import '../models/assigned_exercise.dart';
import '../models/body_measurement.dart';
import '../models/diet_meal.dart';
import '../models/user_fitness_profile.dart';

// Uygulama genelinde kullanılan başlangıç verileri
class AppStateData {
  static String currentUserName = 'Ahmet Yılmaz';
  static String currentUserEmail = 'ahmet@isparta.edu.tr';
  static String currentStudentNo = '2211012045';
  static bool isOnboardingCompleted = true;
  static UserFitnessProfile? userProfile;

  static const List<String> weekDays = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  /// Sistemin mevcut gününe göre haftanın gün adını döndürür (1. Hafta PDF: if - else if - else)
  static String get todayName {
    final int weekday = DateTime.now().weekday;
    if (weekday == 1) {
      return 'Pazartesi';
    } else if (weekday == 2) {
      return 'Salı';
    } else if (weekday == 3) {
      return 'Çarşamba';
    } else if (weekday == 4) {
      return 'Perşembe';
    } else if (weekday == 5) {
      return 'Cuma';
    } else if (weekday == 6) {
      return 'Cumartesi';
    } else {
      return 'Pazar';
    }
  }

  static final Map<String, String> dayFocusMap = {
    'Pazartesi': 'Göğüs & Ön Kol Antrenmanı',
    'Salı': 'Sırt & Arka Kol Antrenmanı',
    'Çarşamba': 'Bacak & Kardiyo Günü',
    'Perşembe': 'Omuz & Kardiyo Günü',
    'Cuma': 'Tam Vücut Antrenmanı',
    'Cumartesi': 'Aktif Dinlenme & Kardiyo',
    'Pazar': 'Dinlenme Günü',
  };

  static final List<String> targetRegions = [
    'Göğüs',
    'Sırt',
    'Bacak',
    'Omuz',
    'Kol',
    'Karın',
    'Kardiyo',
  ];

  /// 26 evrensel hareketten oluşan varsayılan katalog kopyasını döndürür
  static List<CatalogExercise> defaultCatalogCopy() {
    return [
      CatalogExercise(
        id: 'cat_1',
        name: 'Bench Press',
        region: 'Göğüs',
        sets: '4 Set x 10 Tekrar',
        isCardio: false,
        defaultLastWeek: 70.0,
        defaultTarget: 75.0,
      ),
      CatalogExercise(
        id: 'cat_2',
        name: 'Incline Dumbbell Press',
        region: 'Göğüs',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 24.0,
        defaultTarget: 26.0,
      ),
      CatalogExercise(
        id: 'cat_13',
        name: 'Chest Press Makinesi',
        region: 'Göğüs',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 40.0,
        defaultTarget: 45.0,
      ),
      CatalogExercise(
        id: 'cat_14',
        name: 'Dumbbell Fly',
        region: 'Göğüs',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 12.0,
        defaultTarget: 14.0,
      ),
      CatalogExercise(
        id: 'cat_15',
        name: 'Şınav (Push-Up)',
        region: 'Göğüs',
        sets: '3 Set x 15 Tekrar',
        isCardio: false,
        defaultLastWeek: 12.0,
        defaultTarget: 15.0,
        customUnit: 'tekrar',
      ),
      CatalogExercise(
        id: 'cat_3',
        name: 'Lat Pulldown',
        region: 'Sırt',
        sets: '4 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 55.0,
        defaultTarget: 60.0,
      ),
      CatalogExercise(
        id: 'cat_4',
        name: 'Barbell Row',
        region: 'Sırt',
        sets: '3 Set x 10 Tekrar',
        isCardio: false,
        defaultLastWeek: 50.0,
        defaultTarget: 55.0,
      ),
      CatalogExercise(
        id: 'cat_16',
        name: 'Seated Cable Row',
        region: 'Sırt',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 45.0,
        defaultTarget: 50.0,
      ),
      CatalogExercise(
        id: 'cat_17',
        name: 'Barfiks (Pull-Up)',
        region: 'Sırt',
        sets: '3 Set x 8 Tekrar',
        isCardio: false,
        defaultLastWeek: 6.0,
        defaultTarget: 8.0,
        customUnit: 'tekrar',
      ),
      CatalogExercise(
        id: 'cat_18',
        name: 'Deadlift',
        region: 'Sırt',
        sets: '3 Set x 8 Tekrar',
        isCardio: false,
        defaultLastWeek: 80.0,
        defaultTarget: 85.0,
      ),
      CatalogExercise(
        id: 'cat_5',
        name: 'Squat',
        region: 'Bacak',
        sets: '4 Set x 8 Tekrar',
        isCardio: false,
        defaultLastWeek: 90.0,
        defaultTarget: 95.0,
      ),
      CatalogExercise(
        id: 'cat_6',
        name: 'Leg Press',
        region: 'Bacak',
        sets: '4 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 140.0,
        defaultTarget: 150.0,
      ),
      CatalogExercise(
        id: 'cat_19',
        name: 'Lunge',
        region: 'Bacak',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 16.0,
        defaultTarget: 20.0,
      ),
      CatalogExercise(
        id: 'cat_20',
        name: 'Leg Extension',
        region: 'Bacak',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 45.0,
        defaultTarget: 50.0,
      ),
      CatalogExercise(
        id: 'cat_21',
        name: 'Leg Curl',
        region: 'Bacak',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 40.0,
        defaultTarget: 45.0,
      ),
      // Factory yapıcı ile oluşturulan örnek hareket (2. Hafta PDF Syf 90-95)
      CatalogExercise.varsayilanAgirlik(
        id: 'cat_7',
        name: 'Overhead Shoulder Press',
        region: 'Omuz',
      ),
      CatalogExercise(
        id: 'cat_8',
        name: 'Lateral Raise',
        region: 'Omuz',
        sets: '3 Set x 15 Tekrar',
        isCardio: false,
        defaultLastWeek: 10.0,
        defaultTarget: 12.5,
      ),
      CatalogExercise(
        id: 'cat_22',
        name: 'Dumbbell Shoulder Press',
        region: 'Omuz',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 16.0,
        defaultTarget: 18.0,
      ),
      CatalogExercise(
        id: 'cat_9',
        name: 'Barbell Bicep Curl',
        region: 'Kol',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 25.0,
        defaultTarget: 27.5,
      ),
      CatalogExercise(
        id: 'cat_10',
        name: 'Tricep Rope Pushdown',
        region: 'Kol',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 30.0,
        defaultTarget: 35.0,
      ),
      CatalogExercise(
        id: 'cat_23',
        name: 'Dumbbell Hammer Curl',
        region: 'Kol',
        sets: '3 Set x 12 Tekrar',
        isCardio: false,
        defaultLastWeek: 12.0,
        defaultTarget: 14.0,
      ),
      CatalogExercise(
        id: 'cat_24',
        name: 'Mekik (Crunch)',
        region: 'Karın',
        sets: '3 Set x 20 Tekrar',
        isCardio: false,
        defaultLastWeek: 20.0,
        defaultTarget: 25.0,
        customUnit: 'tekrar',
      ),
      CatalogExercise(
        id: 'cat_25',
        name: 'Plank',
        region: 'Karın',
        sets: '3 Set x 45 sn',
        isCardio: false,
        defaultLastWeek: 45.0,
        defaultTarget: 60.0,
        customUnit: 'sn',
      ),
      CatalogExercise.cardioDefault(
        id: 'cat_11',
        name: 'Koşu Bandı',
        defaultLastWeek: 25.0,
        defaultTarget: 30.0,
      ),
      CatalogExercise.cardioDefault(
        id: 'cat_12',
        name: 'Kondisyon Bisikleti',
        defaultLastWeek: 20.0,
        defaultTarget: 25.0,
      ),
      CatalogExercise.cardioDefault(
        id: 'cat_26',
        name: 'Eliptik Bisiklet',
        defaultLastWeek: 20.0,
        defaultTarget: 25.0,
      ),
    ];
  }

  static final List<CatalogExercise> catalogExercises = defaultCatalogCopy();

  static final List<AssignedExercise> assignedExercises = [
    AssignedExercise(
      id: 'asg_1',
      exercise: catalogExercises[0],
      day: 'Pazartesi',
      lastWeekValue: 70.0,
      targetValue: 75.0,
      currentValue: null,
      isCompleted: false,
    ),
    AssignedExercise(
      id: 'asg_2',
      exercise: catalogExercises[1],
      day: 'Pazartesi',
      lastWeekValue: 24.0,
      targetValue: 26.0,
      currentValue: null,
      isCompleted: false,
    ),
    AssignedExercise(
      id: 'asg_3',
      exercise: catalogExercises[8],
      day: 'Pazartesi',
      lastWeekValue: 25.0,
      targetValue: 27.5,
      currentValue: 27.5,
      isCompleted: true,
    ),
    AssignedExercise(
      id: 'asg_4',
      exercise: catalogExercises[2],
      day: 'Salı',
      lastWeekValue: 55.0,
      targetValue: 60.0,
    ),
    AssignedExercise(
      id: 'asg_5',
      exercise: catalogExercises[3],
      day: 'Salı',
      lastWeekValue: 50.0,
      targetValue: 55.0,
    ),
    AssignedExercise(
      id: 'asg_6',
      exercise: catalogExercises[9],
      day: 'Salı',
      lastWeekValue: 30.0,
      targetValue: 35.0,
    ),
    AssignedExercise(
      id: 'asg_7',
      exercise: catalogExercises[4],
      day: 'Çarşamba',
      lastWeekValue: 90.0,
      targetValue: 95.0,
    ),
    AssignedExercise(
      id: 'asg_8',
      exercise: catalogExercises[5],
      day: 'Çarşamba',
      lastWeekValue: 140.0,
      targetValue: 150.0,
    ),
    AssignedExercise(
      id: 'asg_9',
      exercise: catalogExercises[10],
      day: 'Çarşamba',
      lastWeekValue: 25.0,
      targetValue: 30.0,
    ),
    AssignedExercise(
      id: 'asg_10',
      exercise: catalogExercises[6],
      day: 'Perşembe',
      lastWeekValue: 40.0,
      targetValue: 42.5,
    ),
    AssignedExercise(
      id: 'asg_11',
      exercise: catalogExercises[7],
      day: 'Perşembe',
      lastWeekValue: 10.0,
      targetValue: 12.5,
    ),
    AssignedExercise(
      id: 'asg_12',
      exercise: catalogExercises[0],
      day: 'Cuma',
      lastWeekValue: 70.0,
      targetValue: 75.0,
    ),
    AssignedExercise(
      id: 'asg_13',
      exercise: catalogExercises[2],
      day: 'Cuma',
      lastWeekValue: 55.0,
      targetValue: 60.0,
    ),
    AssignedExercise(
      id: 'asg_14',
      exercise: catalogExercises[11],
      day: 'Cumartesi',
      lastWeekValue: 20.0,
      targetValue: 25.0,
    ),
  ];

  // Kullanıcı henüz ölçüm eklemediyse boş başlar (sahte başlangıç ölçümü gösterilmez)
  static final List<BodyMeasurement> bodyMeasurements = [];

  // Diyet Takip Ekranı Sabitleri ve Başlangıç Verileri
  static const List<String> mealTypes = [
    'Kahvaltı',
    'Öğle',
    'Akşam',
    'Ara Öğün',
  ];

  static int dailyCalorieGoal = 2200;
  static int dailyWaterGoal = 8;

  static final Map<String, int> waterGlassesByDay = {
    'Pazartesi': 5,
    'Salı': 4,
    'Çarşamba': 6,
    'Perşembe': 4,
    'Cuma': 5,
    'Cumartesi': 5,
    'Pazar': 4,
  };

  static final List<DietMeal> dietMeals = [
    // Pazartesi
    DietMeal(
      id: 'meal_pzt_1',
      name: 'Yulaf Ezmesi & 3 Haşlanmış Yumurta',
      mealType: 'Kahvaltı',
      day: 'Pazartesi',
      calories: 520,
      protein: 32,
      carbs: 54,
      fat: 18,
      isCompleted: true,
      createdAtMs: 1700000010000,
    ),
    DietMeal(
      id: 'meal_pzt_2',
      name: 'Izgara Tavuk Göğsü & Basmati Pilav',
      mealType: 'Öğle',
      day: 'Pazartesi',
      calories: 640,
      protein: 48,
      carbs: 72,
      fat: 14,
      isCompleted: true,
      createdAtMs: 1700000011000,
    ),
    DietMeal(
      id: 'meal_pzt_3',
      name: 'Muz & Çiğ Badem',
      mealType: 'Ara Öğün',
      day: 'Pazartesi',
      calories: 210,
      protein: 6,
      carbs: 28,
      fat: 9,
      isCompleted: false,
      createdAtMs: 1700000012000,
    ),
    DietMeal(
      id: 'meal_pzt_4',
      name: 'Izgara Köfte & Yeşil Salata',
      mealType: 'Akşam',
      day: 'Pazartesi',
      calories: 580,
      protein: 42,
      carbs: 24,
      fat: 30,
      isCompleted: false,
      createdAtMs: 1700000013000,
    ),
    // Salı
    DietMeal(
      id: 'meal_sal_1',
      name: 'Lor Peynirli Omlet & Tam Buğday Ekmek',
      mealType: 'Kahvaltı',
      day: 'Salı',
      calories: 480,
      protein: 34,
      carbs: 38,
      fat: 20,
      isCompleted: true,
      createdAtMs: 1700000014000,
    ),
    DietMeal(
      id: 'meal_sal_2',
      name: 'Ton Balıklı Kinoa Salatası',
      mealType: 'Öğle',
      day: 'Salı',
      calories: 560,
      protein: 44,
      carbs: 48,
      fat: 18,
      isCompleted: false,
      createdAtMs: 1700000015000,
    ),
    DietMeal(
      id: 'meal_sal_3',
      name: 'Fırın Somon & Buharda Sebze',
      mealType: 'Akşam',
      day: 'Salı',
      calories: 610,
      protein: 45,
      carbs: 22,
      fat: 34,
      isCompleted: false,
      createdAtMs: 1700000016000,
    ),
    // Çarşamba
    DietMeal(
      id: 'meal_car_1',
      name: 'Protein Pankek & Yaban Mersini',
      mealType: 'Kahvaltı',
      day: 'Çarşamba',
      calories: 490,
      protein: 35,
      carbs: 56,
      fat: 12,
      isCompleted: true,
      createdAtMs: 1700000017000,
    ),
    DietMeal(
      id: 'meal_car_2',
      name: 'Hindi Füme Sandviç & Ayran',
      mealType: 'Öğle',
      day: 'Çarşamba',
      calories: 540,
      protein: 38,
      carbs: 58,
      fat: 15,
      isCompleted: false,
      createdAtMs: 1700000018000,
    ),
    DietMeal(
      id: 'meal_car_3',
      name: 'Et Sote & Bulgur Pilavı',
      mealType: 'Akşam',
      day: 'Çarşamba',
      calories: 670,
      protein: 46,
      carbs: 62,
      fat: 24,
      isCompleted: false,
      createdAtMs: 1700000019000,
    ),
    // Perşembe
    DietMeal(
      id: 'meal_per_1',
      name: 'Menemen & Zeytin & Tam Tahıllı Ekmek',
      mealType: 'Kahvaltı',
      day: 'Perşembe',
      calories: 510,
      protein: 26,
      carbs: 42,
      fat: 25,
      isCompleted: true,
      createdAtMs: 1700000020000,
    ),
    DietMeal(
      id: 'meal_per_2',
      name: 'Tavuklu Makarna & Yoğurt',
      mealType: 'Öğle',
      day: 'Perşembe',
      calories: 680,
      protein: 45,
      carbs: 82,
      fat: 16,
      isCompleted: false,
      createdAtMs: 1700000021000,
    ),
    DietMeal(
      id: 'meal_per_3',
      name: 'Izgara Levrek & Roka Salatası',
      mealType: 'Akşam',
      day: 'Perşembe',
      calories: 520,
      protein: 44,
      carbs: 14,
      fat: 28,
      isCompleted: false,
      createdAtMs: 1700000022000,
    ),
    // Cuma
    DietMeal(
      id: 'meal_cum_1',
      name: 'Yulaflı Smoothie & Fıstık Ezmesi',
      mealType: 'Kahvaltı',
      day: 'Cuma',
      calories: 530,
      protein: 30,
      carbs: 60,
      fat: 18,
      isCompleted: true,
      createdAtMs: 1700000023000,
    ),
    DietMeal(
      id: 'meal_cum_2',
      name: 'Kuru Fasulye, Pirinç Pilavı & Cacık',
      mealType: 'Öğle',
      day: 'Cuma',
      calories: 650,
      protein: 32,
      carbs: 92,
      fat: 15,
      isCompleted: false,
      createdAtMs: 1700000024000,
    ),
    DietMeal(
      id: 'meal_cum_3',
      name: 'Tavuk Şiş & Közlenmiş Sebze',
      mealType: 'Akşam',
      day: 'Cuma',
      calories: 560,
      protein: 48,
      carbs: 28,
      fat: 24,
      isCompleted: false,
      createdAtMs: 1700000025000,
    ),
    // Cumartesi
    DietMeal(
      id: 'meal_cmt_1',
      name: 'Avokadolu Poşe Yumurta & Peynir',
      mealType: 'Kahvaltı',
      day: 'Cumartesi',
      calories: 540,
      protein: 28,
      carbs: 34,
      fat: 30,
      isCompleted: true,
      createdAtMs: 1700000026000,
    ),
    DietMeal(
      id: 'meal_cmt_2',
      name: 'Süzme Yoğurt & Ceviz & Bal',
      mealType: 'Ara Öğün',
      day: 'Cumartesi',
      calories: 240,
      protein: 14,
      carbs: 20,
      fat: 12,
      isCompleted: true,
      createdAtMs: 1700000027000,
    ),
    DietMeal(
      id: 'meal_cmt_3',
      name: 'Izgara Biftek & Patates Püresi',
      mealType: 'Akşam',
      day: 'Cumartesi',
      calories: 720,
      protein: 52,
      carbs: 56,
      fat: 30,
      isCompleted: false,
      createdAtMs: 1700000028000,
    ),
    // Pazar
    DietMeal(
      id: 'meal_paz_1',
      name: 'Serpme Kahvaltı (Yumurta, Peynir, Yeşillik)',
      mealType: 'Kahvaltı',
      day: 'Pazar',
      calories: 620,
      protein: 34,
      carbs: 48,
      fat: 30,
      isCompleted: true,
      createdAtMs: 1700000029000,
    ),
    DietMeal(
      id: 'meal_paz_2',
      name: 'Mercimek Çorbası & Izgara Tavuk Salata',
      mealType: 'Öğle',
      day: 'Pazar',
      calories: 540,
      protein: 42,
      carbs: 46,
      fat: 18,
      isCompleted: false,
      createdAtMs: 1700000030000,
    ),
    DietMeal.quickSnack(
      id: 'meal_paz_3',
      name: 'Elma & Kefir',
      day: 'Pazar',
      calories: 190,
    ),
  ];
}
