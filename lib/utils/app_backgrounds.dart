import 'package:flutter/material.dart';

/// Centralized background decoration system for Block Streak.
/// Provides rich, high-end 3D ambient gradients for all shop backgrounds
/// in both Dark and Light modes.
class AppBackgrounds {
  AppBackgrounds._();

  /// Gets a [BoxDecoration] gradient for the specified [backgroundId].
  static BoxDecoration getDecoration(String backgroundId, bool isDark) {
    switch (backgroundId) {
      case 'midnight':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF0B0F19),
                    Color(0xFF111827),
                    Color(0xFF1E1B4B),
                  ]
                : const [
                    Color(0xFFE0E7FF),
                    Color(0xFFC7D2FE),
                    Color(0xFFEEF2FF),
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        );

      case 'sunrise':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF3B0764),
                    Color(0xFF701A75),
                    Color(0xFF18181B),
                  ]
                : const [
                    Color(0xFFFFF7ED),
                    Color(0xFFFFEDD5),
                    Color(0xFFFDE68A),
                  ],
            stops: const [0.0, 0.6, 1.0],
          ),
        );

      case 'nature':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF022C22),
                    Color(0xFF064E3B),
                    Color(0xFF0F172A),
                  ]
                : const [
                    Color(0xFFECFDF5),
                    Color(0xFFD1FAE5),
                    Color(0xFFE0F2FE),
                  ],
            stops: const [0.0, 0.6, 1.0],
          ),
        );

      case 'neon':
      case 'cyber_neon':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF09090B),
                    Color(0xFF18181B),
                    Color(0xFF31103F),
                  ]
                : const [
                    Color(0xFFFAF5FF),
                    Color(0xFFF3E8FF),
                    Color(0xFFEDE9FE),
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        );

      case 'royal':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF1E1B4B),
                    Color(0xFF2E1065),
                    Color(0xFF020617),
                  ]
                : const [
                    Color(0xFFF3E8FF),
                    Color(0xFFE9D5FF),
                    Color(0xFFF5F3FF),
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        );

      case 'wood':
      case 'zen_wood':
      case 'zen':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF1A120B),
                    Color(0xFF2E1C0C),
                    Color(0xFF3E2723),
                  ]
                : const [
                    Color(0xFFFFF8E7),
                    Color(0xFFF7E7CE),
                    Color(0xFFE8D4BE),
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        );

      case 'gem':
      case 'gem_royale':
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF0B1120),
                    Color(0xFF1E1B4B),
                    Color(0xFF31103F),
                  ]
                : const [
                    Color(0xFFFDF4FF),
                    Color(0xFFF3E8FF),
                    Color(0xFFEDE9FE),
                  ],
            stops: const [0.0, 0.6, 1.0],
          ),
        );

      case 'classic':
      default:
        return BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [
                    Color(0xFF0F172A),
                    Color(0xFF1E293B),
                    Color(0xFF090D16),
                  ]
                : const [
                    Color(0xFFF8FAFC),
                    Color(0xFFF1F5F9),
                    Color(0xFFE2E8F0),
                  ],
            stops: const [0.0, 0.5, 1.0],
          ),
        );
    }
  }
}
