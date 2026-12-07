import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'storage_service.dart';

class ReviewPromptService {
  ReviewPromptService({StorageService? storage})
    : _storage = storage ?? StorageService();

  static const Duration promptInterval = Duration(days: 7);
  static const int minimumGamesPlayed = 3;

  final StorageService _storage;

  Future<bool> shouldPrompt({
    required int gamesPlayed,
    String? userId,
    DateTime? now,
  }) async {
    await _storage.initialize();
    final currentTime = now ?? DateTime.now();
    final users = _loadUsers();
    final key = await _resolveUserKey(userId);
    final state = users[key] ?? <String, dynamic>{};
    final firstSeenAt = _dateFrom(state['firstSeenAt']) ?? currentTime;

    if (_dateFrom(state['firstSeenAt']) == null) {
      state['firstSeenAt'] = firstSeenAt.toIso8601String();
      users[key] = state;
      await _saveUsers(users);
    }

    if (state['reviewed'] == true || gamesPlayed < minimumGamesPlayed) {
      return false;
    }

    final nextPromptAt =
        _dateFrom(state['lastPromptAt'])?.add(promptInterval) ??
        firstSeenAt.add(promptInterval);
    return !currentTime.isBefore(nextPromptAt);
  }

  Future<void> markPrompted({String? userId, DateTime? now}) async {
    await _updateUser(
      userId,
      (state) =>
          state['lastPromptAt'] = (now ?? DateTime.now()).toIso8601String(),
    );
  }

  Future<void> markReviewed({String? userId}) async {
    await _updateUser(userId, (state) => state['reviewed'] = true);
  }

  Future<void> _updateUser(
    String? userId,
    void Function(Map<String, dynamic> state) update,
  ) async {
    await _storage.initialize();
    final users = _loadUsers();
    final key = await _resolveUserKey(userId);
    final state = users[key] ?? <String, dynamic>{};
    state['firstSeenAt'] ??= DateTime.now().toIso8601String();
    update(state);
    users[key] = state;
    await _saveUsers(users);
  }

  Map<String, dynamic> _loadUsers() {
    final stored = _storage.loadJson(StorageKeys.reviewPromptState);
    final rawUsers = stored?['users'];
    if (rawUsers == null) return <String, dynamic>{};
    if (rawUsers is Map<String, dynamic>) return rawUsers;

    debugPrint('Invalid review prompt state; starting a new schedule.');
    return <String, dynamic>{};
  }

  Future<String> _resolveUserKey(String? userId) async {
    final explicitId = userId?.trim();
    if (explicitId != null && explicitId.isNotEmpty) return explicitId;

    final rawUser = _storage.loadString(StorageKeys.authUser);
    if (rawUser != null) {
      try {
        final decoded = jsonDecode(rawUser);
        if (decoded is Map<String, dynamic>) {
          final id = decoded['id'];
          if (id is String && id.trim().isNotEmpty) return id;
        }
      } on FormatException catch (error) {
        debugPrint('Invalid saved player identity for review schedule: $error');
      }
    }
    return 'local_device';
  }

  DateTime? _dateFrom(dynamic value) {
    if (value is! String) return null;
    return DateTime.tryParse(value);
  }

  Future<void> _saveUsers(Map<String, dynamic> users) async {
    final saved = await _storage.saveJson(StorageKeys.reviewPromptState, {
      'users': users,
    });
    if (!saved) {
      throw StateError('Could not save review invitation schedule.');
    }
  }
}
