import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../models/user_fitness_profile.dart';
import '../services/firebase_service.dart';
import 'onboarding_screen.dart';

class AccountTab extends StatefulWidget {
  final String userName;
  final String userEmail;

  const AccountTab({
    super.key,
    required this.userName,
    required this.userEmail,
  });

  @override
  State<AccountTab> createState() => _AccountTabState();
}

class _AccountTabState extends State<AccountTab> {
  // Kullanıcı profil detaylarının (kullanıcı adı, e-posta, profil özeti) açılıp kapanması
  bool _showProfileDetails = false;

  void _showChangePasswordDialog() {
    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        Widget iptalButonu = TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('İptal'),
        );

        Widget guncelleButonu = ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
          ),
          onPressed: () async {
            final String currentPass = currentPassController.text.trim();
            final String newPass = newPassController.text.trim();
            final String confirmPass = confirmPassController.text.trim();

            String? validationError;
            if (currentPass.isEmpty) {
              validationError = 'Lütfen mevcut şifrenizi giriniz.';
            } else if (newPass.length < 6) {
              validationError = 'Yeni şifre en az 6 karakter olmalıdır.';
            } else if (newPass != confirmPass) {
              validationError = 'Yeni şifreler birbiriyle eşleşmiyor.';
            } else if (newPass == currentPass) {
              validationError = 'Yeni şifre mevcut şifreden farklı olmalıdır.';
            }

            if (validationError != null) {
              final hataSnackBar = SnackBar(
                duration: const Duration(seconds: 3),
                content: Text(validationError),
                backgroundColor: AppColors.error,
                action: SnackBarAction(
                  textColor: Colors.white,
                  label: 'TAMAM',
                  onPressed: () {},
                ),
              );
              ScaffoldMessenger.of(context).showSnackBar(hataSnackBar);
              return;
            }

            final String? error = await FirebaseService.updatePassword(
              currentPassword: currentPass,
              newPassword: newPass,
            );
            if (!dialogContext.mounted) return;
            Navigator.pop(dialogContext);
            if (!mounted) return;

            final snackBar = SnackBar(
              duration: const Duration(seconds: 3),
              content: Text(error ?? 'Şifreniz başarıyla güncellendi.'),
              backgroundColor: error != null ? AppColors.error : AppColors.success,
              action: SnackBarAction(
                textColor: Colors.white,
                label: 'TAMAM',
                onPressed: () {},
              ),
            );
            ScaffoldMessenger.of(context).showSnackBar(snackBar);
          },
          child: const Text('Güncelle'),
        );

        AlertDialog alert = AlertDialog(
          title: const Text(
            'Şifre Değiştir',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPassController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Mevcut Şifre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Yeni Şifre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Yeni Şifre Tekrar',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [iptalButonu, guncelleButonu],
        );

        return alert;
      },
    );
  }

  Future<void> _logout() async {
    await FirebaseService.signOut();
    if (!mounted) return;
    // 10. Hafta PDF Syf 6: Navigator ile giriş ekranına dönüş
    Navigator.pushNamedAndRemoveUntil(context, '/auth', (route) => false);
  }

  // 5. Hafta PDF Syf 56 (Uygulama-33): Yardımcı fonksiyon ile ListTile oluşturma
  Widget _menuListTileOlustur(
    IconData ikon,
    String baslik,
    Color renk,
    Function tiklama, {
    bool okGoster = false,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(ikon, color: renk),
        title: Text(
          baslik,
          style: TextStyle(
            color: renk,
            fontWeight: okGoster ? FontWeight.normal : FontWeight.w600,
          ),
        ),
        trailing: okGoster ? const Icon(Icons.chevron_right) : null,
        onTap: () {
          tiklama();
        },
      ),
    );
  }

  // 1. Hafta PDF: Spread (...) yerine liste metotları ile profil detaylarını oluşturma
  List<Widget> _profilIceriginiOlustur() {
    List<Widget> icerik = [
      CircleAvatar(
        radius: 40,
        backgroundColor: AppColors.background,
        backgroundImage: const AssetImage('images/avatar.png'),
        child: ClipOval(
          child: Image.asset(
            'images/avatar.png',
            width: 72,
            height: 72,
            fit: BoxFit.cover,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        widget.userName,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
    ];

    if (_showProfileDetails) {
      icerik.add(const SizedBox(height: 6));
      if (AppStateData.currentUsername.isNotEmpty) {
        icerik.add(
          Text(
            '@${AppStateData.currentUsername}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
        icerik.add(const SizedBox(height: 2));
      }
      icerik.add(
        Text(
          widget.userEmail,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      );
      icerik.add(const SizedBox(height: 4));
      final UserFitnessProfile? profile = AppStateData.userProfile;
      if (profile != null) {
        icerik.add(
          Text(
            '${profile.summaryText}\nVKİ: ${profile.bmi.toStringAsFixed(1)} (${profile.bmiCategory})',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.primary,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }
    }

    return icerik;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          // Profil Kartı (5. Hafta PDF: Card, InkWell, ClipOval; 4. Hafta PDF: CircleAvatar, Image.asset)
          Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                setState(() {
                  _showProfileDetails = !_showProfileDetails;
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: _profilIceriginiOlustur(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              leading: Icon(
                FirebaseService.isFirebaseActive
                    ? Icons.cloud_done_outlined
                    : Icons.storage_outlined,
                color: FirebaseService.isFirebaseActive
                    ? AppColors.success
                    : AppColors.primary,
              ),
              title: const Text(
                'Veritabanı Durumu',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                FirebaseService.statusLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          _menuListTileOlustur(
            Icons.edit_calendar_outlined,
            'Programı Yeniden Oluştur',
            AppColors.primary,
            () async {
              final bool? updated = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      const OnboardingScreen(isReconfigure: true),
                ),
              );
              if (updated == true && mounted) {
                setState(() {});
              }
            },
            okGoster: true,
          ),
          const SizedBox(height: 8),

          _menuListTileOlustur(
            Icons.lock_outline,
            'Şifre Değiştir',
            AppColors.textPrimary,
            _showChangePasswordDialog,
            okGoster: true,
          ),
          const SizedBox(height: 8),

          _menuListTileOlustur(
            Icons.logout,
            'Çıkış Yap',
            AppColors.error,
            _logout,
          ),
        ],
      ),
    );
  }
}
