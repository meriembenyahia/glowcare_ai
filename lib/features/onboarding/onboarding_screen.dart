import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/localization/app_strings.dart';
import '../../core/theme/widgets/app_colors.dart';
import '../../core/theme/widgets/app_logo.dart';
import '../home/main_shell.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  Future<void> _goToHome(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_complete', true);
    } catch (_) {}
    if (!context.mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/splash_bg.png',
            fit: BoxFit.cover,
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.background.withValues(alpha: 0.7),
                  AppColors.background.withValues(alpha: 0.0),
                  AppColors.background.withValues(alpha: 0.0),
                  AppColors.background.withValues(alpha: 0.85),
                ],
                stops: const [0.0, 0.25, 0.5, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  const AppLogo(size: 100),
                  const SizedBox(height: 8),
                  Text(
                    'GlowCare AI',
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.t('Healthy Skin  ✦  Natural Beauty'),
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      letterSpacing: 1,
                      color: AppColors.darkText,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    s.t('Your personalized\nskincare & makeup companion'),
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: AppColors.darkText,
                    ),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: () => _goToHome(context),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(s.t('Get Started')),
                        const SizedBox(width: 8),
                        Icon(
                          Directionality.of(context) == TextDirection.rtl
                              ? Icons.arrow_back
                              : Icons.arrow_forward,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => _goToHome(context),
                    child: Text(
                      s.t('Skip'),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: AppColors.darkText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}