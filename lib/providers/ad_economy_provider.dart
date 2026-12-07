import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Reactive state notifier for local AdEconomy.
/// Ensures real-time reactive updates on the dashboard and player stats screen.
class AdEconomyNotifier extends StateNotifier<AdEconomy> {
  final StorageService _storage = StorageService();
  StreamSubscription<AdEconomy>? _streamSub;
  bool _initialized = false;

  AdEconomyNotifier()
      : super(AdEconomy(lastResetDay: AdEconomy.dayKey(DateTime.now()))) {
    _init();
  }

  bool get isInitialized => _initialized;

  Future<void> _init() async {
    await _storage.initialize();
    state = _storage.loadAdEconomy();
    _initialized = true;

    _streamSub = StorageService.adEconomyStream.listen((updatedEconomy) {
      if (mounted) {
        state = updatedEconomy;
      }
    });
  }

  /// Manually force a sync with disk
  Future<void> refresh() async {
    await _storage.initialize();
    state = _storage.loadAdEconomy();
  }

  /// Update and persist economy state
  Future<void> updateEconomy(AdEconomy updated) async {
    state = updated;
    await _storage.saveAdEconomy(updated);
  }

  @override
  void dispose() {
    _streamSub?.cancel();
    super.dispose();
  }
}

/// Provider for reactive AdEconomy state
final adEconomyProvider =
    StateNotifierProvider<AdEconomyNotifier, AdEconomy>((ref) {
  return AdEconomyNotifier();
});

/// Provider for live ad-free status
final isAdFreeProvider = Provider<bool>((ref) {
  final economy = ref.watch(adEconomyProvider);
  return economy.isAdFreeNow(DateTime.now());
});

/// Provider for ad-free progress count (0 to AdConfig.adsRequiredForAdFreeDay)
final adFreeProgressProvider = Provider<int>((ref) {
  final economy = ref.watch(adEconomyProvider);
  return economy.progressTowardAdFreeDay;
});
