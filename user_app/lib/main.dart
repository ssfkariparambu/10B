import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'services/firebase_options.dart';
import 'services/app_data_service.dart';
import 'theme/app_theme.dart';
import 'screens/auth/welcome_screen.dart';
import 'screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (FirebaseAuth.instance.currentUser != null) {
    await AppDataService.instance.loadCurrentUser();
  }
  runApp(const ReunionUserApp());
}

class ReunionUserApp extends StatelessWidget {
  const ReunionUserApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        final theme = ThemeController.instance;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: '10B',
          theme: ThemeData(
            useMaterial3: true,
            brightness: theme.isDark ? Brightness.dark : Brightness.light,
            colorSchemeSeed: theme.primary,
          ),
          home: FirebaseAuth.instance.currentUser != null
              ? const MainShell()
              : const WelcomeScreen(),
        );
      },
    );
  }
}
