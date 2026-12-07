import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'services/app_update_service.dart';
import 'services/block_streak_ad_manager.dart';
import 'services/effects_service.dart';
import 'services/storage_service.dart';
import 'utils/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: AppColors.backgroundDark,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: AppColors.warning, size: 48),
              const SizedBox(height: 12),
              Text(
                'Something went wrong',
                style: AppTypography.titleLarge.copyWith(color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Please restart the app.',
                style: AppTypography.bodyMedium
                    .copyWith(color: AppColors.textSecondaryDark),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  };

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await StorageService().initialize();
    final initialSettings = StorageService().loadSettings();
    EffectsService().setVibrationEnabled(initialSettings.vibrationEnabled);
  } catch (e, st) {
    developer.log('Storage init failed: $e', stackTrace: st);
  }

  // After storage: migrate local data when the installed binary version changes.
  try {
    await AppUpdateService().checkAndMigrate();
  } catch (e, st) {
    developer.log('App update migration failed (non-critical): $e',
        stackTrace: st);
  }

  try {
    await BlockStreakAdManager.instance.ensureSdkAndPreload();
  } catch (e, st) {
    developer.log('AdMob init failed (non-critical): $e', stackTrace: st);
  }

  runApp(
    const ProviderScope(
      child: BlockStreakApp(),
    ),
  );
}
