import 'package:flutter/material.dart';
import 'game_theme_config.dart';

/// Centralized block color system for Block Streak.
///
/// Provides 3D color schemes (base, light, dark, darker, glow) for all
/// themes/skins (Default, Ocean, Sunset, Forest, Royal, Cyber Neon, Zen Wood, Gem Royale)
/// and colorblind mode with WCAG AA compliance.
class BlockColors {
  BlockColors._();

  // ─── Pastel Toybox Palette ────────────────────────────────────────────────
  static const List<BlockColorScheme> palette = [
    BlockColorScheme(
      base: Color(0xFFF28B82),
      light: Color(0xFFF8B8B1),
      dark: Color(0xFFC9655D),
      darker: Color(0xFF984A45),
      glow: Color(0xFFF28B82),
    ),
    BlockColorScheme(
      base: Color(0xFFFBC02D),
      light: Color(0xFFFDDC80),
      dark: Color(0xFFD49D1E),
      darker: Color(0xFFA47817),
      glow: Color(0xFFFBC02D),
    ),
    BlockColorScheme(
      base: Color(0xFF81C784),
      light: Color(0xFFB2DDB4),
      dark: Color(0xFF5F9F63),
      darker: Color(0xFF47794A),
      glow: Color(0xFF81C784),
    ),
    BlockColorScheme(
      base: Color(0xFF64B5F6),
      light: Color(0xFF9CCCF9),
      dark: Color(0xFF4F91C5),
      darker: Color(0xFF3A6C94),
      glow: Color(0xFF64B5F6),
    ),
    BlockColorScheme(
      base: Color(0xFFBA68C8),
      light: Color(0xFFD39AD9),
      dark: Color(0xFF9653A1),
      darker: Color(0xFF714078),
      glow: Color(0xFFBA68C8),
    ),
  ];

  // ─── Ocean Breeze Palette ──────────────────────────────────────────────────
  static const List<BlockColorScheme> oceanPalette = [
    // 0 — Deep Sapphire
    BlockColorScheme(
      base: Color(0xFF2563EB),
      light: Color(0xFF93C5FD),
      dark: Color(0xFF1D4ED8),
      darker: Color(0xFF1E40AF),
      glow: Color(0xFF60A5FA),
    ),
    // 1 — Tropical Teal
    BlockColorScheme(
      base: Color(0xFF0D9488),
      light: Color(0xFF5EEAD4),
      dark: Color(0xFF0F766E),
      darker: Color(0xFF115E59),
      glow: Color(0xFF2DD4BF),
    ),
    // 2 — Cyan Wave
    BlockColorScheme(
      base: Color(0xFF06B6D4),
      light: Color(0xFF67E8F9),
      dark: Color(0xFF0891B2),
      darker: Color(0xFF0E7490),
      glow: Color(0xFF22D3EE),
    ),
    // 3 — Ice Blue
    BlockColorScheme(
      base: Color(0xFF38BDF8),
      light: Color(0xFFBAE6FD),
      dark: Color(0xFF0284C7),
      darker: Color(0xFF0369A1),
      glow: Color(0xFF7DD3FC),
    ),
  ];

  // ─── Sunset Glow Palette ──────────────────────────────────────────────────
  static const List<BlockColorScheme> sunsetPalette = [
    // 0 — Sunburst Orange
    BlockColorScheme(
      base: Color(0xFFF97316),
      light: Color(0xFFFFEDD5),
      dark: Color(0xFFC2410C),
      darker: Color(0xFF9A3412),
      glow: Color(0xFFFB923C),
    ),
    // 1 — Coral Pink
    BlockColorScheme(
      base: Color(0xFFF43F5E),
      light: Color(0xFFFECDD3),
      dark: Color(0xFFE11D48),
      darker: Color(0xFFBE123C),
      glow: Color(0xFFFB7185),
    ),
    // 2 — Crimson Gold
    BlockColorScheme(
      base: Color(0xFFEAB308),
      light: Color(0xFFFEF08A),
      dark: Color(0xFFCA8A04),
      darker: Color(0xFF854D0E),
      glow: Color(0xFFFACC15),
    ),
    // 3 — Deep Fuchsia
    BlockColorScheme(
      base: Color(0xFFD946EF),
      light: Color(0xFFF5D0FE),
      dark: Color(0xFFC026D3),
      darker: Color(0xFF86198F),
      glow: Color(0xFFE879F9),
    ),
  ];

  // ─── Forest Mist Palette ──────────────────────────────────────────────────
  static const List<BlockColorScheme> forestPalette = [
    // 0 — Emerald Green
    BlockColorScheme(
      base: Color(0xFF10B981),
      light: Color(0xFFA7F3D0),
      dark: Color(0xFF059669),
      darker: Color(0xFF047857),
      glow: Color(0xFF34D399),
    ),
    // 1 — Pine Shadow
    BlockColorScheme(
      base: Color(0xFF047857),
      light: Color(0xFF6EE7B7),
      dark: Color(0xFF065F46),
      darker: Color(0xFF064E3B),
      glow: Color(0xFF10B981),
    ),
    // 2 — Sage Leaf
    BlockColorScheme(
      base: Color(0xFF84CC16),
      light: Color(0xFFD9F99D),
      dark: Color(0xFF65A30D),
      darker: Color(0xFF4D7C0F),
      glow: Color(0xFFA3E635),
    ),
    // 3 — Mint Jade
    BlockColorScheme(
      base: Color(0xFF14B8A6),
      light: Color(0xFF99F6E4),
      dark: Color(0xFF0D9488),
      darker: Color(0xFF0F766E),
      glow: Color(0xFF2DD4BF),
    ),
  ];

  // ─── Royal Purple Palette ────────────────────────────────────────────────
  static const List<BlockColorScheme> royalPalette = [
    // 0 — Imperial Violet
    BlockColorScheme(
      base: Color(0xFF8B5CF6),
      light: Color(0xFFDDD6FE),
      dark: Color(0xFF7C3AED),
      darker: Color(0xFF5B21B6),
      glow: Color(0xFFA78BFA),
    ),
    // 1 — Royal Gold
    BlockColorScheme(
      base: Color(0xFFF59E0B),
      light: Color(0xFFFDE68A),
      dark: Color(0xFFD97706),
      darker: Color(0xFF92400E),
      glow: Color(0xFFFBBF24),
    ),
    // 2 — Amethyst Glow
    BlockColorScheme(
      base: Color(0xFF0F766E),
      light: Color(0xFF5EEAD4),
      dark: Color(0xFF115E59),
      darker: Color(0xFF134E4A),
      glow: Color(0xFF2DD4BF),
    ),
    // 3 — Velvet Magenta
    BlockColorScheme(
      base: Color(0xFFC026D3),
      light: Color(0xFFFAE8FF),
      dark: Color(0xFFA21CAF),
      darker: Color(0xFF701A75),
      glow: Color(0xFFE879F9),
    ),
  ];

  // ─── Cyber Neon Palette ───────────────────────────────────────────────────
  static const List<BlockColorScheme> neonPalette = [
    // 0 — Electric Cyan
    BlockColorScheme(
      base: Color(0xFF00F0FF),
      light: Color(0xFFA5F3FC),
      dark: Color(0xFF00B8D4),
      darker: Color(0xFF00838F),
      glow: Color(0xFF00F0FF),
    ),
    // 1 — Hot Pink/Magenta
    BlockColorScheme(
      base: Color(0xFFFF007F),
      light: Color(0xFFFFB3DA),
      dark: Color(0xFFC20062),
      darker: Color(0xFF880045),
      glow: Color(0xFFFF007F),
    ),
    // 2 — Laser Lime
    BlockColorScheme(
      base: Color(0xFF39FF14),
      light: Color(0xFFB3FF99),
      dark: Color(0xFF28C70F),
      darker: Color(0xFF1B8A0A),
      glow: Color(0xFF39FF14),
    ),
    // 3 — Solar Yellow
    BlockColorScheme(
      base: Color(0xFFFFE600),
      light: Color(0xFFFFF7A3),
      dark: Color(0xFFC7B300),
      darker: Color(0xFF8A7C00),
      glow: Color(0xFFFFE600),
    ),
  ];

  // ─── Zen Wood Palette (Warm Timber Tones) ─────────────────────────────────
  static const List<BlockColorScheme> woodPalette = [
    // 0 — Golden Oak
    BlockColorScheme(
      base: Color(0xFFC18C5D),
      light: Color(0xFFE2C4A7),
      dark: Color(0xFFA06A3B),
      darker: Color(0xFF6E4420),
      glow: Color(0xFFDDB088),
    ),
    // 1 — Deep Mahogany
    BlockColorScheme(
      base: Color(0xFF88301B),
      light: Color(0xFFB7644F),
      dark: Color(0xFF6B1D0B),
      darker: Color(0xFF450D02),
      glow: Color(0xFFA5452D),
    ),
    // 2 — Teak Wood
    BlockColorScheme(
      base: Color(0xFFB07D3E),
      light: Color(0xFFD8AF7C),
      dark: Color(0xFF8F5D22),
      darker: Color(0xFF5A350E),
      glow: Color(0xFFCBA065),
    ),
    // 3 — Polished Amber
    BlockColorScheme(
      base: Color(0xFFE09F3E),
      light: Color(0xFFF7D18C),
      dark: Color(0xFFBE781C),
      darker: Color(0xFF874B08),
      glow: Color(0xFFF3BD65),
    ),
    // 4 — Cedar Bark
    BlockColorScheme(
      base: Color(0xFF6D4C41),
      light: Color(0xFFA1887F),
      dark: Color(0xFF4E342E),
      darker: Color(0xFF3E2723),
      glow: Color(0xFF8D6E63),
    ),
  ];

  // ─── Gem Royale Palette (Precious Jewel Tones) ───────────────────────────
  static const List<BlockColorScheme> gemPalette = [
    // 0 — Royal Ruby
    BlockColorScheme(
      base: Color(0xFFE11D48),
      light: Color(0xFFFDA4AF),
      dark: Color(0xFFBE123C),
      darker: Color(0xFF881337),
      glow: Color(0xFFF43F5E),
    ),
    // 1 — Star Sapphire
    BlockColorScheme(
      base: Color(0xFF2563EB),
      light: Color(0xFF93C5FD),
      dark: Color(0xFF1D4ED8),
      darker: Color(0xFF1E3A8A),
      glow: Color(0xFF3B82F6),
    ),
    // 2 — Vivid Emerald
    BlockColorScheme(
      base: Color(0xFF059669),
      light: Color(0xFF6EE7B7),
      dark: Color(0xFF047857),
      darker: Color(0xFF064E3B),
      glow: Color(0xFF10B981),
    ),
    // 3 — Amethyst Crystal
    BlockColorScheme(
      base: Color(0xFF7C3AED),
      light: Color(0xFFC4B5FD),
      dark: Color(0xFF6D28D9),
      darker: Color(0xFF4C1D95),
      glow: Color(0xFF8B5CF6),
    ),
    // 4 — Solar Topaz
    BlockColorScheme(
      base: Color(0xFFD97706),
      light: Color(0xFFFCD34D),
      dark: Color(0xFFB45309),
      darker: Color(0xFF78350F),
      glow: Color(0xFFF59E0B),
    ),
  ];

  static final List<BlockColorScheme> _zenWoodThemePalette = _schemesFor(
    GameThemeConfig.zenWood,
  );
  static final List<BlockColorScheme> _royalPrismThemePalette = _schemesFor(
    GameThemeConfig.royalPrism,
  );
  static final List<BlockColorScheme> _celestialThemePalette = _schemesFor(
    GameThemeConfig.celestialAurora,
  );

  // ─── Colorblind-safe palette (Wong palette) ─────────────────────────────
  static const List<BlockColorScheme> colorblindPalette = [
    BlockColorScheme(
      base: Color(0xFFE69F00),
      light: Color(0xFFF5CC66),
      dark: Color(0xFFCC8A00),
      darker: Color(0xFF997000),
      glow: Color(0xFFE69F00),
    ),
    BlockColorScheme(
      base: Color(0xFF56B4E9),
      light: Color(0xFF99D4F2),
      dark: Color(0xFF3A9BD5),
      darker: Color(0xFF2980B9),
      glow: Color(0xFF56B4E9),
    ),
    BlockColorScheme(
      base: Color(0xFF009E73),
      light: Color(0xFF66C7A5),
      dark: Color(0xFF008060),
      darker: Color(0xFF006B50),
      glow: Color(0xFF009E73),
    ),
    BlockColorScheme(
      base: Color(0xFFD55E00),
      light: Color(0xFFE89F66),
      dark: Color(0xFFBB5000),
      darker: Color(0xFF993F00),
      glow: Color(0xFFD55E00),
    ),
  ];

  /// Gets the [BlockColorScheme] for a given color index and equipped [skinId].
  static BlockColorScheme getScheme(
    int colorIndex, {
    bool colorblind = false,
    String skinId = 'default',
  }) {
    if (colorblind) {
      return colorblindPalette[colorIndex % colorblindPalette.length];
    }

    final List<BlockColorScheme> p;
    switch (skinId) {
      case 'default':
      case 'pastel_toybox':
        p = palette;
        break;
      case 'wood':
      case 'zen':
      case 'zen_wood':
        p = _zenWoodThemePalette;
        break;
      case 'gem':
      case 'gem_royale':
      case 'royal_prism':
        p = _royalPrismThemePalette;
        break;
      case 'celestial':
      case 'aurora':
      case 'celestial_aurora':
        p = _celestialThemePalette;
        break;
      case 'ocean':
        p = oceanPalette;
        break;
      case 'sunset':
        p = sunsetPalette;
        break;
      case 'forest':
        p = forestPalette;
        break;
      case 'royal':
        p = royalPalette;
        break;
      case 'neon':
      case 'cyber_neon':
        p = neonPalette;
        break;
      default:
        p = palette;
        break;
    }

    return p[colorIndex % p.length];
  }

  static List<BlockColorScheme> _schemesFor(GameThemeConfig config) {
    return config.blockPalette
        .map(
          (base) => BlockColorScheme(
            base: base,
            light: Color.lerp(base, Colors.white, 0.38)!,
            dark: Color.lerp(base, Colors.black, 0.2)!,
            darker: Color.lerp(base, Colors.black, 0.38)!,
            glow: base,
          ),
        )
        .toList(growable: false);
  }

  /// Get the base [Color] for a given color index (backward-compatible).
  static Color get(
    int colorIndex, {
    bool colorblind = false,
    String skinId = 'default',
  }) {
    return getScheme(colorIndex, colorblind: colorblind, skinId: skinId).base;
  }
}

/// A complete color scheme for a single block, with shading variants
/// used to render the 3D bevel/gloss effect.
@immutable
class BlockColorScheme {
  final Color base;
  final Color light;
  final Color dark;
  final Color darker;
  final Color glow;

  const BlockColorScheme({
    required this.base,
    required this.light,
    required this.dark,
    required this.darker,
    required this.glow,
  });
}
