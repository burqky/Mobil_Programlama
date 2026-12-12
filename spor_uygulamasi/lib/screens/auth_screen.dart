import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../data/app_state_data.dart';
import '../services/firebase_service.dart';
import '../widgets/custom_text_field.dart';
import 'main_navigation_screen.dart';
import 'onboarding_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  // 0: Giriş Yap, 1: Kayıt Ol, 2: Şifre Sıfırla
  int _mode = 0;
  bool _isLoading = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  // 8. Hafta PDF Syf 2.28 & sayfa_gecis_veritabani/giris.dart: GlobalKey<FormState>
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Giriş, kayıt ve şifre sıfırlama işlemi (8. Hafta PDF Form doğrulama + 10. Hafta PDF Firebase Auth)
  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final name = _nameController.text.trim();
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();

    setState(() => _isLoading = true);
    String? authError;

    if (_mode == 0) {
      authError = await FirebaseService.signIn(
        username: username,
        password: password,
      );
    } else if (_mode == 1) {
      authError = await FirebaseService.register(
        name: name,
        username: username,
        email: email,
        phone: phone,
        password: password,
      );
    } else {
      authError = await FirebaseService.resetPassword(email: email);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (authError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authError),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_mode == 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            FirebaseService.isFirebaseActive
                ? 'Şifre sıfırlama bağlantısı e-posta adresinize gönderildi.'
                : 'Şifre sıfırlama talebi alındı, giriş yapabilirsiniz.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      setState(() => _mode = 0);
      return;
    }

    if (_mode == 1) {
      if (name.isNotEmpty) {
        AppStateData.currentUserName = name;
      }
      if (username.isNotEmpty) {
        AppStateData.currentUsername = username;
      }
      if (email.isNotEmpty) {
        AppStateData.currentUserEmail = email;
      }
    }

    if (_mode == 1 ||
        (FirebaseService.isFirebaseActive &&
            !AppStateData.isOnboardingCompleted)) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const OnboardingScreen(),
        ),
        (route) => false,
      );
      return;
    }

    // Giriş yapıldıktan sonra geri yığını temizlenir; geri tuşuyla giriş/splash ekranına dönülmez
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => MainNavigationScreen(
          userName: AppStateData.currentUserName,
          userEmail: AppStateData.currentUserEmail,
        ),
      ),
      (route) => false,
    );
  }

  // 1. Hafta PDF Syf 41 & 62: List.add() ve if-else karar yapıları ile form alanlarını oluşturma
  List<Widget> _formElemanlariniOlustur() {
    List<Widget> elemanlar = [];

    // Sadece kayıt modunda İsim Soyisim gösterilir
    if (_mode == 1) {
      elemanlar.add(
        CustomTextField(
          controller: _nameController,
          labelText: 'İsim Soyisim',
          hintText: 'Adınız ve soyadınız',
          prefixIcon: Icons.person_outline,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'İsim soyisim alanı boş bırakılamaz.';
            }
            return null;
          },
        ),
      );
      elemanlar.add(const SizedBox(height: 12));
    }

    // Giriş modunda Kullanıcı Adı veya E-posta, kayıt modunda Kullanıcı Adı gösterilir
    if (_mode == 0 || _mode == 1) {
      elemanlar.add(
        CustomTextField(
          controller: _usernameController,
          labelText: _mode == 0 ? 'Kullanıcı Adı veya E-posta' : 'Kullanıcı Adı',
          hintText: _mode == 0
              ? 'Kullanıcı adınız veya e-posta adresiniz'
              : 'Kullanıcı adınız',
          prefixIcon: Icons.alternate_email,
          validator: (value) {
            final String text = value?.trim() ?? '';
            if (text.isEmpty) {
              return _mode == 0
                  ? 'Kullanıcı adı veya e-posta boş bırakılamaz.'
                  : 'Kullanıcı adı boş bırakılamaz.';
            }
            if (_mode == 1 &&
                (text.contains(' ') ||
                    text.contains('@') ||
                    text.contains('/'))) {
              return 'Kullanıcı adı boşluk, @ veya / içeremez.';
            }
            if (_mode == 1 && text.length < 3) {
              return 'Kullanıcı adı en az 3 karakter olmalıdır.';
            }
            return null;
          },
        ),
      );
      elemanlar.add(const SizedBox(height: 12));
    }

    if (_mode == 2) {
      elemanlar.add(
        const Text(
          'Kayıtlı e-posta adresinize şifre yenileme bağlantısı gönderilir.',
          style: TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      );
      elemanlar.add(const SizedBox(height: 12));
    }

    // Kayıt ve şifre sıfırlama modlarında E-posta gösterilir
    if (_mode == 1 || _mode == 2) {
      elemanlar.add(
        CustomTextField(
          controller: _emailController,
          labelText: 'E-posta',
          hintText: 'ornek@mail.com',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: (value) {
            final String text = value?.trim() ?? '';
            if (text.isEmpty) {
              return 'E-posta alanı boş bırakılamaz.';
            }
            if (!(text.contains('@') && text.contains('.'))) {
              return 'Geçerli bir e-posta adresi giriniz.';
            }
            return null;
          },
        ),
      );
      elemanlar.add(const SizedBox(height: 12));
    }

    // Sadece kayıt modunda Telefon gösterilir
    if (_mode == 1) {
      elemanlar.add(
        CustomTextField(
          controller: _phoneController,
          labelText: 'Telefon',
          hintText: '05XX XXX XX XX',
          prefixIcon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Telefon alanı boş bırakılamaz.';
            }
            return null;
          },
        ),
      );
      elemanlar.add(const SizedBox(height: 12));
    }

    if (_mode != 2) {
      elemanlar.add(
        CustomTextField(
          controller: _passwordController,
          labelText: 'Şifre',
          hintText: 'En az 6 karakter',
          prefixIcon: Icons.lock_outline,
          obscureText: _hidePassword,
          validator: (value) {
            final String text = value?.trim() ?? '';
            if (text.isEmpty) {
              return 'Şifre alanı boş bırakılamaz.';
            }
            if (text.length < 6) {
              return 'Şifre en az 6 karakter olmalıdır.';
            }
            return null;
          },
          suffixIcon: IconButton(
            icon: Icon(
              _hidePassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
            ),
            onPressed: () {
              setState(() => _hidePassword = !_hidePassword);
            },
          ),
        ),
      );
    }

    // Sadece kayıt modunda Şifre Tekrar gösterilir
    if (_mode == 1) {
      elemanlar.add(const SizedBox(height: 12));
      elemanlar.add(
        CustomTextField(
          controller: _confirmPasswordController,
          labelText: 'Şifre Tekrar',
          hintText: 'Şifrenizi tekrar girin',
          prefixIcon: Icons.lock_outline,
          obscureText: _hideConfirmPassword,
          validator: (value) {
            final String text = value?.trim() ?? '';
            if (text.isEmpty) {
              return 'Şifre tekrar alanı boş bırakılamaz.';
            }
            if (text != _passwordController.text.trim()) {
              return 'Şifreler birbiriyle eşleşmiyor.';
            }
            return null;
          },
          suffixIcon: IconButton(
            icon: Icon(
              _hideConfirmPassword
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 20,
            ),
            onPressed: () {
              setState(
                () => _hideConfirmPassword = !_hideConfirmPassword,
              );
            },
          ),
        ),
      );
    }

    if (_mode == 0) {
      elemanlar.add(
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() {
              _formKey.currentState?.reset();
              _mode = 2;
            }),
            child: const Text(
              'Şifremi Unuttum',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
      );
    } else {
      elemanlar.add(const SizedBox(height: 16));
    }

    elemanlar.add(
      ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
        onPressed: _isLoading ? null : _submit,
        child: Text(
          _isLoading
              ? 'Lütfen bekleyin...'
              : (_mode == 0
                  ? 'Giriş Yap'
                  : (_mode == 1
                      ? 'Kayıt Ol'
                      : 'Sıfırlama Bağlantısı Gönder')),
        ),
      ),
    );

    return elemanlar;
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Spor Takip'),
        centerTitle: true,
      ),
      body: SafeArea(
        // 6. Hafta PDF Syf 2: ListView ile kaydırılabilir ekran yapısı
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: SizedBox(
                width: screenWidth > 420 ? 380 : double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Üst logo alanı (4. Hafta PDF: AspectRatio, CircleAvatar, Image.asset)
                    AspectRatio(
                      aspectRatio: 3.5,
                      child: Center(
                        child: CircleAvatar(
                          radius: 36,
                          backgroundColor: AppColors.primaryLight,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.asset(
                              'images/logo.png',
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(
                                    Icons.fitness_center,
                                    size: 36,
                                    color: AppColors.primary,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _mode == 0
                          ? 'Hoş Geldiniz'
                          : (_mode == 1 ? 'Hesap Oluştur' : 'Şifre Yenile'),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Giriş formu kartı (5. Hafta PDF: Card & 8. Hafta PDF: Form)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _formElemanlariniOlustur(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Alt geçiş bağlantısı
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _mode == 0
                              ? 'Hesabınız yok mu?'
                              : 'Zaten hesabınız var mı?',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _formKey.currentState?.reset();
                              _mode = _mode == 0 ? 1 : 0;
                            });
                          },
                          child: Text(
                            _mode == 0 ? 'Kayıt Ol' : 'Giriş Yap',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
