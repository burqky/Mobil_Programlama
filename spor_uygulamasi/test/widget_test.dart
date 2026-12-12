import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spor_uygulamasi/data/app_state_data.dart';
import 'package:spor_uygulamasi/main.dart';

void main() {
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

    // Hesabım sekmesi, Veritabanı Durumu ve Şifre Değiştir diyaloğu
    await tester.tap(find.text('Hesabım').last);
    await tester.pumpAndSettle();
    expect(find.text('Veritabanı Durumu'), findsOneWidget);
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
