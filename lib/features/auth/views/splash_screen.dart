import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/api_client.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    Future.wait([
      AuthState.restore(),
      Future.delayed(const Duration(milliseconds: 3000)),
    ]).then((_) => _navigate());
  }

  void _navigate() {
    if (!mounted) return;

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));

    final role = AuthState.role;

    // Use route names to avoid importing screens directly
    String routeName;
    if (role == 'DONOR') routeName = '/donor';
    else if (role == 'HOSPITAL') routeName = '/hospital';
    else if (role == 'BLOODBANK') routeName = '/bloodbank';
    else if (role == 'ADMIN') routeName = '/admin';
    else routeName = '/login';

    Navigator.of(context).pushReplacementNamed(routeName);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: FadeTransition(
        opacity: _fade,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Icon(Icons.water_drop_rounded,
                  size: 56, color: Colors.white),
            ),
            const SizedBox(height: 24),
            Text('LifeTap', style: GoogleFonts.inter(
              fontSize: 44,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -1.5,
            )),
            const SizedBox(height: 8),
            Text('Emergency Blood Matching', style: GoogleFonts.inter(
              fontSize: 15,
              color: Colors.white.withOpacity(0.75),
            )),
            const SizedBox(height: 60),
            SizedBox(
              width: 28, height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white.withOpacity(0.6),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
