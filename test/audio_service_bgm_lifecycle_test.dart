import 'dart:async';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:block_streak/services/audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAudioplayersPlatform extends AudioplayersPlatformInterface {
  final Map<String, StreamController<AudioEvent>> _controllers = {};

  @override
  Future<void> create(String playerId) async {
    _controllers.putIfAbsent(
      playerId,
      () => StreamController<AudioEvent>.broadcast(),
    );
  }

  @override
  Future<void> dispose(String playerId) async {
    await _controllers[playerId]?.close();
    _controllers.remove(playerId);
  }

  @override
  Future<void> pause(String playerId) async {}

  @override
  Future<void> stop(String playerId) async {}

  @override
  Future<void> resume(String playerId) async {}

  @override
  Future<void> release(String playerId) async {}

  @override
  Future<void> seek(String playerId, Duration position) async {}

  @override
  Future<void> setBalance(String playerId, double balance) async {}

  @override
  Future<void> setVolume(String playerId, double volume) async {}

  @override
  Future<void> setReleaseMode(String playerId, ReleaseMode releaseMode) async {}

  @override
  Future<void> setPlaybackRate(String playerId, double playbackRate) async {}

  @override
  Future<void> setSourceUrl(
    String playerId,
    String url, {
    bool? isLocal,
    String? mimeType,
  }) async {
    final controller = _controllers.putIfAbsent(
      playerId,
      () => StreamController<AudioEvent>.broadcast(),
    );
    // Emitting prepared completes AudioPlayer._completePrepared
    scheduleMicrotask(() {
      if (!controller.isClosed) {
        controller.add(
          const AudioEvent(
            eventType: AudioEventType.prepared,
            isPrepared: true,
          ),
        );
      }
    });
  }

  @override
  Future<void> setSourceBytes(
    String playerId,
    Uint8List bytes, {
    String? mimeType,
  }) async {
    final controller = _controllers.putIfAbsent(
      playerId,
      () => StreamController<AudioEvent>.broadcast(),
    );
    scheduleMicrotask(() {
      if (!controller.isClosed) {
        controller.add(
          const AudioEvent(
            eventType: AudioEventType.prepared,
            isPrepared: true,
          ),
        );
      }
    });
  }

  @override
  Future<void> setAudioContext(
    String playerId,
    AudioContext audioContext,
  ) async {}

  @override
  Future<void> setPlayerMode(String playerId, PlayerMode playerMode) async {}

  @override
  Future<int?> getDuration(String playerId) async => 78050;

  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;

  @override
  Future<void> emitLog(String playerId, String message) async {}

  @override
  Future<void> emitError(String playerId, String code, String message) async {}

  @override
  Stream<AudioEvent> getEventStream(String playerId) {
    return _controllers.putIfAbsent(
      playerId,
      () => StreamController<AudioEvent>.broadcast(),
    ).stream;
  }
}

class FakeGlobalAudioplayersPlatform extends GlobalAudioplayersPlatformInterface {
  @override
  Future<void> init() async {}

  @override
  Future<void> setGlobalAudioContext(AudioContext ctx) async {}

  @override
  Future<void> emitGlobalLog(String message) async {}

  @override
  Future<void> emitGlobalError(String code, String message) async {}

  @override
  Stream<GlobalAudioEvent> getGlobalEventStream() => const Stream.empty();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeAudioplayersPlatform fakePlatform;
  late FakeGlobalAudioplayersPlatform fakeGlobalPlatform;

  setUp(() {
    fakePlatform = FakeAudioplayersPlatform();
    fakeGlobalPlatform = FakeGlobalAudioplayersPlatform();
    AudioplayersPlatformInterface.instance = fakePlatform;
    GlobalAudioplayersPlatformInterface.instance = fakeGlobalPlatform;

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async {
        if (call.method == 'getTemporaryDirectory') {
          return Directory.systemTemp.path;
        }
        return '.';
      },
    );
  });

  tearDown(() async {
    final audio = AudioService();
    await audio.stopBackgroundMusic();
  });

  test('AudioService initializes and configures audio settings cleanly', () async {
    final audio = AudioService();
    await audio.initialize(
      soundEnabled: true,
      musicEnabled: true,
      soundVolume: 0.8,
      musicVolume: 0.6,
      masterVolume: 1.0,
    );

    expect(audio.soundEnabled, isTrue);
    expect(audio.musicEnabled, isTrue);
    expect(audio.soundVolume, 0.8);
    expect(audio.musicVolume, 0.6);
  });

  test('AudioService handles BGM play, pause, resume, fadeStop without crashing', () async {
    final audio = AudioService();
    await audio.initialize(musicEnabled: true);

    await audio.playBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);
    expect(audio.isBgmPaused, isFalse);

    await audio.pauseBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);
    expect(audio.isBgmPaused, isTrue);

    await audio.resumeBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);
    expect(audio.isBgmPaused, isFalse);

    await audio.fadeStopBackgroundMusic(
      duration: const Duration(milliseconds: 20),
    );
    expect(audio.isBgmPlaying, isFalse);
    expect(audio.isBgmPaused, isFalse);

    await audio.stopBackgroundMusic();
    expect(audio.musicEnabled, isTrue);
  });

  test('playBackgroundMusic is idempotent — multiple calls do not restart or crash', () async {
    final audio = AudioService();
    await audio.initialize(musicEnabled: true);

    await audio.playBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);

    // Second and third sequential calls should be no-ops
    await audio.playBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);

    await audio.playBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);
  });

  test('playBackgroundMusic while paused auto-resumes', () async {
    final audio = AudioService();
    await audio.initialize(musicEnabled: true);

    await audio.playBackgroundMusic();
    await audio.pauseBackgroundMusic();
    expect(audio.isBgmPaused, isTrue);

    // playBackgroundMusic while paused should resume
    await audio.playBackgroundMusic();
    expect(audio.isBgmPaused, isFalse);
    expect(audio.isBgmPlaying, isTrue);
  });

  test('setMusicEnabled(false) completely stops BGM and resets state', () async {
    final audio = AudioService();
    await audio.initialize(musicEnabled: true);

    await audio.playBackgroundMusic();
    expect(audio.isBgmPlaying, isTrue);

    await audio.setMusicEnabled(false);
    expect(audio.musicEnabled, isFalse);
    expect(audio.isBgmPlaying, isFalse);
    expect(audio.isBgmPaused, isFalse);

    // Re-enabling should start playing again
    await audio.setMusicEnabled(true);
    expect(audio.musicEnabled, isTrue);
    expect(audio.isBgmPlaying, isTrue);
  });

  test('AudioService plays victory fanfare and defeat sound safely', () async {
    final audio = AudioService();
    await audio.initialize(soundEnabled: true);

    await audio.playTriumphantFanfare();
    await audio.playDefeatSound();

    audio.setSoundEnabled(false);
    expect(audio.soundEnabled, isFalse);
    // Should return early without throwing
    await audio.playTriumphantFanfare();
    await audio.playDefeatSound();
  });
}
