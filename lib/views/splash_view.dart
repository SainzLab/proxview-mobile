import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class SplashView extends StatelessWidget {
  const SplashView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.of(context);
    return Scaffold(
      backgroundColor: colors.bgMain,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RepaintBoundary(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.translate(
                      offset: const Offset(0, 2),
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
                        child: Image.asset(
                          'assets/diskominfosubang.png',
                          width: 210,
                          fit: BoxFit.contain,
                          color: Colors.black.withValues(alpha: 0.6),
                        ),
                      ),
                    ),

                    Image.asset(
                      'assets/diskominfosubang.png',
                      width: 210,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              Text(
                'MONITORING & INCIDENT RESPONSE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  color: AppTheme.statusTeal,
                  strokeWidth: 2.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}