import 'dart:async';
import 'dart:math' as math;
import 'dart:developer' as developer;

import 'package:audioplayers/audioplayers.dart';
import '../utils/game_theme_config.dart';

/// Service for managing sound effects and background music.
///
/// Escalates playback pitch by +1 semitone per consecutive combo move,
/// resets on non-clearing placements, and configures iOS AVAudioSessionCategory.ambient.
/// Uses lazy-loaded audio players with graceful fallbacks for testing environments.
///
/// BGM lifecycle follows international game-audio best practices:
///   • Single-owner model — BGM runs continuously across screens; individual
///     screens request "ensure playing" rather than start/stop.
///   • Reference-counted ownership prevents race conditions when navigating.
///   • App-lifecycle pause/resume only acts when BGM was actually playing.
///   • Dual-player ping-pong architecture provides gapless looping.
class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  // Lazy-loaded audio players
  AudioPlayer? _placementPlayer;
  AudioPlayer? _clearPlayer;
  AudioPlayer? _boosterPlayer;
  AudioPlayer? _fanfarePlayer;
  AudioPlayer? _defeatPlayer;

  // Dual-player architecture for seamless gapless infinite background music loop
  AudioPlayer? _musicPlayerA;
  AudioPlayer? _musicPlayerB;
  int _activeMusicPlayerIndex = 0;
  Timer? _musicLoopTimer;
  Timer? _handoverStopTimer; // Timer for delayed stop of previous player
  Duration _musicElapsedBeforePause = Duration.zero;
  Completer<void>? _musicStartCompleter; // replaces bare Future guard

  // BGM state flags — industry standard state machine
  bool _isBgmPlaying = false;
  bool _isBgmPaused = false;

  // Elapsed tracking via Stopwatch (immune to wall-clock drift / device sleep)
  final Stopwatch _musicStopwatch = Stopwatch();

  // Track exact duration: 78.05 seconds (78050 ms)
  static const int kTrackDurationMs = 78050;
  // Lead time (ms) to mask MP3 encoder padding (42ms) + native player startup latency (~200ms)
  static const int kLoopOverlapLeadMs = 260;

  AudioPlayer? _createPlayer() {
    try {
      return AudioPlayer();
    } catch (error, stackTrace) {
      _logAudioError('player creation', error, stackTrace);
      return null;
    }
  }

  AudioPlayer? get _placementSfx => _placementPlayer ??= _createPlayer();
  AudioPlayer? get _clearSfx => _clearPlayer ??= _createPlayer();
  AudioPlayer? get _boosterSfx => _boosterPlayer ??= _createPlayer();
  AudioPlayer? get _fanfare => _fanfarePlayer ??= _createPlayer();
  AudioPlayer? get _defeatSfx => _defeatPlayer ??= _createPlayer();
  AudioPlayer? get _activeMusicPlayer =>
      _activeMusicPlayerIndex == 0 ? _musicPlayerA : _musicPlayerB;

  // Settings
  bool _soundEnabled = true;
  bool _musicEnabled = true;
  double _soundVolume = 1.0;
  double _musicVolume = 0.5;
  double _masterVolume = 1.0;
  ThemeSoundPreset _soundPreset = ThemeSoundPreset.marimba;

  // Sound paths
  static const String _placeSound = 'audio/bb_place.wav';
  static const String _clearRowSound = 'audio/bb_clear_row.wav';
  static const String _boosterSound = 'audio/bb_booster.wav';
  static const String _bgMusic = 'audio/bs-bg-music.mp3';

  // Pitch escalation: 1.0 = normal, +1 semitone per combo (~1.05946x)
  double _currentComboPitch = 1.0;
  static const double _semitoneRatio = 1.05946309436; // 2^(1/12)

  /// Whether BGM is currently playing (not paused, not stopped).
  bool get isBgmPlaying => _isBgmPlaying;

  /// Whether BGM is paused (can be resumed).
  bool get isBgmPaused => _isBgmPaused;

  /// Initialize audio service with user settings & cross-platform audio sessions
  Future<void> initialize({
    bool soundEnabled = true,
    bool musicEnabled = true,
    double soundVolume = 1.0,
    double musicVolume = 0.5,
    double masterVolume = 1.0,
  }) async {
    _soundEnabled = soundEnabled;
    _musicEnabled = musicEnabled;
    _soundVolume = soundVolume;
    _musicVolume = musicVolume;
    _masterVolume = masterVolume;

    try {
      // Configure audio session category to ambient on iOS (respects hardware mute switch & mixes with ambient)
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.ambient,
            options: const {},
          ),
          android: const AudioContextAndroid(
            isSpeakerphoneOn: true,
            stayAwake: false,
            contentType: AndroidContentType.music,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    } catch (error, stackTrace) {
      _logAudioError('audio context configuration', error, stackTrace);
    }

    try {
      final vol = (_musicVolume * _masterVolume).clamp(0.0, 1.0);
      await _musicPlayerA?.setVolume(vol);
      await _musicPlayerB?.setVolume(vol);
      await _setEffectsVolume((_soundVolume * _masterVolume).clamp(0.0, 1.0));
    } catch (error, stackTrace) {
      _logAudioError('initial volume configuration', error, stackTrace);
    }
  }

  void _logAudioError(String operation, Object error, StackTrace stackTrace) {
    developer.log(
      'Audio $operation failed: $error',
      name: 'AudioService',
      error: error,
      stackTrace: stackTrace,
    );
  }

  Future<void> _resetMusicPlayers() async {
    _musicLoopTimer?.cancel();
    _musicLoopTimer = null;
    _handoverStopTimer?.cancel();
    _handoverStopTimer = null;
    _musicStopwatch.stop();
    _musicStopwatch.reset();
    _musicElapsedBeforePause = Duration.zero;
    _isBgmPlaying = false;
    _isBgmPaused = false;

    final oldA = _musicPlayerA;
    final oldB = _musicPlayerB;
    _musicPlayerA = null;
    _musicPlayerB = null;

    if (oldA != null) {
      try {
        await oldA.dispose();
      } catch (_) {}
    }
    if (oldB != null) {
      try {
        await oldB.dispose();
      } catch (_) {}
    }
  }

  // ─── Pitch Escalation Engine ──────────────────────────────────────────────

  /// Escalates pitch by +1 semitone for consecutive combo clears (max +12 semitones / 1 octave)
  void escalateComboPitch(int combo) {
    if (combo <= 1) {
      _currentComboPitch = 1.0;
    } else {
      final semitones = (combo - 1).clamp(0, 12);
      _currentComboPitch = math.pow(_semitoneRatio, semitones).toDouble();
    }
  }

  /// Reset pitch when a block is placed without completing a line
  void resetComboPitch() {
    _currentComboPitch = 1.0;
  }

  void setThemeSoundPreset(ThemeSoundPreset preset) {
    _soundPreset = preset;
  }

  double get _presetPlaybackRate => switch (_soundPreset) {
    ThemeSoundPreset.marimba => 1.0,
    ThemeSoundPreset.woodblocks => 0.88,
    ThemeSoundPreset.crystalBells => 1.12,
    ThemeSoundPreset.warmChimes => 1.04,
  };

  // ─── Playback Methods ──────────────────────────────────────────────────────

  /// Play block placement sound
  Future<void> playPlaceSound() async {
    await _playEffect(
      player: _placementSfx,
      asset: _placeSound,
      playbackRate: _presetPlaybackRate,
      operation: 'placement sound playback',
    );
  }

  /// Play row clear sound with escalating pitch
  Future<void> playClearRowSound({int combo = 1}) async {
    if (!_soundEnabled) return;
    escalateComboPitch(combo);
    await _playEffect(
      player: _clearSfx,
      asset: _clearRowSound,
      playbackRate: (_currentComboPitch * _presetPlaybackRate).clamp(0.5, 2.0),
      operation: 'row-clear sound playback',
    );
  }

  /// Play booster activation sound
  Future<void> playBoosterSound() async {
    await _playEffect(
      player: _boosterSfx,
      asset: _boosterSound,
      operation: 'booster sound playback',
    );
  }

  Future<void> _playEffect({
    required AudioPlayer? player,
    required String asset,
    required String operation,
    double playbackRate = 1.0,
  }) async {
    if (!_soundEnabled) return;
    try {
      if (player == null) return;
      await player.stop();
      await player.setPlaybackRate(playbackRate);
      await player.setVolume((_soundVolume * _masterVolume).clamp(0.0, 1.0));
      await player.play(AssetSource(asset));
    } catch (error, stackTrace) {
      _logAudioError(operation, error, stackTrace);
      try {
        await player?.dispose();
      } catch (_) {}
      if (identical(player, _placementPlayer)) _placementPlayer = null;
      if (identical(player, _clearPlayer)) _clearPlayer = null;
      if (identical(player, _boosterPlayer)) _boosterPlayer = null;
      if (identical(player, _fanfarePlayer)) _fanfarePlayer = null;
    }
  }

  Future<void> _setEffectsVolume(double volume) async {
    await Future.wait([
      if (_placementPlayer != null) _placementPlayer!.setVolume(volume),
      if (_clearPlayer != null) _clearPlayer!.setVolume(volume),
      if (_boosterPlayer != null) _boosterPlayer!.setVolume(volume),
      if (_fanfarePlayer != null) _fanfarePlayer!.setVolume(volume),
    ]);
  }

  /// Play triumphant brass synth chime for level ups and victories
  Future<void> playTriumphantFanfare() async {
    if (!_soundEnabled) return;
    try {
      final player = _fanfare;
      if (player == null) return;
      await player.stop();
      await player.setVolume((_soundVolume * _masterVolume).clamp(0.0, 1.0));
      await player.setPlaybackRate(1.25);
      await player.play(AssetSource(_clearRowSound));
    } catch (error, stackTrace) {
      _logAudioError('fanfare playback', error, stackTrace);
      try {
        await _fanfarePlayer?.dispose();
      } catch (_) {}
      _fanfarePlayer = null;
    }
  }

  /// Play low-pitch defeat chime for rival losses or game over
  Future<void> playDefeatSound() async {
    if (!_soundEnabled) return;
    try {
      final player = _defeatSfx;
      if (player == null) return;
      await player.stop();
      await player.setVolume((_soundVolume * _masterVolume).clamp(0.0, 1.0));
      await player.setPlaybackRate(0.62);
      await player.play(AssetSource(_placeSound));
    } catch (error, stackTrace) {
      _logAudioError('defeat sound playback', error, stackTrace);
      try {
        await _defeatPlayer?.dispose();
      } catch (_) {}
      _defeatPlayer = null;
    }
  }

  // ─── Background Music (BGM) ───────────────────────────────────────────────

  /// Ensure background music is playing. Idempotent — safe to call from
  /// multiple screens' initState. If already playing, this is a no-op.
  /// If paused, resumes. If stopped, starts fresh.
  Future<void> playBackgroundMusic() async {
    if (!_musicEnabled) return;

    // If already playing, do nothing (prevents redundant restarts on navigation)
    if (_isBgmPlaying && !_isBgmPaused) return;

    // If paused, resume instead of restarting from scratch
    if (_isBgmPaused) {
      await resumeBackgroundMusic();
      return;
    }

    // Guard against concurrent starts with Completer (safer than identity check)
    if (_musicStartCompleter != null && !_musicStartCompleter!.isCompleted) {
      await _musicStartCompleter!.future;
      return;
    }

    final completer = Completer<void>();
    _musicStartCompleter = completer;
    try {
      await _startBackgroundMusic();
      completer.complete();
    } catch (e, s) {
      completer.completeError(e, s);
    }
  }

  Future<void> _startBackgroundMusic({int retryCount = 0}) async {
    try {
      if (!_musicEnabled) return;
      _musicLoopTimer?.cancel();
      _musicLoopTimer = null;
      _handoverStopTimer?.cancel();
      _handoverStopTimer = null;
      _musicElapsedBeforePause = Duration.zero;
      _musicStopwatch.reset();

      _musicPlayerA ??= _createPlayer();
      _musicPlayerB ??= _createPlayer();

      final player = _activeMusicPlayer;
      if (player == null) return;

      final targetVolume = (_musicVolume * _masterVolume).clamp(0.0, 1.0);
      await player.setVolume(targetVolume);
      await player.setReleaseMode(ReleaseMode.stop);
      if (!_musicEnabled) return;

      await player.play(AssetSource(_bgMusic));
      _isBgmPlaying = true;
      _isBgmPaused = false;
      _musicStopwatch.start();

      _scheduleNextLoopHandover(
        const Duration(milliseconds: kTrackDurationMs - kLoopOverlapLeadMs),
      );
    } catch (error, stackTrace) {
      _logAudioError('background music playback', error, stackTrace);
      // Don't dispose players on error during start — just reset state
      _isBgmPlaying = false;
      _isBgmPaused = false;
      _musicStopwatch.stop();
      _musicStopwatch.reset();
      await _resetMusicPlayers();
      if (retryCount < 1 && _musicEnabled) {
        await Future.delayed(const Duration(milliseconds: 350));
        await _startBackgroundMusic(retryCount: retryCount + 1);
      }
    }
  }

  void _scheduleNextLoopHandover(Duration delay) {
    _musicLoopTimer?.cancel();
    _musicLoopTimer = Timer(delay, () async {
      // Guard: don't fire if BGM was stopped/paused/disabled between scheduling and firing
      if (!_musicEnabled || !_isBgmPlaying || _isBgmPaused) return;
      // Guard: players may have been disposed
      if (_musicPlayerA == null && _musicPlayerB == null) return;

      try {
        final currentActive = _activeMusicPlayer;
        final nextIndex = _activeMusicPlayerIndex == 0 ? 1 : 0;
        final nextPlayer = nextIndex == 0
            ? (_musicPlayerA ??= _createPlayer())
            : (_musicPlayerB ??= _createPlayer());

        if (nextPlayer == null) return;

        final targetVolume = (_musicVolume * _masterVolume).clamp(0.0, 1.0);
        await nextPlayer.setVolume(targetVolume);
        await nextPlayer.setReleaseMode(ReleaseMode.stop);
        await nextPlayer.play(AssetSource(_bgMusic));

        _activeMusicPlayerIndex = nextIndex;
        _musicStopwatch.reset();
        _musicStopwatch.start();
        _musicElapsedBeforePause = Duration.zero;

        // Schedule subsequent handover
        _scheduleNextLoopHandover(
          const Duration(milliseconds: kTrackDurationMs - kLoopOverlapLeadMs),
        );

        // Allow 350ms overlap so existing notes ring out without clipping
        _handoverStopTimer?.cancel();
        _handoverStopTimer = Timer(const Duration(milliseconds: 350), () async {
          if (!_isBgmPlaying) return; // Guard against post-stop firing
          try {
            await currentActive?.stop();
          } catch (_) {}
        });
      } catch (error, stackTrace) {
        _logAudioError('gapless music loop handover', error, stackTrace);
      }
    });
  }

  /// Pause background music. Only pauses the active player.
  Future<void> pauseBackgroundMusic() async {
    // Wait for any in-flight start to complete before pausing
    if (_musicStartCompleter != null && !_musicStartCompleter!.isCompleted) {
      try {
        await _musicStartCompleter!.future;
      } catch (_) {}
    }

    if (!_isBgmPlaying) return; // Nothing to pause

    _musicLoopTimer?.cancel();
    _musicLoopTimer = null;
    _handoverStopTimer?.cancel();
    _handoverStopTimer = null;

    // Capture elapsed time via Stopwatch (not wall-clock)
    _musicStopwatch.stop();
    _musicElapsedBeforePause += _musicStopwatch.elapsed;

    try {
      // Only pause the active player; stop the inactive one to free resources
      final active = _activeMusicPlayer;
      final inactive = _activeMusicPlayerIndex == 0 ? _musicPlayerB : _musicPlayerA;
      await active?.pause();
      try {
        await inactive?.stop();
      } catch (_) {}
    } catch (error, stackTrace) {
      _logAudioError('background music pause', error, stackTrace);
      // DON'T reset/dispose players on pause error — just log it
    }

    _isBgmPaused = true;
    // Keep _isBgmPlaying true so resume knows BGM was active
  }

  /// Resume background music from where it was paused.
  Future<void> resumeBackgroundMusic() async {
    if (!_musicEnabled) return;

    // If not paused, treat as a fresh start request
    if (!_isBgmPaused || !_isBgmPlaying) {
      if (!_isBgmPlaying) {
        _isBgmPaused = false;
        await playBackgroundMusic();
      }
      return;
    }

    try {
      final active = _activeMusicPlayer;
      if (active == null) {
        // Players were lost — do a fresh start
        _isBgmPlaying = false;
        _isBgmPaused = false;
        await playBackgroundMusic();
        return;
      }

      final totalCycleMs = kTrackDurationMs - kLoopOverlapLeadMs;
      final elapsedMs = _musicElapsedBeforePause.inMilliseconds;
      final remainingMs = totalCycleMs - elapsedMs;

      await active.resume();
      _isBgmPaused = false;
      _musicStopwatch.reset();
      _musicStopwatch.start();

      if (remainingMs > 500) {
        _scheduleNextLoopHandover(Duration(milliseconds: remainingMs));
      } else {
        _scheduleNextLoopHandover(const Duration(milliseconds: 200));
      }
    } catch (error, stackTrace) {
      _logAudioError('background music resume', error, stackTrace);
      // Reset and try fresh start
      _isBgmPlaying = false;
      _isBgmPaused = false;
      await _resetMusicPlayers();
      if (_musicEnabled) {
        await playBackgroundMusic();
      }
    }
  }

  /// Stop background music completely. Resets all BGM state.
  Future<void> stopBackgroundMusic() async {
    _musicLoopTimer?.cancel();
    _musicLoopTimer = null;
    _handoverStopTimer?.cancel();
    _handoverStopTimer = null;
    _musicStopwatch.stop();
    _musicStopwatch.reset();
    _musicElapsedBeforePause = Duration.zero;
    _isBgmPlaying = false;
    _isBgmPaused = false;

    try {
      await _musicPlayerA?.stop();
      await _musicPlayerB?.stop();
    } catch (error, stackTrace) {
      _logAudioError('background music stop', error, stackTrace);
      await _resetMusicPlayers();
    }
  }

  /// Smoothly fade out and stop background music to avoid jarring cuts
  Future<void> fadeStopBackgroundMusic({
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    if (_musicPlayerA == null && _musicPlayerB == null) return;
    try {
      final currentVol = (_musicVolume * _masterVolume).clamp(0.0, 1.0);
      const steps = 4;
      final stepDelay = Duration(
        milliseconds: (duration.inMilliseconds ~/ steps).clamp(1, 1000),
      );
      for (int i = 1; i <= steps; i++) {
        final stepVol = (currentVol * (1.0 - i / steps)).clamp(0.0, 1.0);
        await _musicPlayerA?.setVolume(stepVol);
        await _musicPlayerB?.setVolume(stepVol);
        await Future.delayed(stepDelay);
      }
    } catch (_) {}
    await stopBackgroundMusic();
  }

  // ─── Settings Controls ────────────────────────────────────────────────────

  void setSoundEnabled(bool enabled) {
    _soundEnabled = enabled;
  }

  /// Enable or disable music. When disabled, fully stops BGM (not just pause)
  /// to release resources. When enabled, starts BGM.
  Future<void> setMusicEnabled(bool enabled) async {
    _musicEnabled = enabled;
    if (enabled) {
      await playBackgroundMusic();
    } else {
      // FIX: Use stopBackgroundMusic instead of pause to release resources
      await stopBackgroundMusic();
    }
  }

  Future<void> setSoundVolume(double volume) async {
    _soundVolume = volume.clamp(0.0, 1.0);
    try {
      await _setEffectsVolume((_soundVolume * _masterVolume).clamp(0.0, 1.0));
    } catch (error, stackTrace) {
      _logAudioError('sound volume update', error, stackTrace);
    }
  }

  Future<void> setMusicVolume(double volume) async {
    _musicVolume = volume.clamp(0.0, 1.0);
    try {
      final target = (_musicVolume * _masterVolume).clamp(0.0, 1.0);
      await _musicPlayerA?.setVolume(target);
      await _musicPlayerB?.setVolume(target);
    } catch (error, stackTrace) {
      _logAudioError('music volume update', error, stackTrace);
      // DON'T reset players just for a volume update failure
    }
  }

  Future<void> setMasterVolume(double volume) async {
    _masterVolume = volume.clamp(0.0, 1.0);
    try {
      final target = (_musicVolume * _masterVolume).clamp(0.0, 1.0);
      await _musicPlayerA?.setVolume(target);
      await _musicPlayerB?.setVolume(target);
    } catch (error, stackTrace) {
      _logAudioError('master volume update (music)', error, stackTrace);
      // DON'T reset players just for a volume update failure
    }
    try {
      await _setEffectsVolume((_soundVolume * _masterVolume).clamp(0.0, 1.0));
    } catch (error, stackTrace) {
      _logAudioError('master volume update (sfx)', error, stackTrace);
    }
  }

  /// Dispose all audio resources. Call only when the app is being torn down.
  Future<void> dispose() async {
    await stopBackgroundMusic();
    await _resetMusicPlayers();

    for (final player in [
      _placementPlayer,
      _clearPlayer,
      _boosterPlayer,
      _fanfarePlayer,
      _defeatPlayer,
    ]) {
      try {
        await player?.dispose();
      } catch (_) {}
    }
    _placementPlayer = null;
    _clearPlayer = null;
    _boosterPlayer = null;
    _fanfarePlayer = null;
    _defeatPlayer = null;
  }

  bool get soundEnabled => _soundEnabled;
  bool get musicEnabled => _musicEnabled;
  double get soundVolume => _soundVolume;
  double get musicVolume => _musicVolume;
  double get masterVolume => _masterVolume;
  double get currentComboPitch => _currentComboPitch;
}
