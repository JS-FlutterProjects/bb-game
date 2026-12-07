import 'package:flutter/material.dart';

/// Represents a game mode configuration
@immutable
class GameMode {
  final String id;
  final String name;
  final String description;
  final int gridColumns;
  final int gridRows;
  final bool clearRows;
  final bool clearColumns;
  final bool clearSquares; // For 3x3 regions (Woodoku style)
  final bool hasGravity; // Blocks fall after placement
  final int? timeLimit; // null = no limit
  final bool allowUndo;
  final int? maxUndoCount;
  final bool rotatePieces;
  final int unlockLevel; // Player level required to unlock
  final String? defaultSkin; // Mode-specific default skin (e.g. 'wood')
  final IconData icon;
  final Color accentColor;

  const GameMode({
    required this.id,
    required this.name,
    required this.description,
    required this.gridColumns,
    required this.gridRows,
    this.clearRows = true,
    this.clearColumns = false,
    this.clearSquares = false,
    this.hasGravity = false,
    this.timeLimit,
    this.allowUndo = false,
    this.maxUndoCount,
    this.rotatePieces = false,
    this.unlockLevel = 0,
    this.defaultSkin,
    required this.icon,
    required this.accentColor,
  });

  /// Total cells on the grid
  int get totalCells => gridColumns * gridRows;

  /// Square size for Woodoku mode (if applicable)
  int? get squareSize => clearSquares ? 3 : null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GameMode && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'GameMode($id: $name)';
}

/// Predefined game modes
class GameModes {
  // Classic 10x10 mode (1010! style)
  static const GameMode classic = GameMode(
    id: 'classic',
    name: 'Classic',
    description: 'Clear rows and columns to score. Simple and addictive!',
    gridColumns: 10,
    gridRows: 10,
    clearRows: true,
    clearColumns: true,
    clearSquares: false,
    hasGravity: false,
    timeLimit: null,
    allowUndo: true,
    maxUndoCount: 3,
    rotatePieces: false,
    unlockLevel: 0,
    icon: Icons.grid_on,
    accentColor: Color(0xFF4169E1), // Royal Blue
  );

  static const GameMode thematic = GameMode(
    id: 'thematic',
    name: 'Shape Garden',
    description:
        'The default 8x8 mode. Heart, star, smile, and cross boards unfold as you level up.',
    gridColumns: 8,
    gridRows: 8,
    clearRows: true,
    clearColumns: true,
    clearSquares: false,
    hasGravity: false,
    timeLimit: null,
    allowUndo: true,
    maxUndoCount: 3,
    rotatePieces: false,
    unlockLevel: 0,
    icon: Icons.auto_awesome,
    accentColor: Color(0xFF81A88A),
  );

  // Woodoku 9x9 mode
  static const GameMode woodoku = GameMode(
    id: 'woodoku',
    name: 'Wood Block',
    description: 'Clear rows, columns, and 3×3 squares. Wood style!',
    gridColumns: 9,
    gridRows: 9,
    clearRows: true,
    clearColumns: true,
    clearSquares: true,
    hasGravity: false,
    timeLimit: null,
    allowUndo: true,
    maxUndoCount: 3,
    rotatePieces: false,
    unlockLevel: 3,
    defaultSkin: 'wood',
    icon: Icons.view_module,
    accentColor: Color(0xFF8B4513), // Saddle Brown
  );

  // Gravity mode
  static const GameMode gravity = GameMode(
    id: 'gravity',
    name: 'Gravity Drop',
    description: 'Blocks fall down! Create chain reactions.',
    gridColumns: 8,
    gridRows: 12,
    clearRows: true,
    clearColumns: false,
    clearSquares: false,
    hasGravity: true,
    timeLimit: null,
    allowUndo: false,
    rotatePieces: false,
    unlockLevel: 6,
    icon: Icons.arrow_downward,
    accentColor: Color(0xFF9C27B0), // Purple
  );

  // Zen mode
  static const GameMode zen = GameMode(
    id: 'zen',
    name: 'Zen Garden',
    description: 'Relax and play without pressure. Unlimited hints & rotation!',
    gridColumns: 10,
    gridRows: 10,
    clearRows: true,
    clearColumns: true,
    clearSquares: false,
    hasGravity: false,
    timeLimit: null,
    allowUndo: true,
    maxUndoCount: null, // Unlimited
    rotatePieces: true, // Enable rotation in Zen mode
    unlockLevel: 10,
    icon: Icons.spa,
    accentColor: Color(0xFF4CAF50), // Green
  );

  // Speed mode
  static const GameMode speed = GameMode(
    id: 'speed',
    name: 'Speed Blast',
    description: '60 seconds! Each clear adds time. Rotate pieces!',
    gridColumns: 9,
    gridRows: 9,
    clearRows: true,
    clearColumns: true,
    clearSquares: false,
    hasGravity: false,
    timeLimit: 60,
    allowUndo: false,
    rotatePieces: true, // Enable rotation in Speed mode
    unlockLevel: 15,
    icon: Icons.timer,
    accentColor: Color(0xFFFF9800), // Orange
  );

  // Tutorial mode - simplified for learning
  static const GameMode tutorial = GameMode(
    id: 'tutorial',
    name: 'Tutorial',
    description: 'Learn the basics with guided steps.',
    gridColumns: 6,
    gridRows: 6,
    clearRows: true,
    clearColumns: true,
    clearSquares: false,
    hasGravity: false,
    timeLimit: null,
    allowUndo: true,
    maxUndoCount: 999, // Unlimited in tutorial
    rotatePieces: false,
    unlockLevel: 0,
    icon: Icons.school,
    accentColor: Color(0xFF4CAF50), // Green
  );

  static const List<GameMode> all = [
    thematic,
    classic,
    woodoku,
    gravity,
    zen,
    speed,
  ];

  static GameMode? byId(String id) {
    if (id == tutorial.id) return tutorial;
    return all.where((m) => m.id == id).firstOrNull;
  }

  static List<GameMode> availableForLevel(int playerLevel) {
    return all.where((m) => m.unlockLevel <= playerLevel).toList();
  }
}

/// Player mode (single or two player)
enum PlayerMode { singlePlayer, twoPlayer }

extension PlayerModeExtension on PlayerMode {
  String get displayName {
    switch (this) {
      case PlayerMode.singlePlayer:
        return 'Single Player';
      case PlayerMode.twoPlayer:
        return 'Two Player';
    }
  }

  String get description {
    switch (this) {
      case PlayerMode.singlePlayer:
        return 'Play solo and beat your high score';
      case PlayerMode.twoPlayer:
        return 'Take turns on the same device';
    }
  }

  IconData get icon {
    switch (this) {
      case PlayerMode.singlePlayer:
        return Icons.person;
      case PlayerMode.twoPlayer:
        return Icons.people;
    }
  }
}
