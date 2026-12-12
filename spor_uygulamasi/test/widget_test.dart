import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spor_uygulamasi/data/app_state_data.dart';
import 'package:spor_uygulamasi/main.dart';
import 'package:spor_uygulamasi/models/assigned_exercise.dart';
import 'package:spor_uygulamasi/models/body_measurement.dart';
import 'package:spor_uygulamasi/models/catalog_exercise.dart';
import 'package:spor_uygulamasi/models/food_item.dart';
import 'package:spor_uygulamasi/models/user_fitness_profile.dart';
import 'package:spor_uygulamasi/services/exercise_database_service.dart';
import 'package:spor_uygulamasi/services/food_database_service.dart';
import 'package:spor_uygulamasi/services/program_generator_service.dart';
import 'package:spor_uygulamasi/widgets/measurement_line_chart.dart';

void main() {
  test('ProgramGeneratorService bilimsel hesaplama, Katch-McArdle ve bolunme testleri', () {
    final maleNoFat = UserFitnessProfile(
      gender: 'Erkek',
      age: 22,
      heightCm: 180,
      weightKg: 75,
      goal: 'Kas Kazanma',
      level: 'Orta',
      weeklyDays: 4,
    );
    final maleWithFat = UserFitnessProfile(
      gender: 'Erkek',
      age: 22,
      heightCm: 180,
      weightKg: 75,
      goal: 'Kas Kazanma',
      level: 'Orta',
      weeklyDays: 4,
      bodyFatPercent: 14.0,
      waistCm: 80.0,
      armCm: 37.5,
    );
    final femaleCut = UserFitnessProfile(
      gender: 'Kadın',
      age: 24,
      heightCm: 165,
      weightKg: 68,
      goal: 'Kilo Verme',
      level: 'Başlangıç',
      weeklyDays: 3,
    );

    expect(ProgramGeneratorService.usesKatchMcArdle(maleNoFat), isFalse);
    expect(
      ProgramGeneratorService.getFormulaLabel(maleNoFat),
      'Mifflin-St Jeor',
    );
    expect(ProgramGeneratorService.usesKatchMcArdle(maleWithFat), isTrue);
    expect(
      ProgramGeneratorService.getFormulaLabel(maleWithFat),
      'Katch-McArdle (Yağ oranı dahil)',
    );

    final int calMaleNoFat = ProgramGeneratorService.calculateDailyCalories(
      maleNoFat,
    );
    final int calMaleWithFat = ProgramGeneratorService.calculateDailyCalories(
      maleWithFat,
    );
    final int calFemaleCut = ProgramGeneratorService.calculateDailyCalories(
      femaleCut,
    );
    expect(calMaleNoFat, greaterThan(calFemaleCut));
    expect(calMaleWithFat, isNot(equals(calMaleNoFat)));
    expect(ProgramGeneratorService.calculateDailyWaterGlasses(75), 10);

    final planWithFat = ProgramGeneratorService.generate(maleWithFat);
    expect(planWithFat.formulaLabel, 'Katch-McArdle (Yağ oranı dahil)');
    expect(planWithFat.splitName, 'Üst / Alt Vücut (4 Gün)');
    expect(planWithFat.assignedExercises.isNotEmpty, isTrue);
    expect(planWithFat.dietMeals.length, 28); // 7 gün x 4 öğün
    expect(planWithFat.initialMeasurement.weight, 75);
    expect(planWithFat.initialMeasurement.fatRatio, 14.0);
    expect(planWithFat.initialMeasurement.waistCircumference, 80.0);
    expect(planWithFat.initialMeasurement.armCircumference, 37.5);

    final plan3 = ProgramGeneratorService.generate(femaleCut);
    expect(plan3.splitName, 'Tam Vücut (3 Gün)');
    expect(
      plan3.assignedExercises.any((e) => e.exercise.isCardio),
      isTrue,
    );

    // RFM ve Deurenberg otomatik yağ oranı hesaplama testleri
    final double rfmMale = ProgramGeneratorService.estimateBodyFatPercent(
      weightKg: 80,
      heightCm: 180,
      age: 25,
      gender: 'Erkek',
      waistCm: 85,
    );
    expect(rfmMale, closeTo(21.6, 0.2));

    final double rfmFemale = ProgramGeneratorService.estimateBodyFatPercent(
      weightKg: 62,
      heightCm: 165,
      age: 25,
      gender: 'Kadın',
      waistCm: 72,
    );
    expect(rfmFemale, closeTo(30.2, 0.2));

    final double deurenbergFallback =
        ProgramGeneratorService.estimateBodyFatPercent(
      weightKg: 80,
      heightCm: 180,
      age: 25,
      gender: 'Erkek',
      waistCm: null,
    );
    expect(deurenbergFallback, greaterThan(10));
  });

  test('FoodDatabaseService Turkce besin veritabani ve gramaj hesaplama testi', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final List<FoodItem> allFoods = await FoodDatabaseService.loadFoods();
    expect(allFoods.length, greaterThanOrEqualTo(140));

    final List<FoodItem> chickenRice = await FoodDatabaseService.searchFoods(
      'tavuk pilav',
    );
    expect(chickenRice.isNotEmpty, isTrue);
    expect(chickenRice.first.name, contains('Tavuk Pilav'));

    final List<FoodItem> kofte = await FoodDatabaseService.searchFoods('kofte');
    expect(kofte.isNotEmpty, isTrue);

    final List<FoodItem> yogurt = await FoodDatabaseService.searchFoods(
      'yogurt',
    );
    expect(yogurt.isNotEmpty, isTrue);

    final FoodItem sample = chickenRice.first;
    final int cal300 = sample.caloriesForGrams(300);
    final int cal150 = sample.caloriesForGrams(150);
    expect(cal150, closeTo(cal300 / 2, 1));
  });

  test('ExerciseDatabaseService hazir hareket veritabani, arama ve bolge filtreleme testi', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final List<CatalogExercise> allExercises =
        await ExerciseDatabaseService.loadExercises();
    expect(allExercises.length, greaterThanOrEqualTo(850));

    // 26 çekirdek hareketin görselleri ve Türkçe adımları ile yüklendiğini doğrula
    for (int i = 1; i <= 26; i++) {
      final CatalogExercise? core = ExerciseDatabaseService.findById('cat_$i');
      expect(core, isNotNull, reason: 'cat_$i bulunamadı');
      expect(core!.images.length, greaterThanOrEqualTo(2));
      expect(core.instructions.isNotEmpty, isTrue);
    }

    final List<CatalogExercise> benchMatches =
        ExerciseDatabaseService.searchExercises(query: 'bench');
    expect(benchMatches.isNotEmpty, isTrue);
    expect(benchMatches.first.name, 'Bench Press');

    final List<CatalogExercise> gogusMatches =
        ExerciseDatabaseService.searchExercises(query: 'gogus');
    expect(gogusMatches.isNotEmpty, isTrue);

    final List<CatalogExercise> cardioMatches =
        ExerciseDatabaseService.searchExercises(region: 'Kardiyo');
    expect(cardioMatches.isNotEmpty, isTrue);
    expect(cardioMatches.every((e) => e.region == 'Kardiyo'), isTrue);

    final CatalogExercise bareLegacy = CatalogExercise(
      id: 'cat_1',
      name: 'Bench Press',
      region: 'Göğüs',
      sets: '4 Set x 10 Tekrar',
      isCardio: false,
      defaultLastWeek: 70.0,
      defaultTarget: 75.0,
    );
    final CatalogExercise enriched =
        ExerciseDatabaseService.enrichExercise(bareLegacy);
    expect(enriched.images.length, greaterThanOrEqualTo(2));
    expect(enriched.instructions.isNotEmpty, isTrue);
  });

  testWidgets('Uygulama acilis (Splash), geri yigini ve giris ekrani testi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SporUygulamasiApp());

    // İlk açılışta Splash ekranının göründüğünü doğrula
    expect(find.text('SPOR TAKİP'), findsOneWidget);

    // 2.5 saniyelik Splash süresini ilerletip Giriş ekranına geçişi doğrula
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();

    // Splash ekranının geri yığınından (back stack) çıkarıldığını doğrula
    expect(find.text('Hoş Geldiniz'), findsOneWidget);
    final BuildContext authCtx = tester.element(find.text('Hoş Geldiniz'));
    expect(Navigator.canPop(authCtx), isFalse);

    // Boş formda Giriş Yap'a basınca Form validator hatası görünür
    expect(find.text('Kullanıcı Adı veya E-posta'), findsOneWidget);
    await tester.tap(find.text('Giriş Yap'));
    await tester.pumpAndSettle();
    expect(
      find.text('Kullanıcı adı veya e-posta boş bırakılamaz.'),
      findsOneWidget,
    );

    // Geçerli kullanıcı adı ve şifre girerek giriş yap
    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'ahmetyilmaz');
    await tester.enterText(loginFields.at(1), '123456');
    await tester.tap(find.text('Giriş Yap'));
    await tester.pumpAndSettle();

    expect(AppStateData.currentUsername, 'ahmetyilmaz');
    // Ana ekranda Günün Programı sekmesinin açıldığını ve geri tuşuyla Splash/Auth'a dönülemediğini doğrula
    expect(find.text('Günün Programı'), findsOneWidget);
    final BuildContext homeCtx = tester.element(find.text('Günün Programı'));
    expect(Navigator.canPop(homeCtx), isFalse);
  });

  testWidgets('Yeni kayit sonrasi Kisisel Program Kurulumu ve opsiyonel olcumler testi', (
    WidgetTester tester,
  ) async {
    AppStateData.bodyMeasurements.clear();
    AppStateData.userProfile = null;

    await tester.pumpWidget(const SporUygulamasiApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // Kayıt Ol moduna geç
    await tester.tap(find.text('Kayıt Ol'));
    await tester.pumpAndSettle();

    final regFields = find.byType(TextFormField);
    await tester.enterText(regFields.at(0), 'Ayşe Demir');
    await tester.enterText(regFields.at(1), 'aysedemir');
    await tester.enterText(regFields.at(2), 'ayse@isparta.edu.tr');
    await tester.enterText(regFields.at(3), '05551112233');
    await tester.enterText(regFields.at(4), '123456');
    await tester.enterText(regFields.at(5), '123456');

    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Kayıt Ol'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Kayıt Ol'));
    await tester.pumpAndSettle();

    // Kişisel Program Kurulumu ekranının açıldığını doğrula
    expect(find.text('Kişisel Program Kurulumu'), findsOneWidget);

    // İsteğe bağlı Yağ (%) alanını gir ve Katch-McArdle formülüne geçtiğini doğrula
    final fatField = find.widgetWithText(TextFormField, 'Yağ (%)');
    await tester.ensureVisible(fatField);
    await tester.pumpAndSettle();
    await tester.enterText(fatField, '15');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Kas Kazanma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kas Kazanma'));
    await tester.ensureVisible(find.text('4 Gün'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('4 Gün'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Hesaplanan Plan Özeti'));
    await tester.pumpAndSettle();
    expect(find.text('Hesaplanan Plan Özeti'), findsOneWidget);
    expect(
      find.text('• Hesaplama Yöntemi: Katch-McArdle (Yağ oranı dahil)'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Programımı Oluştur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Programımı Oluştur'));
    await tester.pumpAndSettle();

    expect(find.text('Günün Programı'), findsOneWidget);
    expect(AppStateData.userProfile?.goal, 'Kas Kazanma');
    expect(AppStateData.userProfile?.weeklyDays, 4);
    expect(AppStateData.userProfile?.bodyFatPercent, 15.0);
    expect(AppStateData.bodyMeasurements.length, 1);
    expect(AppStateData.bodyMeasurements.first.fatRatio, 15.0);
  });

  testWidgets('Tum sekmeler, bos olcum durumu, cizgi grafik ve diyaloglar testi', (
    WidgetTester tester,
  ) async {
    AppStateData.bodyMeasurements.clear();
    AppStateData.userProfile = null;

    await tester.pumpWidget(const SporUygulamasiApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'ahmetyilmaz');
    await tester.enterText(loginFields.at(1), '123456');
    await tester.tap(find.text('Giriş Yap'));
    await tester.pumpAndSettle();

    // Haftalık Program sekmesi: tek buton (Güne Hareket Ekle), tek seferde 1 ekleme ve tekrar ekleme engeli
    await tester.tap(find.text('Haftalık'));
    await tester.pumpAndSettle();
    expect(find.text('Haftalık Program'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Hareket Havuzu'), findsNothing);

    await tester.tap(find.text('Güne Hareket Ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Pazartesi • Hareket Ekle'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Hareket Ara'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Hareket Ara'),
      'Squat',
    );
    await tester.pumpAndSettle();
    expect(find.text('Squat'), findsWidgets);
    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await tester.pumpAndSettle();

    // Tek hareket eklenince otomatik olarak Haftalık Program'a dönmeli
    expect(find.text('Haftalık Program'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Squat'),
      150,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text('Squat'), findsOneWidget);

    // Aynı hareket tekrar açıldığında ekli olarak görünmeli
    await tester.tap(find.text('Güne Hareket Ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Hareket Ara'),
      'Squat',
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // AppBar üzerinden Hareket Havuzu ekranı: kullanıcı ekleme yok, hız ayarlı GIF animasyonu var
    await tester.tap(find.byTooltip('Hareket Havuzu'));
    await tester.pumpAndSettle();
    expect(find.text('Hareket Havuzu'), findsOneWidget);
    expect(find.text('Bölgeler'), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Hareket Ara'),
      'Bench Press',
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find
          .descendant(
            of: find.byType(ListTile),
            matching: find.text('Bench Press'),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Nasıl Yapılır?'), findsOneWidget);
    expect(find.text('Duraklat'), findsOneWidget);
    expect(find.text('0.5x'), findsOneWidget);
    expect(find.text('1x'), findsOneWidget);
    expect(find.text('2x'), findsOneWidget);
    expect(find.text('1. Başlangıç'), findsNothing);
    expect(find.text('2. Bitiş'), findsNothing);
    expect(find.text('Programa Ekle'), findsOneWidget);

    await tester.tap(find.text('2x'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kapat'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Diyet Takibi sekmesi, su sayacı ve yeni öğün ekleme testi
    await tester.tap(find.text('Diyet'));
    await tester.pumpAndSettle();
    expect(find.text('Diyet Takibi'), findsOneWidget);
    expect(find.text('Günlük Kalori Özeti'), findsOneWidget);
    expect(find.text('Su Tüketimi'), findsOneWidget);
    expect(find.text('Öğün Ekle'), findsOneWidget);

    final int initialWater =
        AppStateData.waterGlassesByDay[AppStateData.todayName] ?? 0;
    await tester.tap(find.byTooltip('Artır'));
    await tester.pumpAndSettle();
    expect(
      find.text('${initialWater + 1} / ${AppStateData.dailyWaterGoal} Bardak'),
      findsOneWidget,
    );

    // 1) Akıllı yemek arama ve porsiyon seçimi (Tavuk Pilav -> 0.5x)
    await tester.tap(find.text('Öğün Ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni Öğün Ekle'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Hazır Yemek Ara'),
      'tavuk pilav',
    );
    await tester.pumpAndSettle();
    expect(find.text('Tavuk Pilav (Tavuk Göğüslü)'), findsOneWidget);

    await tester.tap(find.text('Tavuk Pilav (Tavuk Göğüslü)'));
    await tester.pumpAndSettle();

    expect(find.text('0.5x'), findsOneWidget);
    await tester.tap(find.text('0.5x'));
    await tester.pumpAndSettle();
    expect(find.textContaining('228 kcal'), findsOneWidget);

    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Tavuk Pilav (Tavuk Göğüslü)'),
      200,
      scrollable: verticalScrollable,
    );
    expect(find.text('Tavuk Pilav (Tavuk Göğüslü)'), findsOneWidget);

    // Ölçümler sekmesi: başlangıçta boş olduğunu (sahte veri olmadığını) doğrula
    await tester.tap(find.text('Ölçümler'));
    await tester.pumpAndSettle();
    expect(find.text('Güncel Ölçümlerim'), findsOneWidget);
    expect(find.text('-'), findsNWidgets(4));
    expect(find.text('Grafiği görmek için ilk ölçümünü ekle.'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Henüz kayıtlı vücut ölçümü bulunmuyor.'),
      150,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    expect(find.text('Henüz kayıtlı vücut ölçümü bulunmuyor.'), findsOneWidget);

    // 1. Ölçümü ekle: sadece Kilo, Bel ve Kol gir -> Yağ oranı RFM ile otomatik hesaplanmalı
    await tester.scrollUntilVisible(
      find.text('Yeni Ölçüm'),
      -150,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Yeni Ölçüm'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Kilo (kg)'),
      '82',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Bel Çevresi (cm)'),
      '86',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kol Çevresi (cm)'),
      '36',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Bel ve boya göre otomatik hesaplandı (RFM)'),
      findsOneWidget,
    );

    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.text('82.0 kg'), findsOneWidget);
    expect(
      find.text('Değişim çizgisi için en az 2 ölçüm ekleyin'),
      findsOneWidget,
    );

    // 2. Ölçümü ekle -> çizgi grafik ve trend (-1.5 kg) görünmeli
    await tester.tap(find.text('Yeni Ölçüm'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Kilo (kg)'),
      '80.5',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Bel Çevresi (cm)'),
      '84.5',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kol Çevresi (cm)'),
      '36.5',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    expect(find.byType(MeasurementLineChart), findsOneWidget);
    expect(find.text('-1.5 kg'), findsOneWidget);

    // Ölçüm silme butonunu test et
    await tester.scrollUntilVisible(
      find.text('2. Ölçüm'),
      150,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(AppStateData.bodyMeasurements.length, 1);

    // Hesabım sekmesi, profil kartı, Veritabanı Durumu, Programı Yeniden Oluştur ve Şifre Değiştir diyaloğu
    await tester.tap(find.text('Hesabım').last);
    await tester.pumpAndSettle();
    expect(find.text('Veritabanı Durumu'), findsOneWidget);
    expect(find.text('Programı Yeniden Oluştur'), findsOneWidget);
    expect(find.text('Şifre Değiştir'), findsOneWidget);
    expect(find.text('Çıkış Yap'), findsOneWidget);

    await tester.tap(find.text(AppStateData.currentUserName));
    await tester.pumpAndSettle();
    expect(find.text('@ahmetyilmaz'), findsOneWidget);
    expect(find.textContaining('Isparta Uygulamalı Bilimler'), findsNothing);
    expect(find.textContaining('Bilgisayar Mühendisliği'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Şifre Değiştir'),
      150,
      scrollable: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );
    await tester.tap(find.text('Şifre Değiştir'));
    await tester.pumpAndSettle();
    expect(find.text('Mevcut Şifre'), findsOneWidget);
    expect(find.text('Yeni Şifre'), findsOneWidget);
    expect(find.text('Yeni Şifre Tekrar'), findsOneWidget);
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'Olcum siralamasi, program yeniden olusturmada 4. Olcum ve tekrar Baslangic engeli testi',
    (WidgetTester tester) async {
      expect(BodyMeasurement.nextDateLabel([]), 'Başlangıç');
      expect(
        BodyMeasurement.nextDateLabel([
          BodyMeasurement(
            id: 'm1',
            dateLabel: 'Başlangıç',
            weight: 80,
            fatRatio: 18,
            armCircumference: 35,
            waistCircumference: 85,
          ),
          BodyMeasurement(
            id: 'm2',
            dateLabel: '2. Ölçüm',
            weight: 79,
            fatRatio: 17.5,
            armCircumference: 35.2,
            waistCircumference: 84,
          ),
          BodyMeasurement(
            id: 'm3',
            dateLabel: '3. Ölçüm',
            weight: 78,
            fatRatio: 17,
            armCircumference: 35.5,
            waistCircumference: 83,
          ),
        ]),
        '4. Ölçüm',
      );
      expect(
        BodyMeasurement.nextDateLabel([
          BodyMeasurement(
            id: 'm1',
            dateLabel: 'Başlangıç',
            weight: 80,
            fatRatio: 18,
            armCircumference: 35,
            waistCircumference: 85,
          ),
          BodyMeasurement(
            id: 'm3',
            dateLabel: '3. Ölçüm',
            weight: 78,
            fatRatio: 17,
            armCircumference: 35.5,
            waistCircumference: 83,
          ),
        ]),
        '4. Ölçüm',
      );

      AppStateData.bodyMeasurements
        ..clear()
        ..addAll([
          BodyMeasurement(
            id: 'm1',
            dateLabel: 'Başlangıç',
            weight: 82,
            fatRatio: 19,
            armCircumference: 35,
            waistCircumference: 86,
          ),
          BodyMeasurement(
            id: 'm2',
            dateLabel: '2. Ölçüm',
            weight: 81,
            fatRatio: 18.5,
            armCircumference: 35.5,
            waistCircumference: 85,
          ),
          BodyMeasurement(
            id: 'm3',
            dateLabel: '3. Ölçüm',
            weight: 80,
            fatRatio: 18,
            armCircumference: 36,
            waistCircumference: 84,
          ),
        ]);
      AppStateData.userProfile = UserFitnessProfile(
        gender: 'Erkek',
        age: 24,
        heightCm: 178,
        weightKg: 80,
        goal: 'Form Koruma',
        level: 'Orta',
        weeklyDays: 4,
      );

      await tester.pumpWidget(const SporUygulamasiApp());
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final loginFields = find.byType(TextFormField);
      await tester.enterText(loginFields.at(0), 'ahmetyilmaz');
      await tester.enterText(loginFields.at(1), '123456');
      await tester.tap(find.text('Giriş Yap'));
      await tester.pumpAndSettle();

      // Hesabım -> Programı Yeniden Oluştur
      await tester.tap(find.text('Hesabım').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Programı Yeniden Oluştur'));
      await tester.pumpAndSettle();

      expect(find.text('Kişisel Program Kurulumu'), findsOneWidget);
      final weightField = find.widgetWithText(TextFormField, 'Kilo (kg)');
      await tester.enterText(weightField, '79');
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Programımı Oluştur'),
        200,
        scrollable: find.byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Programımı Oluştur'));
      await tester.pumpAndSettle();

      expect(AppStateData.bodyMeasurements.length, 4);
      expect(AppStateData.bodyMeasurements.last.dateLabel, '4. Ölçüm');
      expect(
        AppStateData.bodyMeasurements
            .where((m) => BodyMeasurement.isInitialLabel(m.dateLabel))
            .length,
        1,
      );

      // Ölçümler sekmesinde varsayılan etiketin '5. Ölçüm' olduğunu ve tekrar 'Başlangıç' eklenemediğini doğrula
      await tester.tap(find.text('Ölçümler'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yeni Ölçüm'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextField, '5. Ölçüm'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Dönem / Tarih'),
        'Başlangıç',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Kilo (kg)'), '78.5');
      await tester.enterText(
        find.widgetWithText(TextField, 'Bel Çevresi (cm)'),
        '82',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Kol Çevresi (cm)'),
        '36.5',
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(
        find.text('Başlangıç ölçümü yalnızca bir kez eklenebilir.'),
        findsOneWidget,
      );
      expect(AppStateData.bodyMeasurements.length, 4);
    },
  );

  testWidgets(
    'Gunluk programda harekete dokununca animasyonlu rehber acilma testi',
    (WidgetTester tester) async {
      await ExerciseDatabaseService.loadExercises();
      final CatalogExercise bench =
          ExerciseDatabaseService.findById('cat_1')!;
      AppStateData.assignedExercises
        ..clear()
        ..add(
          AssignedExercise(
            id: 'asg_test_1',
            exercise: bench,
            day: AppStateData.todayName,
            lastWeekValue: 70.0,
            targetValue: 75.0,
          ),
        );

      await tester.pumpWidget(const SporUygulamasiApp());
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final loginFields = find.byType(TextFormField);
      await tester.enterText(loginFields.at(0), 'ahmetyilmaz');
      await tester.enterText(loginFields.at(1), '123456');
      await tester.tap(find.text('Giriş Yap'));
      await tester.pumpAndSettle();

      expect(find.text('Günün Programı'), findsOneWidget);
      expect(find.textContaining('4 Set x 10 Tekrar'), findsNothing);
      await tester.tap(find.text('Bench Press'));
      await tester.pumpAndSettle();

      expect(find.textContaining('4 Set x 10 Tekrar'), findsOneWidget);
      expect(find.text('Nasıl Yapılır?'), findsOneWidget);
      expect(find.text('Duraklat'), findsOneWidget);
      expect(find.text('0.5x'), findsOneWidget);
      expect(find.text('1x'), findsOneWidget);
      expect(find.text('2x'), findsOneWidget);
      expect(find.text('1. Başlangıç'), findsNothing);
      expect(find.text('2. Bitiş'), findsNothing);

      await tester.tap(find.text('2x'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duraklat'));
      await tester.pumpAndSettle();
      expect(find.text('Oynat'), findsOneWidget);

      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();
      expect(find.text('Nasıl Yapılır?'), findsNothing);
    },
  );
}
