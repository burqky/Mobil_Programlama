import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'services/exercise_database_service.dart';
import 'services/firebase_service.dart';
import 'screens/splash_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/catalog_screen.dart';
import 'screens/onboarding_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ExerciseDatabaseService.loadExercises();
  await FirebaseService.initialize();
  runApp(const SporUygulamasiApp());
}

class SporUygulamasiApp extends StatelessWidget {
  const SporUygulamasiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spor Takip',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: '/',
      routes: {
        '/': (context) => const SplashScreen(),
        '/auth': (context) => const AuthScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/home': (context) => const MainNavigationScreen(),
        '/catalog': (context) => const CatalogScreen(),
      },
    );
  }
}
