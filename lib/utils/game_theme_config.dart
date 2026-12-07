import 'package:flutter/material.dart';

enum BlockMaterialType { matteClay, beveledWood, facetedGem, celestialGlow }

enum ThemeSoundPreset { marimba, woodblocks, crystalBells, warmChimes }

@immutable
class BoardDecorationConfig {
  final Color surface;
  final Color edge;
  final Color slot;
  final Color slotBorder;
  final double radius;
  final double bevel;

  const BoardDecorationConfig({
    required this.surface,
    required this.edge,
    required this.slot,
    required this.slotBorder,
    this.radius = 18,
    this.bevel = 2,
  });
}

@immutable
class GameThemeConfig {
  final String id;
  final String name;
  final String description;
  final List<Color> lightCanvas;
  final List<Color> darkCanvas;
  final BoardDecorationConfig lightBoard;
  final BoardDecorationConfig darkBoard;
  final List<Color> blockPalette;
  final BlockMaterialType blockMaterialType;
  final List<Color> particlePalette;
  final ThemeSoundPreset soundPreset;
  final int unlockLevel;
  final int shopPrice;

  const GameThemeConfig({
    required this.id,
    required this.name,
    required this.description,
    required this.lightCanvas,
    required this.darkCanvas,
    required this.lightBoard,
    required this.darkBoard,
    required this.blockPalette,
    required this.blockMaterialType,
    required this.particlePalette,
    required this.soundPreset,
    required this.unlockLevel,
    required this.shopPrice,
  });

  static const GameThemeConfig pastelToybox = GameThemeConfig(
    id: 'default',
    name: 'Pastel Toybox',
    description: 'Soft, sculpted colors with a comforting daylight finish.',
    lightCanvas: [Color(0xFFF9F6F0), Color(0xFFF1EAE0)],
    darkCanvas: [Color(0xFF161B26), Color(0xFF202839)],
    lightBoard: BoardDecorationConfig(
      surface: Color(0xFFF2EDE5),
      edge: Color(0xFFD8CFC2),
      slot: Color(0xFFE7E0D6),
      slotBorder: Color(0xFFD9D0C4),
    ),
    darkBoard: BoardDecorationConfig(
      surface: Color(0xFF202838),
      edge: Color(0xFF111722),
      slot: Color(0xFF293447),
      slotBorder: Color(0xFF354157),
    ),
    blockPalette: [
      Color(0xFFF28B82),
      Color(0xFFFBC02D),
      Color(0xFF81C784),
      Color(0xFF64B5F6),
      Color(0xFFBA68C8),
    ],
    blockMaterialType: BlockMaterialType.matteClay,
    particlePalette: [
      Color(0xFFF28B82),
      Color(0xFFFBC02D),
      Color(0xFF81C784),
      Color(0xFF64B5F6),
      Color(0xFFBA68C8),
    ],
    soundPreset: ThemeSoundPreset.marimba,
    unlockLevel: 0,
    shopPrice: 0,
  );

  static const GameThemeConfig zenWood = GameThemeConfig(
    id: 'wood',
    name: 'Zen Wood',
    description: 'Warm timber tones with a softly sanded finish.',
    lightCanvas: [Color(0xFFEFEBE4), Color(0xFFE5DED3)],
    darkCanvas: [Color(0xFF1B1410), Color(0xFF282019)],
    lightBoard: BoardDecorationConfig(
      surface: Color(0xFFE7DED0),
      edge: Color(0xFFCFC0AB),
      slot: Color(0xFFD8CCBB),
      slotBorder: Color(0xFFC9B9A4),
    ),
    darkBoard: BoardDecorationConfig(
      surface: Color(0xFF292019),
      edge: Color(0xFF120E0B),
      slot: Color(0xFF382A21),
      slotBorder: Color(0xFF4A382C),
    ),
    blockPalette: [
      Color(0xFFE0B883),
      Color(0xFFC68B59),
      Color(0xFFA75D43),
      Color(0xFF6D4C41),
      Color(0xFF8D8177),
    ],
    blockMaterialType: BlockMaterialType.beveledWood,
    particlePalette: [
      Color(0xFFE0B883),
      Color(0xFFC68B59),
      Color(0xFFA75D43),
      Color(0xFF8D8177),
    ],
    soundPreset: ThemeSoundPreset.woodblocks,
    unlockLevel: 5,
    shopPrice: 350,
  );

  static const GameThemeConfig royalPrism = GameThemeConfig(
    id: 'gem_royale',
    name: 'Royal Prism',
    description: 'Rich gemstone colors with crisp, faceted highlights.',
    lightCanvas: [Color(0xFFF4EAD4), Color(0xFFECE0C8)],
    darkCanvas: [Color(0xFF0B132B), Color(0xFF111C38)],
    lightBoard: BoardDecorationConfig(
      surface: Color(0xFFEAE0CF),
      edge: Color(0xFFD2C2A9),
      slot: Color(0xFFDDD2C0),
      slotBorder: Color(0xFFCFC0AB),
    ),
    darkBoard: BoardDecorationConfig(
      surface: Color(0xFF111C38),
      edge: Color(0xFF070C1B),
      slot: Color(0xFF1A294A),
      slotBorder: Color(0xFF27395D),
    ),
    blockPalette: [
      Color(0xFF10B981),
      Color(0xFFE11D48),
      Color(0xFF2563EB),
      Color(0xFFF59E0B),
      Color(0xFF8B5CF6),
    ],
    blockMaterialType: BlockMaterialType.facetedGem,
    particlePalette: [
      Color(0xFF10B981),
      Color(0xFFE11D48),
      Color(0xFF2563EB),
      Color(0xFFF59E0B),
      Color(0xFF8B5CF6),
    ],
    soundPreset: ThemeSoundPreset.crystalBells,
    unlockLevel: 12,
    shopPrice: 400,
  );

  static const GameThemeConfig celestialAurora = GameThemeConfig(
    id: 'celestial_aurora',
    name: 'Celestial Aurora',
    description: 'Quiet starlight over a deep twilight sky.',
    lightCanvas: [Color(0xFFE8E8E2), Color(0xFFD9DED9)],
    darkCanvas: [Color(0xFF0A0E17), Color(0xFF111927)],
    lightBoard: BoardDecorationConfig(
      surface: Color(0xFFE0E2DE),
      edge: Color(0xFFC8CCC7),
      slot: Color(0xFFD2D7D3),
      slotBorder: Color(0xFFC2CAC5),
    ),
    darkBoard: BoardDecorationConfig(
      surface: Color(0xFF111927),
      edge: Color(0xFF06090F),
      slot: Color(0xFF1A2636),
      slotBorder: Color(0xFF29384A),
    ),
    blockPalette: [
      Color(0xFF38BDF8),
      Color(0xFF4ADE80),
      Color(0xFFA855F7),
      Color(0xFFFBBF24),
      Color(0xFFF472B6),
    ],
    blockMaterialType: BlockMaterialType.celestialGlow,
    particlePalette: [
      Color(0xFF38BDF8),
      Color(0xFF4ADE80),
      Color(0xFFA855F7),
      Color(0xFFFBBF24),
      Color(0xFFF472B6),
    ],
    soundPreset: ThemeSoundPreset.warmChimes,
    unlockLevel: 20,
    shopPrice: 500,
  );

  static const List<GameThemeConfig> builtIn = [
    pastelToybox,
    zenWood,
    royalPrism,
    celestialAurora,
  ];

  static GameThemeConfig forSkin(String skinId) {
    switch (skinId) {
      case 'wood':
      case 'zen':
      case 'zen_wood':
        return zenWood;
      case 'royal_prism':
      case 'gem':
      case 'gem_royale':
        return royalPrism;
      case 'celestial':
      case 'aurora':
      case 'celestial_aurora':
        return celestialAurora;
      case 'default':
      case 'pastel_toybox':
      case 'classic':
      default:
        return pastelToybox;
    }
  }

  BoardDecorationConfig boardForBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? darkBoard : lightBoard;

  List<Color> canvasForBrightness(Brightness brightness) =>
      brightness == Brightness.dark ? darkCanvas : lightCanvas;
}
