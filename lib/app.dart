// app.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:movie_hub/presentation/providers/theme_provider.dart';
import 'package:movie_hub/presentation/screens/splash_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp(
          title: 'Movie Hub',
          debugShowCheckedModeBanner: false,
          theme: themeProvider.lightTheme,
          darkTheme: themeProvider.darkTheme,
          themeMode: themeProvider.flutterThemeMode,

          // ✅ FIX: Always start with SplashScreen.
          //
          // Previously app.dart checked onboarding status and routed directly
          // to OnboardingScreen for first-time users — bypassing SplashScreen
          // entirely. This meant MovieProvider.initialize() was never called
          // before HomeScreen opened, causing the blank home screen on first
          // install.
          //
          // SplashScreen already handles both cases internally:
          //   • onboarding not done → routes to OnboardingScreen
          //   • onboarding done     → routes to MainNavigationScreen
          //
          // All data loading (initialize() + recommendation build) completes
          // during the splash before any navigation happens.
          home: const SplashScreen(),
        );
      },
    );
  }
}