import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../data/app_state_data.dart';
import '../firebase_options.dart';
import '../models/assigned_exercise.dart';
import '../models/body_measurement.dart';
import '../models/catalog_exercise.dart';
import '../models/diet_meal.dart';
import '../models/user_fitness_profile.dart';
import 'program_generator_service.dart';

/// Ders Notları (Flutter_10_Hafta.pdf ve sayfa_gecis_veritabani.rar) ile birebir uyumlu
/// Firebase Authentication + Cloud Firestore veritabanı katmanı.
///
/// Eğer `firebase_options.dart` içindeki anahtarlar henüz doldurulmamışsa uygulama
/// otomatik olarak "Yerel Demo Modu"nda hatasız çalışmaya devam eder.
class FirebaseService {
  static bool isFirebaseActive = false;

  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  static String? get currentUid {
    if (!isFirebaseActive) return null;
    return _auth.currentUser?.uid;
  }

  static String get statusLabel {
    if (isFirebaseActive) {
      return 'Firebase Cloud Firestore (Bağlı)';
    }
    return 'Yerel Demo Modu (Firebase Hazır)';
  }

  // ===========================================================================
  // 1. BAŞLATMA (10. Hafta PDF & sayfa_gecis_veritabani/main.dart)
  // ===========================================================================
  static Future<void> initialize() async {
    if (!DefaultFirebaseOptions.isConfigured) {
      isFirebaseActive = false;
      debugPrint(
        'Firebase anahtarları henüz girilmediği için Yerel Demo Modu aktif.',
      );
      return;
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      isFirebaseActive = true;

      if (_auth.currentUser != null) {
        await loadAllUserData();
      }
    } catch (e) {
      debugPrint('Firebase başlatılamadı (Demo moda geçiliyor): $e');
      isFirebaseActive = false;
    }
  }

  static DocumentReference<Map<String, dynamic>> _userDoc(String uid) {
    return _db.collection('kullanicilar').doc(uid);
  }

  // ===========================================================================
  // 2. KİMLİK DOĞRULAMA (sayfa_gecis_veritabani/giris.dart & kayit.dart)
  // ===========================================================================
  static String _normalizeUsername(String input) {
    return input
        .trim()
        .replaceAll('İ', 'i')
        .replaceAll('I', 'ı')
        .toLowerCase();
  }

  static Future<DocumentSnapshot<Map<String, dynamic>>> _getUsernameLookupDoc(
    String normalizedUsername,
  ) {
    return _db.collection('kullanici_adlari').doc(normalizedUsername).get();
  }

  static Future<String?> signIn({
    required String username,
    required String password,
  }) async {
    final String trimmed = username.trim();
    if (!isFirebaseActive) {
      if (trimmed.contains('@')) {
        AppStateData.currentUserEmail = trimmed;
      } else {
        AppStateData.currentUsername = trimmed;
      }
      return null;
    }

    try {
      String resolvedEmail;
      if (trimmed.contains('@')) {
        resolvedEmail = trimmed;
      } else {
        final String normalized = _normalizeUsername(trimmed);
        if (normalized.isEmpty) {
          return 'Lütfen geçerli bir kullanıcı adı giriniz.';
        }
        final DocumentSnapshot<Map<String, dynamic>> lookupSnap =
            await _getUsernameLookupDoc(normalized);
        if (!lookupSnap.exists) {
          return 'Bu kullanıcı adına kayıtlı hesap bulunamadı.';
        }
        final String? emailFromLookup = lookupSnap.data()?['eposta'] as String?;
        if (emailFromLookup == null || emailFromLookup.trim().isEmpty) {
          return 'Bu kullanıcı adına bağlı e-posta bilgisi bulunamadı.';
        }
        resolvedEmail = emailFromLookup.trim();
      }

      final UserCredential kimlik = await _auth.signInWithEmailAndPassword(
        email: resolvedEmail,
        password: password,
      );
      if (kimlik.user == null) {
        return 'Kullanıcı oturumu açılamadı.';
      }
      await loadAllUserData();
      return null;
    } on FirebaseAuthException catch (e) {
      return _turkceAuthHatasi(e.code);
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        return 'Kullanıcı adı sorgulanamadı. Firestore okuma izinlerini kontrol ediniz.';
      }
      debugPrint('Giriş Firestore hatası: $e');
      return 'Giriş sırasında veritabanı hatası oluştu.';
    } catch (e) {
      debugPrint('Giriş hatası: $e');
      return 'Giriş sırasında beklenmeyen bir hata oluştu.';
    }
  }

  static Future<String?> register({
    required String name,
    required String username,
    required String email,
    required String phone,
    required String password,
  }) async {
    final String trimmedUsername = username.trim();
    final String normalizedUsername = _normalizeUsername(trimmedUsername);
    if (!isFirebaseActive) {
      AppStateData.currentUserName = name;
      AppStateData.currentUsername = trimmedUsername;
      AppStateData.currentUserEmail = email;
      AppStateData.isOnboardingCompleted = false;
      AppStateData.userProfile = null;
      return null;
    }

    try {
      final DocumentSnapshot<Map<String, dynamic>> existing =
          await _getUsernameLookupDoc(normalizedUsername);
      if (existing.exists) {
        return 'Bu kullanıcı adı zaten kullanılıyor.';
      }

      final UserCredential kimlik = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final User? kullanici = kimlik.user;
      if (kullanici == null) {
        return 'Kayıt işlemi tamamlanamadı.';
      }

      AppStateData.currentUserName = name;
      AppStateData.currentUsername = trimmedUsername;
      AppStateData.currentUserEmail = email;
      AppStateData.isOnboardingCompleted = false;
      AppStateData.userProfile = null;

      // 10. Hafta PDF 3.3.8: doc(id).set({...}) ile kullanıcı profil dokümanı ve kullanıcı adı indeksi oluşturma
      await _userDoc(kullanici.uid).set({
        'adSoyad': name,
        'kullaniciAdi': trimmedUsername,
        'kullaniciAdiKucuk': normalizedUsername,
        'eposta': email,
        'telefon': phone,
        'bolgeler': List<String>.from(AppStateData.targetRegions),
        'gunlukKaloriHedefi': AppStateData.dailyCalorieGoal,
        'gunlukSuHedefi': AppStateData.dailyWaterGoal,
        'suSayaci': Map<String, int>.from(AppStateData.waterGlassesByDay),
        'kurulumTamamlandi': false,
        'olusturulmaTarihi': DateTime.now().millisecondsSinceEpoch,
      });

      await _db.collection('kullanici_adlari').doc(normalizedUsername).set({
        'eposta': email,
        'uid': kullanici.uid,
        'kullaniciAdi': trimmedUsername,
      });

      await _seedCatalogForNewUser(kullanici.uid);
      return null;
    } on FirebaseAuthException catch (e) {
      return _turkceAuthHatasi(e.code);
    } on FirebaseException catch (e) {
      debugPrint('Kayıt Firestore hatası: $e');
      return 'Kayıt sırasında veritabanı hatası oluştu.';
    } catch (e) {
      debugPrint('Kayıt hatası: $e');
      return 'Kayıt sırasında beklenmeyen bir hata oluştu.';
    }
  }

  static Future<String?> resetPassword({required String email}) async {
    if (!isFirebaseActive) {
      return null;
    }

    try {
      await _auth.sendPasswordResetEmail(email: email);
      return null;
    } on FirebaseAuthException catch (e) {
      return _turkceAuthHatasi(e.code);
    } catch (e) {
      debugPrint('Şifre sıfırlama hatası: $e');
      return 'Şifre sıfırlama e-postası gönderilemedi.';
    }
  }

  static Future<String?> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (!isFirebaseActive) {
      if (currentPassword.isEmpty) {
        return 'Lütfen mevcut şifrenizi giriniz.';
      }
      return null;
    }

    try {
      final User? user = _auth.currentUser;
      if (user == null || user.email == null) {
        return 'Aktif oturum bulunamadı.';
      }
      final AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Mevcut şifreniz hatalı.';
      }
      return _turkceAuthHatasi(e.code);
    } catch (e) {
      debugPrint('Şifre güncelleme hatası: $e');
      return 'Şifre güncellenemedi.';
    }
  }

  static Future<void> signOut() async {
    AppStateData.userProfile = null;
    AppStateData.isOnboardingCompleted = true;
    if (!isFirebaseActive) return;

    AppStateData.currentUsername = '';
    AppStateData.bodyMeasurements.clear();
    AppStateData.assignedExercises.clear();
    AppStateData.dietMeals.clear();
    try {
      await _auth.signOut();
    } catch (e) {
      debugPrint('Çıkış hatası: $e');
    }
  }

  static String _turkceAuthHatasi(String code) {
    if (code == 'user-not-found') {
      return 'Bu kullanıcı adına kayıtlı kullanıcı bulunamadı.';
    } else if (code == 'wrong-password' || code == 'invalid-credential') {
      return 'Kullanıcı adı veya şifre hatalı.';
    } else if (code == 'email-already-in-use') {
      return 'Bu e-posta adresi zaten kullanımda.';
    } else if (code == 'weak-password') {
      return 'Şifre en az 6 karakter olmalıdır.';
    } else if (code == 'invalid-email') {
      return 'Geçerli bir e-posta adresi giriniz.';
    } else if (code == 'requires-recent-login') {
      return 'Güvenlik gereği yeniden giriş yapmanız gerekiyor.';
    }
    return 'Kimlik doğrulama hatası ($code).';
  }

  // ===========================================================================
  // 3. VERİ YÜKLEME VE İLK KURULUM (10. Hafta PDF 3.3.1, 3.3.2, 3.3.3)
  // ===========================================================================
  static Future<void> loadAllUserData() async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;

    try {
      final userRef = _userDoc(uid);

      // Profil ve ayar dokümanını okuma (DocumentSnapshot)
      final DocumentSnapshot<Map<String, dynamic>> profileSnap =
          await userRef.get();
      final Map<String, dynamic>? profileData = profileSnap.data();

      if (profileData != null) {
        final String? name = profileData['adSoyad'] as String?;
        final String? username = profileData['kullaniciAdi'] as String?;
        final String? email = profileData['eposta'] as String?;
        if (name != null && name.isNotEmpty) {
          AppStateData.currentUserName = name;
        }
        if (username != null && username.isNotEmpty) {
          AppStateData.currentUsername = username;
          final String norm = _normalizeUsername(username);
          if (profileData['kullaniciAdiKucuk'] != norm) {
            await userRef.set(
              {'kullaniciAdiKucuk': norm},
              SetOptions(merge: true),
            );
          }
          if (email != null && email.isNotEmpty && norm.isNotEmpty) {
            try {
              final lookupRef = _db.collection('kullanici_adlari').doc(norm);
              final lookupSnap = await lookupRef.get();
              if (!lookupSnap.exists) {
                await lookupRef.set({
                  'eposta': email,
                  'uid': uid,
                  'kullaniciAdi': username,
                });
              }
            } catch (e) {
              debugPrint('Kullanıcı adı indeksi güncellenemedi: $e');
            }
          }
        }
        if (email != null && email.isNotEmpty) {
          AppStateData.currentUserEmail = email;
        }

        final List<dynamic>? bolgeler = profileData['bolgeler'] as List<dynamic>?;
        if (bolgeler != null && bolgeler.isNotEmpty) {
          AppStateData.targetRegions
            ..clear()
            ..addAll(bolgeler.map((e) => e.toString()));
        }

        final int? kaloriHedefi =
            (profileData['gunlukKaloriHedefi'] as num?)?.toInt();
        if (kaloriHedefi != null && kaloriHedefi > 0) {
          AppStateData.dailyCalorieGoal = kaloriHedefi;
        }

        final int? suHedefi = (profileData['gunlukSuHedefi'] as num?)?.toInt();
        if (suHedefi != null && suHedefi > 0) {
          AppStateData.dailyWaterGoal = suHedefi;
        }

        final Map<String, dynamic>? suMap =
            profileData['suSayaci'] as Map<String, dynamic>?;
        if (suMap != null) {
          suMap.forEach((key, value) {
            if (value is num) {
              AppStateData.waterGlassesByDay[key] = value.toInt();
            }
          });
        }

        AppStateData.isOnboardingCompleted =
            (profileData['kurulumTamamlandi'] as bool?) ?? true;

        final Map<String, dynamic>? profilMap =
            profileData['profil'] as Map<String, dynamic>?;
        if (profilMap != null) {
          AppStateData.userProfile = UserFitnessProfile.fromMap(profilMap);
        } else {
          AppStateData.userProfile = null;
        }

        final Map<String, dynamic>? odakMap =
            profileData['gunOdaklari'] as Map<String, dynamic>?;
        if (odakMap != null) {
          odakMap.forEach((key, value) {
            AppStateData.dayFocusMap[key] = value.toString();
          });
        }
      }

      // Hareket Havuzu (QuerySnapshot)
      final QuerySnapshot<Map<String, dynamic>> catalogSnap =
          await userRef.collection('hareket_havuzu').get();
      if (catalogSnap.docs.isNotEmpty) {
        AppStateData.catalogExercises
          ..clear()
          ..addAll(
            catalogSnap.docs.map(
              (doc) => CatalogExercise.fromMap(doc.data(), docId: doc.id),
            ),
          );
      }

      // Haftalık / Günlük Antrenman Programı
      final QuerySnapshot<Map<String, dynamic>> assignedSnap =
          await userRef.collection('haftalik_program').get();
      if (AppStateData.isOnboardingCompleted || assignedSnap.docs.isNotEmpty) {
        AppStateData.assignedExercises
          ..clear()
          ..addAll(
            assignedSnap.docs.map(
              (doc) => AssignedExercise.fromMap(doc.data(), docId: doc.id),
            ),
          );
      }

      // Vücut Ölçümleri (10. Hafta PDF 3.3.3: orderBy ile sıralama)
      final QuerySnapshot<Map<String, dynamic>> measSnap = await userRef
          .collection('vucut_olcumleri')
          .orderBy('createdAtMs')
          .get();
      if (AppStateData.isOnboardingCompleted || measSnap.docs.isNotEmpty) {
        AppStateData.bodyMeasurements
          ..clear()
          ..addAll(
            measSnap.docs.map(
              (doc) => BodyMeasurement.fromMap(doc.data(), docId: doc.id),
            ),
          );
      }

      // Diyet Öğünleri
      final QuerySnapshot<Map<String, dynamic>> dietSnap = await userRef
          .collection('diyet_ogunleri')
          .orderBy('createdAtMs')
          .get();
      if (AppStateData.isOnboardingCompleted || dietSnap.docs.isNotEmpty) {
        AppStateData.dietMeals
          ..clear()
          ..addAll(
            dietSnap.docs.map(
              (doc) => DietMeal.fromMap(doc.data(), docId: doc.id),
            ),
          );
      }
    } catch (e) {
      debugPrint('Kullanıcı verileri Firestore\'dan okunurken hata: $e');
    }
  }

  static Future<void> _seedCatalogForNewUser(String uid) async {
    try {
      final userRef = _userDoc(uid);
      AppStateData.catalogExercises
        ..clear()
        ..addAll(AppStateData.defaultCatalogCopy());

      final WriteBatch batch = _db.batch();
      for (final CatalogExercise ex in AppStateData.catalogExercises) {
        batch.set(userRef.collection('hareket_havuzu').doc(ex.id), ex.toMap());
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Hareket havuzu başlangıç verileri yazılırken hata: $e');
    }
  }

  static Future<void> _clearSubcollection(
    DocumentReference<Map<String, dynamic>> userRef,
    String subcollection,
  ) async {
    final QuerySnapshot<Map<String, dynamic>> existing =
        await userRef.collection(subcollection).get();
    if (existing.docs.isEmpty) return;

    final WriteBatch batch = _db.batch();
    for (final doc in existing.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  /// Kişisel Program Kurulumu ekranında üretilen programı yerel state ve Firestore'a yazar.
  static Future<void> applyGeneratedPlan(
    GeneratedPlanResult plan, {
    bool replaceMeasurements = true,
  }) async {
    AppStateData.userProfile = plan.profile;
    AppStateData.isOnboardingCompleted = true;
    AppStateData.dailyCalorieGoal = plan.dailyCalorieGoal;
    AppStateData.dailyWaterGoal = plan.dailyWaterGoal;

    plan.dayFocusMap.forEach((day, focus) {
      AppStateData.dayFocusMap[day] = focus;
    });

    for (final String day in AppStateData.weekDays) {
      AppStateData.waterGlassesByDay[day] = 0;
    }

    AppStateData.assignedExercises
      ..clear()
      ..addAll(plan.assignedExercises);

    AppStateData.dietMeals
      ..clear()
      ..addAll(plan.dietMeals);

    final bool shouldReplace =
        replaceMeasurements || AppStateData.bodyMeasurements.isEmpty;
    late final BodyMeasurement measurementToSave;
    if (shouldReplace) {
      measurementToSave = plan.initialMeasurement;
      AppStateData.bodyMeasurements
        ..clear()
        ..add(measurementToSave);
    } else {
      final String nextLabel =
          BodyMeasurement.nextDateLabel(AppStateData.bodyMeasurements);
      final bool needsRelabel =
          BodyMeasurement.isInitialLabel(plan.initialMeasurement.dateLabel) ||
              plan.initialMeasurement.dateLabel.trim().isEmpty;
      measurementToSave = BodyMeasurement(
        id: 'm_${DateTime.now().millisecondsSinceEpoch}',
        dateLabel: needsRelabel ? nextLabel : plan.initialMeasurement.dateLabel,
        weight: plan.initialMeasurement.weight,
        fatRatio: plan.initialMeasurement.fatRatio,
        armCircumference: plan.initialMeasurement.armCircumference,
        waistCircumference: plan.initialMeasurement.waistCircumference,
      );
      AppStateData.bodyMeasurements.add(measurementToSave);
    }

    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;

    try {
      final userRef = _userDoc(uid);
      await userRef.set(
        {
          'profil': plan.profile.toMap(),
          'gunlukKaloriHedefi': plan.dailyCalorieGoal,
          'gunlukSuHedefi': plan.dailyWaterGoal,
          'gunOdaklari': AppStateData.dayFocusMap,
          'suSayaci': AppStateData.waterGlassesByDay,
          'bolgeler': List<String>.from(AppStateData.targetRegions),
          'kurulumTamamlandi': true,
        },
        SetOptions(merge: true),
      );

      await _clearSubcollection(userRef, 'haftalik_program');
      await _clearSubcollection(userRef, 'diyet_ogunleri');
      if (replaceMeasurements) {
        await _clearSubcollection(userRef, 'vucut_olcumleri');
      }

      final WriteBatch batch = _db.batch();
      for (final AssignedExercise item in plan.assignedExercises) {
        batch.set(
          userRef.collection('haftalik_program').doc(item.id),
          item.toMap(),
        );
      }
      for (final DietMeal meal in plan.dietMeals) {
        batch.set(
          userRef.collection('diyet_ogunleri').doc(meal.id),
          meal.toMap(),
        );
      }
      batch.set(
        userRef.collection('vucut_olcumleri').doc(measurementToSave.id),
        measurementToSave.toMap(),
      );
      await batch.commit();
    } catch (e) {
      debugPrint('Oluşturulan plan Firestore\'a yazılırken hata: $e');
    }
  }

  /// "Kendim Sıfırdan Oluşturacağım" seçildiğinde kullanıcının kendi listelerini boş başlatır.
  static Future<void> applyEmptyPlan({UserFitnessProfile? profile}) async {
    AppStateData.isOnboardingCompleted = true;
    AppStateData.userProfile = profile;
    AppStateData.dailyCalorieGoal =
        profile != null ? ProgramGeneratorService.calculateDailyCalories(profile) : 2000;
    AppStateData.dailyWaterGoal =
        profile != null ? ProgramGeneratorService.calculateDailyWaterGlasses(profile.weightKg) : 8;

    for (final String day in AppStateData.weekDays) {
      AppStateData.dayFocusMap[day] = 'Antrenman / Dinlenme';
      AppStateData.waterGlassesByDay[day] = 0;
    }

    AppStateData.assignedExercises.clear();
    AppStateData.dietMeals.clear();
    AppStateData.bodyMeasurements.clear();

    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;

    try {
      final userRef = _userDoc(uid);
      await userRef.set(
        {
          if (profile != null) 'profil': profile.toMap(),
          'gunlukKaloriHedefi': AppStateData.dailyCalorieGoal,
          'gunlukSuHedefi': AppStateData.dailyWaterGoal,
          'gunOdaklari': AppStateData.dayFocusMap,
          'suSayaci': AppStateData.waterGlassesByDay,
          'bolgeler': List<String>.from(AppStateData.targetRegions),
          'kurulumTamamlandi': true,
        },
        SetOptions(merge: true),
      );

      await _clearSubcollection(userRef, 'haftalik_program');
      await _clearSubcollection(userRef, 'diyet_ogunleri');
      await _clearSubcollection(userRef, 'vucut_olcumleri');
    } catch (e) {
      debugPrint('Boş plan Firestore\'a yazılırken hata: $e');
    }
  }

  // ===========================================================================
  // 4. HAREKET HAVUZU VE BÖLGELER (Ekle / Güncelle / Sil)
  // ===========================================================================
  static Future<void> saveTargetRegions(List<String> regions) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid).set(
        {'bolgeler': regions},
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Bölgeler kaydedilemedi: $e');
    }
  }

  static Future<void> addCatalogExercise(CatalogExercise exercise) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('hareket_havuzu')
          .doc(exercise.id)
          .set(exercise.toMap());
    } catch (e) {
      debugPrint('Katalog hareketi eklenemedi: $e');
    }
  }

  static Future<void> updateCatalogExercise(CatalogExercise exercise) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('hareket_havuzu')
          .doc(exercise.id)
          .update(exercise.toMap());
    } catch (e) {
      debugPrint('Katalog hareketi güncellenemedi: $e');
    }
  }

  static Future<void> deleteCatalogExercise(String exerciseId) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      final userRef = _userDoc(uid);
      await userRef.collection('hareket_havuzu').doc(exerciseId).delete();

      // 10. Hafta PDF 3.3.4: where() ile bağlı program kayıtlarını bulup silme
      final QuerySnapshot<Map<String, dynamic>> linked = await userRef
          .collection('haftalik_program')
          .where('exercise.id', isEqualTo: exerciseId)
          .get();
      for (final doc in linked.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      debugPrint('Katalog hareketi silinemedi: $e');
    }
  }

  // ===========================================================================
  // 5. HAFTALIK VE GÜNLÜK ANTRENMAN PROGRAMI
  // ===========================================================================
  static Stream<QuerySnapshot<Map<String, dynamic>>>? assignedExercisesStream(
    String day,
  ) {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return null;
    return _userDoc(uid)
        .collection('haftalik_program')
        .where('day', isEqualTo: day)
        .snapshots();
  }

  static Future<void> addAssignedExercise(AssignedExercise item) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('haftalik_program')
          .doc(item.id)
          .set(item.toMap());
    } catch (e) {
      debugPrint('Program hareketi eklenemedi: $e');
    }
  }

  static Future<void> updateAssignedExercise(AssignedExercise item) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('haftalik_program')
          .doc(item.id)
          .update(item.toMap());
    } catch (e) {
      debugPrint('Program hareketi güncellenemedi: $e');
    }
  }

  static Future<void> deleteAssignedExercise(String itemId) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('haftalik_program')
          .doc(itemId)
          .delete();
    } catch (e) {
      debugPrint('Program hareketi silinemedi: $e');
    }
  }

  // ===========================================================================
  // 6. VÜCUT ÖLÇÜMLERİ
  // ===========================================================================
  static Stream<QuerySnapshot<Map<String, dynamic>>>? measurementsStream() {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return null;
    return _userDoc(uid)
        .collection('vucut_olcumleri')
        .orderBy('createdAtMs')
        .snapshots();
  }

  static Future<void> addBodyMeasurement(BodyMeasurement measurement) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('vucut_olcumleri')
          .doc(measurement.id)
          .set(measurement.toMap());
    } catch (e) {
      debugPrint('Vücut ölçümü eklenemedi: $e');
    }
  }

  static Future<void> deleteBodyMeasurement(String measurementId) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('vucut_olcumleri')
          .doc(measurementId)
          .delete();
    } catch (e) {
      debugPrint('Vücut ölçümü silinemedi: $e');
    }
  }

  // ===========================================================================
  // 7. DİYET TAKİBİ (10. Hafta PDF 3.3.7: StreamBuilder için snapshots() dahil)
  // ===========================================================================
  static Stream<QuerySnapshot<Map<String, dynamic>>>? dietMealsStream(
    String day,
  ) {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return null;
    return _userDoc(uid)
        .collection('diyet_ogunleri')
        .where('day', isEqualTo: day)
        .snapshots();
  }

  static Future<void> addDietMeal(DietMeal meal) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('diyet_ogunleri')
          .doc(meal.id)
          .set(meal.toMap());
    } catch (e) {
      debugPrint('Öğün eklenemedi: $e');
    }
  }

  static Future<void> updateDietMeal(DietMeal meal) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid)
          .collection('diyet_ogunleri')
          .doc(meal.id)
          .update(meal.toMap());
    } catch (e) {
      debugPrint('Öğün güncellenemedi: $e');
    }
  }

  static Future<void> deleteDietMeal(String mealId) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid).collection('diyet_ogunleri').doc(mealId).delete();
    } catch (e) {
      debugPrint('Öğün silinemedi: $e');
    }
  }

  static Future<void> updateDietGoals({
    required int dailyCalorieGoal,
    required int dailyWaterGoal,
    required Map<String, int> waterGlassesByDay,
  }) async {
    final String? uid = currentUid;
    if (!isFirebaseActive || uid == null) return;
    try {
      await _userDoc(uid).set(
        {
          'gunlukKaloriHedefi': dailyCalorieGoal,
          'gunlukSuHedefi': dailyWaterGoal,
          'suSayaci': waterGlassesByDay,
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('Diyet hedefleri güncellenemedi: $e');
    }
  }
}
