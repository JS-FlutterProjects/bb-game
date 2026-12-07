import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Data model for a single game-mode card in the arcade carousel.
class GameModeCardData {
  final String title;
  final String subtitle;
  final String? badge;
  final List<String>? perks;
  final String? iconAsset;
  final IconData? iconData;
  final List<Color> gradient;
  final Color bevelColor;
  final VoidCallback onTap;

  const GameModeCardData({
    required this.title,
    required this.subtitle,
    this.badge,
    this.perks,
    this.iconAsset,
    this.iconData,
    required this.gradient,
    required this.bevelColor,
    required this.onTap,
  });
}

/// An animated 3D arcade carousel displaying one centred game mode card with
/// previous and next cards visible in 3D perspective depth on both sides.
///
/// Designed with an immersive, tactile 3D gameplay console aesthetic:
/// - Chunky 3D extruded bevels and neon drop glows
/// - Dynamic 3D Y-axis perspective rotation and Z-depth pushback during swipe
/// - Diagonal specular glass gloss sheen
/// - Arcade HUD corner brackets and floating 3D block accents
/// - Tactile 3D "PLAY NOW" button with springy haptic press response
/// - Perfectly sized and centered with equal margins from surrounding widgets
class GameModeCarousel extends StatefulWidget {
  final List<GameModeCardData> cards;

  /// Optional initial page index (defaults to 0).
  final int initialIndex;

  /// Optional custom card height. If null, a responsive height is calculated.
  final double? cardHeight;

  const GameModeCarousel({
    super.key,
    required this.cards,
    this.initialIndex = 0,
    this.cardHeight,
  });

  @override
  State<GameModeCarousel> createState() => _GameModeCarouselState();
}

class _GameModeCarouselState extends State<GameModeCarousel>
    with SingleTickerProviderStateMixin {
  /// Large virtual count centered in the middle allows infinite scrolling
  /// in both directions.
  static const int _kVirtualPageCount = 10000;

  late final PageController _pageController;
  late int _currentVirtualPage;

  // Auto-advance timer (pauses when user interacts)
  Timer? _autoAdvanceTimer;
  static const _autoAdvanceDuration = Duration(seconds: 4);

  // Shimmer animation for the active card's border highlight
  late final AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    final cardCount = widget.cards.isEmpty ? 1 : widget.cards.length;
    final midBase =
        (_kVirtualPageCount ~/ 2) - ((_kVirtualPageCount ~/ 2) % cardCount);
    _currentVirtualPage = midBase + widget.initialIndex;

    _pageController = PageController(
      viewportFraction: 0.74,
      initialPage: _currentVirtualPage,
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _startAutoAdvance();
  }

  @override
  void dispose() {
    _autoAdvanceTimer?.cancel();
    _shimmerController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Auto-advance controls
  // ---------------------------------------------------------------------------
  void _startAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = Timer.periodic(_autoAdvanceDuration, (_) {
      if (!_pageController.hasClients || widget.cards.isEmpty) return;
      _pageController.nextPage(
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _resetAutoAdvance() {
    _startAutoAdvance();
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    if (widget.cards.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.of(context).size.height;
    // Balanced 3D arcade card height: compact, non-overwhelming, covers screen gracefully
    final cardHeight = widget.cardHeight ??
        (screenHeight * 0.28).clamp(200.0, 260.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: cardHeight + 18, // headroom for 3D bevel & perspective tilt
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollStartNotification) {
                _autoAdvanceTimer?.cancel();
              } else if (notification is ScrollEndNotification) {
                _resetAutoAdvance();
              }
              return false;
            },
            child: PageView.builder(
              controller: _pageController,
              itemCount: _kVirtualPageCount,
              onPageChanged: (page) {
                if (_currentVirtualPage != page) {
                  setState(() {
                    _currentVirtualPage = page;
                  });
                }
              },
              physics: const BouncingScrollPhysics(),
              itemBuilder: (context, virtualIndex) {
                final realIndex = virtualIndex % widget.cards.length;
                return AnimatedBuilder(
                  animation: _pageController,
                  builder: (context, child) {
                    double pageOffset = 0;
                    if (_pageController.position.haveDimensions) {
                      pageOffset =
                          (_pageController.page ??
                              _currentVirtualPage.toDouble()) -
                          virtualIndex;
                    } else {
                      pageOffset =
                          (_currentVirtualPage - virtualIndex).toDouble();
                    }

                    // Authentic 3D arcade barrel carousel transformations
                    final isCenter = pageOffset.abs() < 0.02;
                    final scale =
                        (1.0 - (pageOffset.abs() * 0.14)).clamp(0.85, 1.0);
                    final opacity =
                        (1.0 - (pageOffset.abs() * 0.35)).clamp(0.55, 1.0);
                    final rotationY = pageOffset * -0.16;
                    final translateY = pageOffset.abs() * 8.0;

                    final transform = Matrix4.identity()
                      ..rotateY(rotationY)
                      ..scaleByDouble(scale, scale, 1.0, 1.0)
                      ..translateByDouble(0.0, translateY, 0.0, 1.0);

                    return Transform(
                      alignment: Alignment.center,
                      transform: transform,
                      child: Opacity(
                        opacity: opacity,
                        child: _CarouselCard(
                          data: widget.cards[realIndex],
                          isActive: isCenter,
                          shimmerAnimation: _shimmerController,
                          height: cardHeight,
                          isDark: isDark,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Arcade Status Dots Indicator
        _buildIndicator(isDark),
      ],
    );
  }

  Widget _buildIndicator(bool isDark) {
    final realIndex = _currentVirtualPage % widget.cards.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(widget.cards.length, (index) {
        final isActive = index == realIndex;
        return GestureDetector(
          key: ValueKey('carousel_indicator_$index'),
          onTap: () {
            final diff = index - realIndex;
            final targetPage = _currentVirtualPage + diff;
            setState(() {
              _currentVirtualPage = targetPage;
            });
            _pageController.animateToPage(
              targetPage,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOutCubic,
            );
          },
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            width: isActive ? 24 : 8,
            height: 7,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: isActive
                  ? widget.cards[index].gradient.first
                  : (isDark
                      ? Colors.white.withValues(alpha: 0.22)
                      : Colors.black.withValues(alpha: 0.16)),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: widget.cards[index].gradient.first.withValues(
                          alpha: 0.65,
                        ),
                        blurRadius: 7,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}

// =============================================================================
// _CarouselCard – 3D arcade game card with gloss, bevel & tactile feedback
// =============================================================================
class _CarouselCard extends StatefulWidget {
  final GameModeCardData data;
  final bool isActive;
  final Animation<double> shimmerAnimation;
  final double height;
  final bool isDark;

  const _CarouselCard({
    required this.data,
    required this.isActive,
    required this.shimmerAnimation,
    required this.height,
    required this.isDark,
  });

  @override
  State<_CarouselCard> createState() => _CarouselCardState();
}

class _CarouselCardState extends State<_CarouselCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  late final Animation<double> _pressScale;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 160),
    );
    _pressScale = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _pressController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;

    return GestureDetector(
      key: ValueKey('game_mode_card_${data.title}'),
      behavior: HitTestBehavior.opaque,
      onTap: data.onTap,
      onTapDown: (_) => _pressController.forward(),
      onTapUp: (_) => _pressController.reverse(),
      onTapCancel: () => _pressController.reverse(),
      child: AnimatedBuilder(
        animation: _pressScale,
        builder: (context, child) => Transform.scale(
          scale: _pressScale.value,
          child: child,
        ),
        child: AnimatedBuilder(
          animation: widget.shimmerAnimation,
          builder: (context, child) {
            return Container(
              height: widget.height,
              margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: data.gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: widget.isActive
                      ? _shimmerBorderColor(widget.shimmerAnimation.value)
                      : Colors.white.withValues(alpha: 0.25),
                  width: widget.isActive ? 2.2 : 1.2,
                ),
                boxShadow: [
                  // 3D Extruded Bevel bottom lip
                  BoxShadow(
                    color: data.bevelColor,
                    offset: const Offset(0, 6),
                    blurRadius: 0,
                  ),
                  // Outer neon glow
                  BoxShadow(
                    color: data.gradient.first.withValues(
                      alpha: widget.isActive ? 0.45 : 0.18,
                    ),
                    blurRadius: widget.isActive ? 16 : 8,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: child,
            );
          },
          child: _buildCardContent(data),
        ),
      ),
    );
  }

  Color _shimmerBorderColor(double t) {
    final phase = (t * 2 * math.pi);
    final glow = (math.sin(phase) + 1) / 2;
    return Color.lerp(
      Colors.white.withValues(alpha: 0.40),
      Colors.white.withValues(alpha: 0.95),
      glow,
    )!;
  }

  Widget _buildCardContent(GameModeCardData data) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(21),
      child: Stack(
        children: [
          // 3D Glass Specular Sheen (diagonal light reflection)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: widget.height * 0.48,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.24),
                    Colors.white.withValues(alpha: 0.05),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),

          // Isometric floating 3D block accents (gameplay vibe)
          Positioned(
            top: -12,
            right: -12,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                    width: 1,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -10,
            left: -10,
            child: Transform.rotate(
              angle: math.pi / 6,
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),

          // Corner HUD Tech Bracket Markers (Game UI)
          Positioned(
            top: 8,
            left: 10,
            child: Text(
              '◤',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Positioned(
            bottom: 8,
            right: 10,
            child: Text(
              '◢',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Centered Content
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Arcade Badge Pill at top
                    if (data.badge != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.32),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 0.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.15),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          data.badge!,
                          style: const TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),

                    // 3D Game Icon Container
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: data.iconAsset != null
                          ? Image.asset(data.iconAsset!, width: 30, height: 30)
                          : Icon(
                              data.iconData ?? Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                    ),
                    const SizedBox(height: 6),

                    // Game Title
                    Text(
                      data.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1.0,
                        shadows: [
                          Shadow(
                            color: Colors.black45,
                            offset: Offset(0, 2),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),

                    // Subtitle / Level description
                    Text(
                      data.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.90),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),

                    // 3D Tactile "PLAY NOW" Button
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          // 3D Bevel lip on button
                          BoxShadow(
                            color: data.bevelColor.withValues(alpha: 0.8),
                            offset: const Offset(0, 3),
                            blurRadius: 0,
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            color: data.gradient.last,
                            size: 16,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'PLAY NOW',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                              color: data.gradient.last,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
