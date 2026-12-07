import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'providers/providers.dart';
import 'services/services.dart';
import 'utils/app_theme.dart';
import 'screens/home_screen.dart';
import 'package:upgrader/upgrader.dart';

/// Main application widget with Riverpod
class BlockStreakApp extends ConsumerStatefulWidget {
  const BlockStreakApp({super.key});

  @override
  ConsumerState<BlockStreakApp> createState() => _BlockStreakAppState();
}

class _BlockStreakAppState extends ConsumerState<BlockStreakApp>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _isLoading = true;
  late AnimationController _splashController;
  late Animation<double> _fadeIn;
  late Animation<double> _scaleUp;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _splashController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _fadeIn = CurvedAnimation(
      parent: _splashController,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    _scaleUp = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _splashController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOutBack),
      ),
    );
    _splashController.forward();
    _initializeApp();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _splashController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final audio = AudioService();
    if (state == AppLifecycleState.resumed) {
      // Only resume if BGM was playing before the app was backgrounded
      if (audio.isBgmPaused) {
        unawaited(audio.resumeBackgroundMusic());
      }
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      // Only pause if BGM is actually playing
      if (audio.isBgmPlaying && !audio.isBgmPaused) {
        unawaited(audio.pauseBackgroundMusic());
      }
    }
  }

  Future<void> _initializeApp() async {
    try {
      // Initialize services
      final storage = StorageService();
      final audio = AudioService();
      final settings = SettingsService();

      await storage.initialize();

      // Load settings
      final appSettings = storage.loadSettings();
      await settings.initialize();

      // Ads initialized in main.dart

      // Initialize audio (non-critical)
      try {
        await audio.initialize(
          soundEnabled: appSettings.soundEnabled,
          musicEnabled: appSettings.musicEnabled,
          soundVolume: appSettings.soundVolume,
          musicVolume: appSettings.musicVolume,
        );
      } catch (e) {
        debugPrint('Audio initialization failed (non-critical): $e');
      }

      // Ensure minimum splash duration for branding
      await Future.delayed(const Duration(milliseconds: 1500));

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e, stack) {
      debugPrint('App initialization failed: $e\n$stack');
      // Show error UI instead of crashing
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    // Set system UI style based on theme
    final isDark = _getEffectiveBrightness(settings.theme) == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(
      isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    );

    if (_isLoading) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: _buildSplashScreen()),
      );
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Block Streak',
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      themeMode: _getThemeMode(settings.theme),
      home: UpgradeAlert(
        showIgnore: false,
        showLater: true,
        upgrader: Upgrader(durationUntilAlertAgain: Duration.zero),
        child: const HomeScreen(),
      ),
      builder: (context, child) => child ?? const SizedBox.shrink(),
    );
  }

  /// Branded animated splash screen
  Widget _buildSplashScreen() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: AppColors.gradientSplash,
        ),
      ),
      child: Center(
        child: AnimatedBuilder(
          animation: _splashController,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeIn,
              child: ScaleTransition(
                scale: _scaleUp,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo icon with glow
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primaryLight.withValues(alpha: 0.3),
                            AppColors.primary.withValues(alpha: 0.1),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryLight.withValues(alpha: 0.3),
                            blurRadius: 40,
                            spreadRadius: 10,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/icon/bsp_icon.png',
                        width: 72,
                        height: 72,
                      ),
                    ),
                    const SizedBox(height: 28),
                    // Title
                    Text(
                      'Block Streak',
                      style: AppTypography.displayLarge.copyWith(
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: AppColors.primaryLight.withValues(alpha: 0.5),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Classic Puzzle',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.primaryLight.withValues(alpha: 0.8),
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 48),
                    // Loading indicator
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primaryLight.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  ThemeMode _getThemeMode(String theme) {
    switch (theme) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Brightness _getEffectiveBrightness(String theme) {
    if (theme == 'light') return Brightness.light;
    if (theme == 'dark') return Brightness.dark;
    // For system, return dark as default ( safer for gaming apps)
    return Brightness.dark;
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        surface: AppColors.surfaceLight,
        onSurface: AppColors.textPrimaryLight,
      ),
      scaffoldBackgroundColor: AppColors.backgroundLight,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.backgroundLight,
        foregroundColor: AppColors.textPrimaryLight,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: AppTypography.labelLarge,
        ),
      ),
      textTheme:
          GoogleFonts.outfitTextTheme(
            ThemeData(brightness: Brightness.light).textTheme,
          ).apply(
            bodyColor: AppColors.textPrimaryLight,
            displayColor: AppColors.textPrimaryLight,
          ),
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primaryLight,
        onPrimary: Colors.white,
        surface: AppColors.surfaceDark,
        onSurface: AppColors.textPrimaryDark,
      ),
      scaffoldBackgroundColor: AppColors.backgroundDark,
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor: AppColors.backgroundDark,
        foregroundColor: AppColors.textPrimaryDark,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: AppTypography.labelLarge,
        ),
      ),
      textTheme:
          GoogleFonts.outfitTextTheme(
            ThemeData(brightness: Brightness.dark).textTheme,
          ).apply(
            bodyColor: AppColors.textPrimaryDark,
            displayColor: AppColors.textPrimaryDark,
          ),
      cardTheme: CardThemeData(
        elevation: 4,
        color: AppColors.cardDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
