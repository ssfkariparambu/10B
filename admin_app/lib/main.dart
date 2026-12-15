import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'services/firebase_options.dart';
import 'services/app_data_service.dart';
import 'theme/app_theme.dart';
import 'screens/auth/admin_login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await AppDataService.instance.initOfflineAndConnectivity();
  runApp(const ReunionAdminApp());
}

class ReunionAdminApp extends StatelessWidget {
  const ReunionAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ThemeController.instance,
      builder: (context, _) {
        final theme = ThemeController.instance;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: '10B Admin',
          theme: ThemeData(
            useMaterial3: true,
            brightness: theme.isDark ? Brightness.dark : Brightness.light,
            colorSchemeSeed: theme.primary,
          ),
          home: const AdminLoginScreen(),
        );
      },
    );
  }
}
