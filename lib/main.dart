import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/views/splash_screen.dart';
import 'features/auth/views/login_screen.dart';
import 'features/donor/views/donor_home_screen.dart';
import 'features/hospital/views/hospital_dashboard_screen.dart';
import 'features/hospital/views/blood_bank_home_screen.dart';
import 'features/admin/views/admin_dashboard_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const LifeTapApp());
}

class LifeTapApp extends StatelessWidget {
  const LifeTapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LifeTap',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const SplashScreen(),
      routes: {
        '/login':     (_) => const LoginScreen(),
        '/donor':     (_) => const DonorHomeScreen(),
        '/hospital':  (_) => const HospitalDashboardScreen(),
        '/bloodbank': (_) => const BloodBankHomeScreen(),
        '/admin':     (_) => const AdminDashboardScreen(),
      },
    );
  }
}
