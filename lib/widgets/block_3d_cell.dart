import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../utils/block_colors.dart';
import '../utils/game_theme_config.dart';

/// A premium 3D block cell widget that renders a single grid cell
/// with multi-layer depth, glossy highlights, and bevel edges
/// to match the game logo's vibrant, glossy style.
///
/// Usage:
/// ```dart
/// Block3DCell(colorIndex: piece.colorIndex)
/// Block3DCell.empty(isDark: true)  // for empty grid cells
/// ```
class Block3DCell extends StatelessWidget {
  final int? colorIndex;
  final bool colorblind;
  final bool isDark;
  final double? size;
  final double margin;
  final bool isHighlighted;
  final Color? highlightColor;
  final bool elevated;
  final bool isClearing;
  final String skinId;
  final Widget? child;

  const Block3DCell({
    super.key,
    required this.colorIndex,
    this.colorblind = false,
    this.isDark = false,
    this.size,
    this.margin = 1.0,
    this.isHighlighted = false,
    this.highlightColor,
    this.elevated = false,
    this.isClearing = false,
    this.skinId = 'default',
    this.child,
  });

  /// Creates an empty grid cell (no block placed).
  const Block3DCell.empty({
    super.key,
    this.isDark = false,
    this.size,
    this.margin = 1.0,
    this.isHighlighted = false,
    this.highlightColor,
    this.skinId = 'default',
    this.child,
  }) : colorIndex = null,
       colorblind = false,
       elevated = false,
       isClearing = false;

  @override
  Widget build(BuildContext context) {
    if (colorIndex == null) {
      return _buildEmptyCell();
    }
    return _buildFilledCell();
  }

  Widget _buildEmptyCell() {
    final theme = GameThemeConfig.forSkin(skinId);
    final board = theme.boardForBrightness(
      isDark ? Brightness.dark : Brightness.light,
    );
    return Container(
      margin: EdgeInsets.all(margin),
      decoration: BoxDecoration(
        color: isHighlighted
            ? (highlightColor ?? Colors.green.withValues(alpha: 0.3))
            : board.slot.withValues(alpha: isDark ? 0.72 : 0.68),
        borderRadius: BorderRadius.circular(board.radius * 0.3),
        border: Border.all(
          color: board.slotBorder.withValues(alpha: 0.55),
          width: 0.5,
        ),
      ),
      child: child,
    );
  }

  IconData _getColorblindIcon(int index) {
    switch (index % 7) {
      case 0:
        return Icons.circle;
      case 1:
        return Icons.close;
      case 2:
        return Icons.change_history;
      case 3:
        return Icons.star;
      case 4:
        return Icons.crop_square;
      case 5:
        return Icons.add;
      case 6:
        return Icons.remove;
      default:
        return Icons.circle;
    }
  }

  Widget _buildFilledCell() {
    final scheme = BlockColors.getScheme(
      colorIndex!,
      colorblind: colorblind,
      skinId: skinId,
    );
    final material = GameThemeConfig.forSkin(skinId).blockMaterialType;

    return Container(
      margin: EdgeInsets.all(margin),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          if (elevated)
            BoxShadow(
              color: scheme.glow.withValues(alpha: 0.28),
              blurRadius: 6,
              spreadRadius: 0.5,
              offset: const Offset(2, 6),
            ),
        ],
      ),
      child: CustomPaint(
        painter: Cell3DPainter(
          scheme: scheme,
          material: material,
          elevated: elevated,
          isClearing: isClearing,
        ),
        child: SizedBox.expand(
          child: colorblind
              ? Center(
                  child: Icon(
                    _getColorblindIcon(colorIndex!),
                    size: 14,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                )
              : child,
        ),
      ),
    );
  }
}

/// Draws a complete shaded cell in one paint pass to keep grid repainting light.
class Cell3DPainter extends CustomPainter {
  final BlockColorScheme scheme;
  final BlockMaterialType material;
  final bool elevated;
  final bool isClearing;

  const Cell3DPainter({
    required this.scheme,
    required this.material,
    required this.elevated,
    required this.isClearing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final shortSide = math.min(size.width, size.height).toDouble();
    final radius = shortSide * 0.2;
    final bevelScale = switch (material) {
      BlockMaterialType.matteClay => 0.14,
      BlockMaterialType.beveledWood => 0.16,
      BlockMaterialType.facetedGem => 0.19,
      BlockMaterialType.celestialGlow => 0.16,
    };
    final bevel = (shortSide * bevelScale)
        .clamp(1.0, shortSide * 0.24)
        .toDouble();
    final outer = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.drawShadow(
      Path()..addRRect(outer),
      scheme.darker.withValues(alpha: elevated ? 0.45 : 0.28),
      elevated ? 5 : 2,
      false,
    );
    canvas.save();
    canvas.clipRRect(outer);

    final basePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [scheme.base, scheme.dark],
      ).createShader(rect);
    canvas.drawRect(rect, basePaint);

    final left = rect.left;
    final top = rect.top;
    final right = rect.right;
    final bottom = rect.bottom;
    final inset = bevel;

    final topPlane = Path()
      ..moveTo(left + radius, top)
      ..lineTo(right - radius, top)
      ..lineTo(right - inset, top + inset)
      ..lineTo(left + inset, top + inset)
      ..close();
    final leftPlane = Path()
      ..moveTo(left, top + radius)
      ..lineTo(left + inset, top + inset)
      ..lineTo(left + inset, bottom - inset)
      ..lineTo(left, bottom - radius)
      ..close();
    final rightPlane = Path()
      ..moveTo(right, top + radius)
      ..lineTo(right - inset, top + inset)
      ..lineTo(right - inset, bottom - inset)
      ..lineTo(right, bottom - radius)
      ..close();
    final bottomPlane = Path()
      ..moveTo(left + radius, bottom)
      ..lineTo(right - radius, bottom)
      ..lineTo(right - inset, bottom - inset)
      ..lineTo(left + inset, bottom - inset)
      ..close();

    _paintPlane(
      canvas,
      topPlane,
      rect,
      scheme.light.withValues(alpha: 0.9),
      scheme.base.withValues(alpha: 0.45),
    );
    _paintPlane(
      canvas,
      leftPlane,
      rect,
      scheme.light.withValues(alpha: 0.42),
      scheme.base.withValues(alpha: 0.08),
    );
    _paintPlane(
      canvas,
      rightPlane,
      rect,
      scheme.dark.withValues(alpha: 0.58),
      scheme.darker.withValues(alpha: 0.76),
    );
    _paintPlane(
      canvas,
      bottomPlane,
      rect,
      scheme.dark.withValues(alpha: 0.62),
      scheme.darker.withValues(alpha: 0.88),
    );

    final faceRect = rect.deflate(inset);
    final faceRadius = math.max(1.0, radius - inset * 0.55).toDouble();
    final face = RRect.fromRectAndRadius(faceRect, Radius.circular(faceRadius));
    final facePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(scheme.base, scheme.light, 0.28)!,
          scheme.base,
          scheme.dark.withValues(alpha: 0.94),
        ],
        stops: const [0, 0.48, 1],
      ).createShader(faceRect);
    canvas.drawRRect(face, facePaint);

    switch (material) {
      case BlockMaterialType.matteClay:
        _paintClaySheen(canvas, faceRect);
      case BlockMaterialType.beveledWood:
        _paintWoodGrain(canvas, faceRect, faceRadius);
      case BlockMaterialType.facetedGem:
        _paintGemFacets(canvas, faceRect);
      case BlockMaterialType.celestialGlow:
        _paintStarlight(canvas, faceRect, shortSide);
    }

    if (isClearing) {
      canvas.drawRRect(
        face,
        Paint()..color = Colors.white.withValues(alpha: 0.48),
      );
    }
    canvas.restore();
  }

  void _paintPlane(
    Canvas canvas,
    Path path,
    Rect bounds,
    Color start,
    Color end,
  ) {
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, end],
      ).createShader(bounds);
    canvas.drawPath(path, paint);
  }

  void _paintClaySheen(Canvas canvas, Rect face) {
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.28),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(face);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          face.left + face.width * 0.08,
          face.top + face.height * 0.06,
          face.width * 0.58,
          face.height * 0.34,
        ),
        Radius.circular(face.shortestSide * 0.3),
      ),
      sheen,
    );
  }

  void _paintWoodGrain(Canvas canvas, Rect face, double radius) {
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(face, Radius.circular(radius)));
    final grain = Paint()
      ..color = scheme.darker.withValues(alpha: 0.16)
      ..strokeWidth = math.max(0.55, face.shortestSide * 0.025).toDouble()
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 3; i++) {
      final y = face.top + face.height * (0.28 + i * 0.22);
      final path = Path()
        ..moveTo(face.left + face.width * 0.08, y)
        ..quadraticBezierTo(
          face.center.dx,
          y - face.height * 0.06,
          face.right - face.width * 0.08,
          y + face.height * 0.025,
        );
      canvas.drawPath(path, grain);
    }
    canvas.restore();
  }

  void _paintGemFacets(Canvas canvas, Rect face) {
    final facet = Path()
      ..moveTo(face.left, face.top)
      ..lineTo(face.left + face.width * 0.58, face.top)
      ..lineTo(face.left, face.top + face.height * 0.58)
      ..close();
    canvas.drawPath(
      facet,
      Paint()..color = Colors.white.withValues(alpha: 0.3),
    );
    final lowerFacet = Path()
      ..moveTo(face.right, face.bottom)
      ..lineTo(face.right - face.width * 0.46, face.bottom)
      ..lineTo(face.right, face.bottom - face.height * 0.46)
      ..close();
    canvas.drawPath(
      lowerFacet,
      Paint()..color = scheme.darker.withValues(alpha: 0.26),
    );
    canvas.drawCircle(
      Offset(face.left + face.width * 0.2, face.top + face.height * 0.18),
      math.max(0.7, face.shortestSide * 0.045).toDouble(),
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
  }

  void _paintStarlight(Canvas canvas, Rect face, double shortSide) {
    final points = [
      Offset(face.left + face.width * 0.24, face.top + face.height * 0.28),
      Offset(face.left + face.width * 0.72, face.top + face.height * 0.38),
      Offset(face.left + face.width * 0.46, face.top + face.height * 0.73),
    ];
    final sparklePaint = Paint()..color = Colors.white.withValues(alpha: 0.72);
    for (final point in points) {
      canvas.drawCircle(
        point,
        math.max(0.65, shortSide * 0.025).toDouble(),
        sparklePaint,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(face.left, face.top, face.width, face.height * 0.38),
        Radius.circular(shortSide * 0.14),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
  }

  @override
  bool shouldRepaint(covariant Cell3DPainter oldDelegate) =>
      oldDelegate.scheme != scheme ||
      oldDelegate.material != material ||
      oldDelegate.elevated != elevated ||
      oldDelegate.isClearing != isClearing;
}

class ThematicObstacleCell extends StatelessWidget {
  final bool isDark;
  final bool isClearing;

  const ThematicObstacleCell({
    super.key,
    required this.isDark,
    this.isClearing = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ObstacleStonePainter(isDark: isDark, isClearing: isClearing),
      child: const SizedBox.expand(),
    );
  }
}

class _ObstacleStonePainter extends CustomPainter {
  final bool isDark;
  final bool isClearing;

  const _ObstacleStonePainter({required this.isDark, required this.isClearing});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final inset = size.shortestSide * 0.13;
    final points = [
      Offset(rect.left + inset * 1.5, rect.top + inset),
      Offset(rect.right - inset * 1.4, rect.top + inset * 1.2),
      Offset(rect.right - inset, rect.top + size.height * 0.52),
      Offset(rect.right - inset * 1.8, rect.bottom - inset),
      Offset(rect.left + inset * 1.2, rect.bottom - inset * 1.2),
      Offset(rect.left + inset, rect.top + size.height * 0.48),
    ];
    final stone = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      stone.lineTo(point.dx, point.dy);
    }
    stone.close();

    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [Color(0xFF8C877D), Color(0xFF4F514D)]
            : const [Color(0xFFC9C2B5), Color(0xFF89877F)],
      ).createShader(rect);
    canvas.drawShadow(
      stone,
      Colors.black.withValues(alpha: isDark ? 0.4 : 0.2),
      2,
      false,
    );
    canvas.drawPath(stone, base);

    final facet = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..lineTo(points[1].dx, points[1].dy)
      ..lineTo(rect.center.dx, rect.center.dy)
      ..lineTo(points[5].dx, points[5].dy)
      ..close();
    canvas.drawPath(
      facet,
      Paint()..color = Colors.white.withValues(alpha: isDark ? 0.18 : 0.38),
    );

    final seam = Paint()
      ..color = Colors.black.withValues(alpha: isDark ? 0.24 : 0.2)
      ..strokeWidth = math.max(0.7, size.shortestSide * 0.035).toDouble()
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(rect.center.dx, rect.top + inset * 1.5),
      Offset(rect.center.dx - inset * 0.5, rect.center.dy),
      seam,
    );
    canvas.drawLine(
      Offset(rect.center.dx - inset * 0.5, rect.center.dy),
      Offset(rect.center.dx + inset * 0.45, rect.bottom - inset * 1.7),
      seam,
    );
    if (isClearing) {
      canvas.drawPath(
        stone,
        Paint()..color = Colors.white.withValues(alpha: 0.52),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ObstacleStonePainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.isClearing != isClearing;
}

/// Builds a premium 3D piece preview widget (for piece tray / drag feedback).
/// Uses [Block3DCell] internally for each occupied cell.
class Block3DPiece extends StatelessWidget {
  final List<List<int>> shape;
  final int colorIndex;
  final bool colorblind;
  final double cellSize;
  final bool elevated;
  final String skinId;

  const Block3DPiece({
    super.key,
    required this.shape,
    required this.colorIndex,
    this.colorblind = false,
    this.cellSize = 16.0,
    this.elevated = false,
    this.skinId = 'default',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: shape.map((row) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: row.map((cell) {
            return SizedBox(
              width: cellSize,
              height: cellSize,
              child: cell == 1
                  ? Block3DCell(
                      colorIndex: colorIndex,
                      colorblind: colorblind,
                      elevated: elevated,
                      skinId: skinId,
                    )
                  : const SizedBox.shrink(),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}

/// Decoration factory for premium 3D grid containers.
class Grid3DDecoration {
  Grid3DDecoration._();

  /// Returns a premium [BoxDecoration] for the main game grid container.
  static BoxDecoration container({required bool isDark}) {
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
            : [const Color(0xFFFFFFFF), const Color(0xFFF1F5F9)],
      ),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: isDark
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.black.withValues(alpha: 0.08),
        width: 1.5,
      ),
      boxShadow: [
        // Outer elevation shadow
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
        // Subtle inner glow (light theme)
        if (!isDark)
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.8),
            blurRadius: 2,
            spreadRadius: -1,
          ),
      ],
    );
  }
}
