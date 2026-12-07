import 'package:flutter/foundation.dart';

/// Available authentication providers
enum AuthProviderType {
  guest,
  google,
  facebook,
  apple,
}

extension AuthProviderTypeExt on AuthProviderType {
  String get displayName {
    switch (this) {
      case AuthProviderType.guest:
        return 'Guest Player';
      case AuthProviderType.google:
        return 'Google Play Games';
      case AuthProviderType.facebook:
        return 'Facebook';
      case AuthProviderType.apple:
        return 'Sign in with Apple';
    }
  }

  String get iconAsset {
    switch (this) {
      case AuthProviderType.guest:
        return 'assets/icon/profile_icon.png';
      case AuthProviderType.google:
        return 'assets/icon/reward_card.png';
      case AuthProviderType.facebook:
        return 'assets/icon/trophy_icon.png';
      case AuthProviderType.apple:
        return 'assets/icon/star_icon.png';
    }
  }
}

/// Unified authentication user profile across Google, Facebook, Apple, and Guest
@immutable
class AuthUser {
  final String id;
  final String displayName;
  final String? email;
  final String? photoUrl;
  final AuthProviderType provider;
  final DateTime linkedAt;
  final bool isGuest;

  const AuthUser({
    required this.id,
    required this.displayName,
    this.email,
    this.photoUrl,
    required this.provider,
    required this.linkedAt,
    this.isGuest = false,
  });

  factory AuthUser.guest({String? customName}) {
    return AuthUser(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      displayName: customName ?? 'Guest Player',
      provider: AuthProviderType.guest,
      linkedAt: DateTime.now(),
      isGuest: true,
    );
  }

  AuthUser copyWith({
    String? id,
    String? displayName,
    String? email,
    String? photoUrl,
    AuthProviderType? provider,
    DateTime? linkedAt,
    bool? isGuest,
  }) {
    return AuthUser(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      provider: provider ?? this.provider,
      linkedAt: linkedAt ?? this.linkedAt,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'email': email,
        'photoUrl': photoUrl,
        'provider': provider.name,
        'linkedAt': linkedAt.toIso8601String(),
        'isGuest': isGuest,
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as String,
      displayName: json['displayName'] as String? ?? 'Player',
      email: json['email'] as String?,
      photoUrl: json['photoUrl'] as String?,
      provider: AuthProviderType.values.firstWhere(
        (e) => e.name == json['provider'],
        orElse: () => AuthProviderType.guest,
      ),
      linkedAt: json['linkedAt'] != null
          ? DateTime.tryParse(json['linkedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      isGuest: json['isGuest'] as bool? ?? false,
    );
  }
}
