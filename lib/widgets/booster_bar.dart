import 'package:flutter/material.dart';
import '../services/services.dart';

/// Represents a single weaponized booster definition.
class BoosterDefinition {
  final String id;
  final String label;
  final IconData icon;
  final Color activeColor;
  final Color glowColor;
  final String instruction;

  const BoosterDefinition({
    required this.id,
    required this.label,
    required this.icon,
    required this.activeColor,
    required this.glowColor,
    required this.instruction,
  });
}

/// High-tactile weaponized booster bar with count badges, pulsing armed indicator,
/// and responsive layout for phone and tablet.
class BoosterBar extends StatefulWidget {
  final Map<String, int> inventory;
  final String? activeBooster;
  final String? highlightedBooster;
  final ValueChanged<String> onSelectBooster;
  final VoidCallback onShuffle;
  final bool isDark;

  const BoosterBar({
    super.key,
    required this.inventory,
    required this.activeBooster,
    this.highlightedBooster,
    required this.onSelectBooster,
    required this.onShuffle,
    required this.isDark,
  });

  static const List<BoosterDefinition> boosters = [
    BoosterDefinition(
      id: 'bomb',
      label: 'Bomb 3x3',
      icon: Icons.whatshot_rounded,
      activeColor: Color(0xFFFF5722),
      glowColor: Color(0xFFFF9800),
      instruction: 'Tap any cell to detonate a 3x3 shockwave blast!',
    ),
    BoosterDefinition(
      id: 'lightning',
      label: 'Laser Wipe',
      icon: Icons.electric_bolt_rounded,
      activeColor: Color(0xFF00E5FF),
      glowColor: Color(0xFF00B0FF),
      instruction: 'Tap any cell to trigger a cross row & column laser wipe!',
    ),
    BoosterDefinition(
      id: 'hammer',
      label: 'Hammer',
      icon: Icons.gavel_rounded,
      activeColor: Color(0xFF10B981),
      glowColor: Color(0xFF34D399),
      instruction: 'Tap a single block to smash it into dust!',
    ),
    BoosterDefinition(
      id: 'shuffle',
      label: 'Shuffle',
      icon: Icons.shuffle_rounded,
      activeColor: Color(0xFFA855F7),
      glowColor: Color(0xFFC084FC),
      instruction: 'Redeals 3 fresh playable pieces into the tray!',
    ),
  ];

  @override
  State<BoosterBar> createState() => _BoosterBarState();
}

class _BoosterBarState extends State<BoosterBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  double _shuffleRotation = 0.0;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _handleShuffleTap() {
    setState(() {
      _shuffleRotation += 1.0;
    });
    EffectsService().mediumImpact();
    widget.onShuffle();
  }

  @override
  Widget build(BuildContext context) {
    final activeDef = widget.activeBooster != null
        ? BoosterBar.boosters.cast<BoosterDefinition?>().firstWhere(
            (b) => b?.id == widget.activeBooster,
            orElse: () => null,
          )
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Helper instruction ribbon when a booster is armed
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 200),
          crossFadeState: activeDef != null
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            margin: const EdgeInsets.only(bottom: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  (activeDef?.activeColor ?? Colors.amber).withValues(
                    alpha: 0.85,
                  ),
                  (activeDef?.glowColor ?? Colors.orange).withValues(
                    alpha: 0.85,
                  ),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: (activeDef?.glowColor ?? Colors.orange).withValues(
                    alpha: 0.4,
                  ),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  activeDef?.icon ?? Icons.flash_on,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    activeDef?.instruction ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => widget.onSelectBooster(''),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.white,
                      size: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
          secondChild: const SizedBox.shrink(),
        ),

        // Main Weapon Booster Row
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          decoration: BoxDecoration(
            color: widget.isDark
                ? const Color(0xFF131826)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: widget.isDark
                  ? const Color(0xFF232D42)
                  : const Color(0xFFCBD5E1),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                  alpha: widget.isDark ? 0.35 : 0.08,
                ),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: BoosterBar.boosters.map((b) {
              final count = widget.inventory[b.id] ?? 0;
              final isArmed = widget.activeBooster == b.id;
              final isHighlighted = widget.highlightedBooster == b.id;
              final hasUses = count > 0;
              final isShuffle = b.id == 'shuffle';

              Widget buttonContent = Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 68,
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: isArmed || isHighlighted
                          ? LinearGradient(
                              colors: [
                                b.activeColor.withValues(alpha: 0.35),
                                b.glowColor.withValues(alpha: 0.2),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            )
                          : hasUses
                          ? (widget.isDark
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF1E2638),
                                      Color(0xFF181F2E),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  )
                                : const LinearGradient(
                                    colors: [Colors.white, Color(0xFFF8FAFC)],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ))
                          : null,
                      color: hasUses
                          ? null
                          : (widget.isDark
                                ? const Color(0xFF141923).withValues(alpha: 0.6)
                                : Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isArmed || isHighlighted
                            ? b.activeColor
                            : hasUses
                            ? (widget.isDark
                                  ? const Color(0xFF2E3B55)
                                  : const Color(0xFFE2E8F0))
                            : Colors.transparent,
                        width: isArmed || isHighlighted ? 2.0 : 1.0,
                      ),
                      boxShadow: isArmed || isHighlighted
                          ? [
                              BoxShadow(
                                color: b.glowColor.withValues(alpha: 0.45),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ]
                          : (hasUses
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.08,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isShuffle)
                          AnimatedRotation(
                            turns: _shuffleRotation,
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutBack,
                            child: Icon(
                              b.icon,
                              color: hasUses
                                  ? b.activeColor
                                  : Colors.grey.shade500,
                              size: 24,
                            ),
                          )
                        else
                          Icon(
                            b.icon,
                            color: hasUses
                                ? b.activeColor
                                : Colors.grey.shade500,
                            size: 24,
                          ),
                        const SizedBox(height: 3),
                        Text(
                          b.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: hasUses
                                ? (widget.isDark
                                      ? Colors.white
                                      : const Color(0xFF1E293B))
                                : Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Tactile Count Badge
                  Positioned(
                    top: -6,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        gradient: hasUses
                            ? LinearGradient(
                                colors: [b.activeColor, b.glowColor],
                              )
                            : LinearGradient(
                                colors: [
                                  Colors.grey.shade600,
                                  Colors.grey.shade700,
                                ],
                              ),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: widget.isDark
                              ? const Color(0xFF131826)
                              : Colors.white,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (hasUses ? b.glowColor : Colors.black)
                                .withValues(alpha: 0.4),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ),
                ],
              );

              if (isArmed || isHighlighted) {
                buttonContent = ScaleTransition(
                  scale: _pulseAnimation,
                  child: buttonContent,
                );
              }

              return GestureDetector(
                onTap: () {
                  if (!hasUses) {
                    EffectsService().lightImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('No ${b.label} boosters left!'),
                        duration: const Duration(seconds: 1),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                    return;
                  }
                  if (isShuffle) {
                    _handleShuffleTap();
                  } else {
                    EffectsService().selectionClick();
                    widget.onSelectBooster(isArmed ? '' : b.id);
                  }
                },
                child: buttonContent,
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
