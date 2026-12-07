import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/effects_service.dart';

/// Available types of random floating curiosity surprise items
enum FloatingCuriosityType {
  booster,
  points,
  coins,
  dollarCash,
  bombHazard,
  interstitialAd,
  mysteryGift,
  feverMultiplier,
}

/// Model representing a floating curiosity item that floats across the game screen
class FloatingCuriosityItem {
  final String id;
  final FloatingCuriosityType type;
  final String? boosterKey; // 'hammer', 'bomb', 'lightning', 'shuffle', 'clearRow', 'clearCol'
  final int coinsAmount;
  final int pointsAmount;
  final double dollarAmount;
  final String label;
  final String sublabel;
  final IconData iconData;
  final String iconEmoji;
  final Color accentColor;
  final List<Color> gradient;

  const FloatingCuriosityItem({
    required this.id,
    required this.type,
    this.boosterKey,
    this.coinsAmount = 0,
    this.pointsAmount = 0,
    this.dollarAmount = 0.0,
    required this.label,
    required this.sublabel,
    required this.iconData,
    required this.iconEmoji,
    required this.accentColor,
    required this.gradient,
  });

  /// Generate a diverse random floating item
  static FloatingCuriosityItem generateRandom([math.Random? random]) {
    final rng = random ?? math.Random();
    final roll = rng.nextInt(8); // 8 distinct engaging types

    switch (roll) {
      case 0: // Booster
        final boosters = [
          'hammer',
          'bomb',
          'lightning',
          'shuffle',
          'clearRow',
          'clearCol',
        ];
        final bKey = boosters[rng.nextInt(boosters.length)];
        final names = {
          'hammer': 'Hammer',
          'bomb': '3x3 Bomb',
          'lightning': 'Laser',
          'shuffle': 'Shuffle',
          'clearRow': 'Clear Row',
          'clearCol': 'Clear Col',
        };
        final icons = {
          'hammer': Icons.build_rounded,
          'bomb': Icons.local_fire_department_rounded,
          'lightning': Icons.flash_on_rounded,
          'shuffle': Icons.shuffle_rounded,
          'clearRow': Icons.table_rows_rounded,
          'clearCol': Icons.view_column_rounded,
        };
        return FloatingCuriosityItem(
          id: 'booster_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.booster,
          boosterKey: bKey,
          label: '+1 ${names[bKey]}!',
          sublabel: 'Booster',
          iconData: icons[bKey] ?? Icons.flash_on_rounded,
          iconEmoji: '⚡',
          accentColor: const Color(0xFF00E5FF),
          gradient: const [Color(0xFF00E5FF), Color(0xFF0077FE)],
        );

      case 1: // Points (Level Progress Boost)
        final pts = (rng.nextInt(4) + 1) * 25; // 25, 50, 75, or 100
        return FloatingCuriosityItem(
          id: 'points_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.points,
          pointsAmount: pts,
          label: '+$pts PTS!',
          sublabel: 'Level Boost',
          iconData: Icons.star_rounded,
          iconEmoji: '⭐',
          accentColor: const Color(0xFFFFD700),
          gradient: const [Color(0xFFFFE066), Color(0xFFFFA500)],
        );

      case 2: // Coins (Random 1 to 10)
        final c = rng.nextInt(10) + 1; // 1-10 coins
        return FloatingCuriosityItem(
          id: 'coins_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.coins,
          coinsAmount: c,
          label: '+$c Coins!',
          sublabel: 'Currency',
          iconData: Icons.monetization_on_rounded,
          iconEmoji: '🪙',
          accentColor: const Color(0xFFFFB300),
          gradient: const [Color(0xFFFFCA28), Color(0xFFFF8F00)],
        );

      case 3: // $ Cash Currency (for Shop, $1.00 = 10 coins)
        return FloatingCuriosityItem(
          id: 'dollar_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.dollarCash,
          dollarAmount: 1.0,
          coinsAmount: 10,
          label: '+\$1.00 Shop \$!',
          sublabel: '10 Coins',
          iconData: Icons.attach_money_rounded,
          iconEmoji: '💵',
          accentColor: const Color(0xFF10B981),
          gradient: const [Color(0xFF34D399), Color(0xFF059669)],
        );

      case 4: // Bomb (hazard / level reset surprise)
        return FloatingCuriosityItem(
          id: 'bomb_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.bombHazard,
          label: 'BOOM! Reset',
          sublabel: 'Fresh Board',
          iconData: Icons.crisis_alert_rounded,
          iconEmoji: '💣',
          accentColor: const Color(0xFFEF4444),
          gradient: const [Color(0xFFFF5252), Color(0xFFB71C1C)],
        );

      case 5: // Interstitial Ad (Play icon, watch and earn +10 coins)
        return FloatingCuriosityItem(
          id: 'ad_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.interstitialAd,
          coinsAmount: 10,
          label: 'Ad: +10 🪙',
          sublabel: 'Watch Video',
          iconData: Icons.play_circle_fill_rounded,
          iconEmoji: '🎬',
          accentColor: const Color(0xFF8B5CF6),
          gradient: const [Color(0xFFA78BFA), Color(0xFF6D28D9)],
        );

      case 6: // Mystery Gift
        return FloatingCuriosityItem(
          id: 'gift_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.mysteryGift,
          coinsAmount: 10,
          pointsAmount: 50,
          label: 'Lucky Gift! 🎁',
          sublabel: 'Surprise Box',
          iconData: Icons.card_giftcard_rounded,
          iconEmoji: '🎁',
          accentColor: const Color(0xFFEC4899),
          gradient: const [Color(0xFFF472B6), Color(0xFFDB2777)],
        );

      default: // Combo Surge
        return FloatingCuriosityItem(
          id: 'surge_${DateTime.now().microsecondsSinceEpoch}',
          type: FloatingCuriosityType.feverMultiplier,
          pointsAmount: 50,
          label: 'Combo Surge! 🔥',
          sublabel: '+2x Multiplier',
          iconData: Icons.local_fire_department_rounded,
          iconEmoji: '🔥',
          accentColor: const Color(0xFFFF5722),
          gradient: const [Color(0xFFFF7043), Color(0xFFD84315)],
        );
    }
  }
}

/// An interactive, animated floating curiosity item that traverses across the screen.
///
/// Moves across the display for 2.5 to 3.5 seconds with wave-like floating physics.
/// Highly engaging and vibrant for teenagers in both light and dark modes.
class FloatingCuriosityWidget extends StatefulWidget {
  final FloatingCuriosityItem item;
  final ValueChanged<FloatingCuriosityItem> onTapped;
  final VoidCallback onDismissed;
  final Duration duration;
  final bool isDark;
  final double startYPercent;
  final bool leftToRight;

  const FloatingCuriosityWidget({
    super.key,
    required this.item,
    required this.onTapped,
    required this.onDismissed,
    this.duration = const Duration(milliseconds: 3200),
    this.isDark = true,
    this.startYPercent = 0.45,
    this.leftToRight = true,
  });

  @override
  State<FloatingCuriosityWidget> createState() => _FloatingCuriosityWidgetState();
}

class _FloatingCuriosityWidgetState extends State<FloatingCuriosityWidget>
    with TickerProviderStateMixin {
  late AnimationController _moveController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _isCollected = false;

  @override
  void initState() {
    super.initState();

    _moveController = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _moveController.forward().then((_) {
      if (mounted && !_isCollected) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _moveController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (_isCollected) return;
    _isCollected = true;
    EffectsService().heavyImpact();

    // Trigger callback
    widget.onTapped(widget.item);

    // Stop movement and dismiss
    _moveController.stop();
    _pulseController.stop();
    widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    const itemWidth = 148.0;
    const itemHeight = 48.0;

    final startX = widget.leftToRight ? -itemWidth - 10 : screenSize.width + 10;
    final endX = widget.leftToRight ? screenSize.width + 10 : -itemWidth - 10;
    final baseY = screenSize.height * widget.startYPercent.clamp(0.2, 0.75);

    return AnimatedBuilder(
      animation: _moveController,
      builder: (context, child) {
        final progress = _moveController.value;
        final currentX = startX + (endX - startX) * progress;
        // Float in a gentle vertical sine wave
        final waveY = math.sin(progress * math.pi * 3.5) * 22.0;
        final currentY = (baseY + waveY).clamp(80.0, screenSize.height - 140.0);

        return Positioned(
          left: currentX,
          top: currentY,
          child: ScaleTransition(
            scale: _pulseAnimation,
            child: child,
          ),
        );
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: Container(
          width: itemWidth,
          height: itemHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isDark
                  ? [
                      const Color(0xFF13172C).withValues(alpha: 0.94),
                      const Color(0xFF1E2442).withValues(alpha: 0.94),
                    ]
                  : [
                      Colors.white.withValues(alpha: 0.96),
                      const Color(0xFFF8FAFC).withValues(alpha: 0.96),
                    ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: widget.item.accentColor,
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.item.accentColor.withValues(
                  alpha: widget.isDark ? 0.45 : 0.35,
                ),
                blurRadius: 14,
                spreadRadius: 2,
                offset: const Offset(0, 3),
              ),
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: widget.isDark ? 0.4 : 0.12,
                ),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Glowing Icon Badge
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: widget.item.gradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.item.accentColor.withValues(alpha: 0.5),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    widget.item.iconData,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Title & Subtitle Labels
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: widget.isDark
                            ? Colors.white
                            : const Color(0xFF0F172A),
                        letterSpacing: 0.3,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      widget.item.sublabel,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: widget.item.accentColor,
                        letterSpacing: 0.4,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),

              // Tap Hand Cue Icon
              Icon(
                Icons.touch_app_rounded,
                size: 14,
                color: widget.isDark ? Colors.white54 : Colors.black45,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
