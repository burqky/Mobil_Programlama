import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spor_uygulamasi/data/app_state_data.dart';
import 'package:spor_uygulamasi/main.dart';
import 'package:spor_uygulamasi/models/user_fitness_profile.dart';
import 'package:spor_uygulamasi/services/program_generator_service.dart';

void main() {
  test('ProgramGeneratorService bilimsel hesaplama ve bolunme testleri', () {
    final maleGain = UserFitnessProfile(
      gender: 'Erkek',
      age: 22,
      heightCm: 180,
      weightKg: 75,
      goal: 'Kas Kazanma',
      level: 'Orta',
      weeklyDays: 4,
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

    final int calMaleGain = ProgramGeneratorService.calculateDailyCalories(
      maleGain,
    );
    final int calFemaleCut = ProgramGeneratorService.calculateDailyCalories(
      femaleCut,
    );
    expect(calMaleGain, greaterThan(calFemaleCut));
    expect(ProgramGeneratorService.calculateDailyWaterGlasses(75), 10);

    final plan4 = ProgramGeneratorService.generate(maleGain);
    expect(plan4.splitName, 'Üst / Alt Vücut (4 Gün)');
    expect(plan4.assignedExercises.isNotEmpty, isTrue);
    expect(plan4.dietMeals.length, 28); // 7 gün x 4 öğün
    expect(plan4.initialMeasurement.weight, 75);

    final plan3 = ProgramGeneratorService.generate(femaleCut);
    expect(plan3.splitName, 'Tam Vücut (3 Gün)');
    expect(
      plan3.assignedExercises.any((e) => e.exercise.isCardio),
      isTrue,
    );
  });

  testWidgets('Uygulama acilis (Splash) ve giris ekrani testi', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SporUygulamasiApp());

    // İlk açılışta Splash ekranının göründüğünü doğrula
    expect(find.text('SPOR TAKİP'), findsOneWidget);

    // 2.5 saniyelik Splash süresini ilerletip Giriş ekranına geçişi doğrula
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.pumpAndSettle();

    // Giriş ekranı başlığını ve butonunu doğrula
    expect(find.text('Hoş Geldiniz'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);

    // Boş formda Giriş Yap'a basınca Form validator hatası görünür
    await tester.tap(find.text('Giriş Yap'));
    await tester.pumpAndSettle();
    expect(find.text('E-posta alanı boş bırakılamaz.'), findsOneWidget);

    // Geçerli e-posta ve şifre girerek giriş yap
    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'ahmet@isparta.edu.tr');
    await tester.enterText(loginFields.at(1), '123456');
    await tester.tap(find.text('Giriş Yap'));
    await tester.pumpAndSettle();

    // Ana ekranda Günün Programı sekmesinin açıldığını doğrula
    expect(find.text('Günün Programı'), findsOneWidget);
  });

  testWidgets('Yeni kayit sonrasi Kisisel Program Kurulumu testi', (
    WidgetTester tester,
  ) async {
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

    await tester.ensureVisible(find.text('Programımı Oluştur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Programımı Oluştur'));
    await tester.pumpAndSettle();

    expect(find.text('Günün Programı'), findsOneWidget);
    expect(AppStateData.userProfile?.goal, 'Kas Kazanma');
    expect(AppStateData.userProfile?.weeklyDays, 4);
  });

  testWidgets('Tum sekmeler, Hareket Havuzu ve diyaloglar hatasiz acilir', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SporUygulamasiApp());
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    final loginFields = find.byType(TextFormField);
    await tester.enterText(loginFields.at(0), 'ahmet@isparta.edu.tr');
    await tester.enterText(loginFields.at(1), '123456');
    await tester.tap(find.text('Giriş Yap'));
    await tester.pumpAndSettle();

    // Haftalık Program sekmesi ve SimpleDialog
    await tester.tap(find.text('Haftalık'));
    await tester.pumpAndSettle();
    expect(find.text('Haftalık Program'), findsOneWidget);

    await tester.tap(find.text('Güne Hareket Ekle'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('İptal'));
    await tester.pumpAndSettle();
    expect(find.text('İptal'), findsOneWidget);
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();

    // Hareket Havuzu ekranı, Bölgeler ve HareketFormDialog
    await tester.tap(find.text('Tüm Hareketlerim'));
    await tester.pumpAndSettle();
    expect(find.text('Hareket Havuzu'), findsOneWidget);

    await tester.tap(find.text('Bölgeler'));
    await tester.pumpAndSettle();
    expect(find.text('Ekle'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Yeni Hareket Ekle'), findsOneWidget);
    await tester.tap(find.text('İptal'));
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

    await tester.tap(find.text('Öğün Ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni Öğün Ekle'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Izgara Somon');
    await tester.enterText(fields.at(1), '520');
    await tester.enterText(fields.at(2), '42');
    await tester.enterText(fields.at(3), '10');
    await tester.enterText(fields.at(4), '28');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();

    final verticalScrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Izgara Somon'),
      200,
      scrollable: verticalScrollable,
    );
    expect(find.text('Izgara Somon'), findsOneWidget);

    // Ölçümler sekmesi ve Yeni Ölçüm AlertDialog
    await tester.tap(find.text('Ölçümler'));
    await tester.pumpAndSettle();
    expect(find.text('Güncel Ölçümlerim'), findsOneWidget);

    await tester.tap(find.text('Yeni Ölçüm'));
    await tester.pumpAndSettle();
    expect(find.text('Yeni Ölçüm Ekle'), findsOneWidget);
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();

    // Hesabım sekmesi, Veritabanı Durumu, Programı Yeniden Oluştur ve Şifre Değiştir diyaloğu
    await tester.tap(find.text('Hesabım').last);
    await tester.pumpAndSettle();
    expect(find.text('Veritabanı Durumu'), findsOneWidget);
    expect(find.text('Programı Yeniden Oluştur'), findsOneWidget);
    expect(find.text('Şifre Değiştir'), findsOneWidget);
    expect(find.text('Çıkış Yap'), findsOneWidget);

    await tester.tap(find.text('Şifre Değiştir'));
    await tester.pumpAndSettle();
    expect(find.text('Mevcut Şifre'), findsOneWidget);
    expect(find.text('Yeni Şifre'), findsOneWidget);
    expect(find.text('Yeni Şifre Tekrar'), findsOneWidget);
    await tester.tap(find.text('İptal'));
    await tester.pumpAndSettle();
  });
}
