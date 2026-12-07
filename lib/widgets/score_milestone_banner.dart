import 'package:flutter/material.dart';

/// The visual configuration for a 100-mark milestone tier
class ScoreMilestoneConfig {
  final int milestone;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradientColors;
  final Color shadowColor;
  final Color badgeTextColor;

  const ScoreMilestoneConfig({
    required this.milestone,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradientColors,
    required this.shadowColor,
    required this.badgeTextColor,
  });

  /// Factory to get distinct tier visuals based on the 100-mark score
  factory ScoreMilestoneConfig.forMilestone(int score) {
    if (score < 200) {
      // 100 marks - Bronze Century
      return const ScoreMilestoneConfig(
        milestone: 100,
        title: 'CENTURY STRIKE!',
        subtitle: '100 Marks Milestone Reached',
        icon: Icons.bolt_rounded,
        gradientColors: [Color(0xFFD97706), Color(0xFFF59E0B)],
        shadowColor: Color(0xFFB45309),
        badgeTextColor: Color(0xFFFEF3C7),
      );
    } else if (score < 300) {
      // 200 marks - Silver Double Strike
      return const ScoreMilestoneConfig(
        milestone: 200,
        title: 'DOUBLE CENTURY!',
        subtitle: '200 Marks Milestone Reached',
        icon: Icons.stars_rounded,
        gradientColors: [Color(0xFF0284C7), Color(0xFF38BDF8)],
        shadowColor: Color(0xFF0369A1),
        badgeTextColor: Color(0xFFE0F2FE),
      );
    } else if (score < 400) {
      // 300 marks - Golden Triple Threat
      return const ScoreMilestoneConfig(
        milestone: 300,
        title: 'TRIPLE THREAT!',
        subtitle: '300 Marks Milestone Reached',
        icon: Icons.local_fire_department_rounded,
        gradientColors: [Color(0xFFEA580C), Color(0xFFFBBF24)],
        shadowColor: Color(0xFFC2410C),
        badgeTextColor: Color(0xFFFFFBEB),
      );
    } else if (score < 500) {
      // 400 marks - Neon Violet Quad Master
      return const ScoreMilestoneConfig(
        milestone: 400,
        title: 'QUAD MASTER!',
        subtitle: '400 Marks Milestone Reached',
        icon: Icons.military_tech_rounded,
        gradientColors: [Color(0xFF7C3AED), Color(0xFFC084FC)],
        shadowColor: Color(0xFF5B21B6),
        badgeTextColor: Color(0xFFF3E8FF),
      );
    } else if (score < 600) {
      // 500 marks - Diamond Crystal Half Thousand
      return const ScoreMilestoneConfig(
        milestone: 500,
        title: 'HALF THOUSAND!',
        subtitle: '500 Marks Diamond League',
        icon: Icons.diamond_rounded,
        gradientColors: [Color(0xFF0D9488), Color(0xFF2DD4BF)],
        shadowColor: Color(0xFF0F766E),
        badgeTextColor: Color(0xFFCCFBF1),
      );
    } else if (score < 1000) {
      // 600-900 marks - Emerald Cyber Rush
      return ScoreMilestoneConfig(
        milestone: score,
        title: '$score SCORE RUSH!',
        subtitle: 'Unstoppable Momentum!',
        icon: Icons.workspace_premium_rounded,
        gradientColors: const [Color(0xFF059669), Color(0xFF34D399)],
        shadowColor: const Color(0xFF047857),
        badgeTextColor: const Color(0xFFD1FAE5),
      );
    } else if (score < 1100) {
      // 1000 marks - Grandmaster Supreme
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'GRANDMASTER $score!',
        subtitle: '1,000 Marks Crown Achievement!',
        icon: Icons.emoji_events_rounded,
        gradientColors: const [Color(0xFFBE123C), Color(0xFFF59E0B)],
        shadowColor: const Color(0xFF9F1239),
        badgeTextColor: const Color(0xFFFFFBEB),
      );
    } else if (score < 1200) {
      // 1100 marks - Mythic Shockwave
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'MYTHIC SHOCKWAVE!',
        subtitle: '1,100 Marks Shockwave Master!',
        icon: Icons.flash_on_rounded,
        gradientColors: const [Color(0xFF06B6D4), Color(0xFF8B5CF6)],
        shadowColor: const Color(0xFF0891B2),
        badgeTextColor: const Color(0xFFCFFAFE),
      );
    } else if (score < 1300) {
      // 1200 marks - Cosmic Voyager
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'COSMIC VOYAGER!',
        subtitle: '1,200 Marks Galaxy Class!',
        icon: Icons.public_rounded,
        gradientColors: const [Color(0xFF4F46E5), Color(0xFFEC4899)],
        shadowColor: const Color(0xFF4338CA),
        badgeTextColor: const Color(0xFFEDE9FE),
      );
    } else if (score < 1400) {
      // 1300 marks - Titan of Blocks
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'TITAN OF BLOCKS!',
        subtitle: '1,300 Marks Colossal Power!',
        icon: Icons.shield_rounded,
        gradientColors: const [Color(0xFF0284C7), Color(0xFFF97316)],
        shadowColor: const Color(0xFF0369A1),
        badgeTextColor: const Color(0xFFE0F2FE),
      );
    } else if (score < 1500) {
      // 1400 marks - Apex Transcendent
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'APEX TRANSCENDENT!',
        subtitle: '1,400 Marks Beyond Limits!',
        icon: Icons.auto_awesome_rounded,
        gradientColors: const [Color(0xFF9333EA), Color(0xFF10B981)],
        shadowColor: const Color(0xFF7E22CE),
        badgeTextColor: const Color(0xFFF3E8FF),
      );
    } else if (score < 1600) {
      // 1500 marks - Divine Demigod
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'DIVINE DEMIGOD!',
        subtitle: '1,500 Marks Half-God Status!',
        icon: Icons.military_tech_rounded,
        gradientColors: const [Color(0xFFF59E0B), Color(0xFFFEF08A), Color(0xFFD97706)],
        shadowColor: const Color(0xFFB45309),
        badgeTextColor: const Color(0xFFFFFBEB),
      );
    } else if (score < 1700) {
      // 1600 marks - Celestial Overlord
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'CELESTIAL OVERLORD!',
        subtitle: '1,600 Marks Supernova Force!',
        icon: Icons.cyclone_rounded,
        gradientColors: const [Color(0xFFE11D48), Color(0xFFA855F7)],
        shadowColor: const Color(0xFFBE123C),
        badgeTextColor: const Color(0xFFFFE4E6),
      );
    } else if (score < 1800) {
      // 1700 marks - Infinity Champion
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'INFINITY CHAMPION!',
        subtitle: '1,700 Marks Endless Dominance!',
        icon: Icons.all_inclusive_rounded,
        gradientColors: const [Color(0xFF14B8A6), Color(0xFF6366F1), Color(0xFFD946EF)],
        shadowColor: const Color(0xFF0F766E),
        badgeTextColor: const Color(0xFFCCFBF1),
      );
    } else if (score < 1900) {
      // 1800 marks - Eternal Phoenix
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'ETERNAL PHOENIX!',
        subtitle: '1,800 Marks Immortal Fire!',
        icon: Icons.whatshot_rounded,
        gradientColors: const [Color(0xFFEA580C), Color(0xFFE11D48)],
        shadowColor: const Color(0xFFC2410C),
        badgeTextColor: const Color(0xFFFFEDD5),
      );
    } else if (score < 2000) {
      // 1900 marks - Godlike Prodigy
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'GODLIKE PRODIGY!',
        subtitle: '1,900 Marks Divine Perfection!',
        icon: Icons.workspace_premium_rounded,
        gradientColors: const [Color(0xFFEAB308), Color(0xFF38BDF8)],
        shadowColor: const Color(0xFFCA8A04),
        badgeTextColor: const Color(0xFFFEF9C3),
      );
    } else {
      // 2000+ marks - Immortal Untouchable Multiverse Legend
      return ScoreMilestoneConfig(
        milestone: score,
        title: 'IMMORTAL LEGEND $score!',
        subtitle: 'Multiverse Hall of Fame Mastery!',
        icon: Icons.diamond_rounded,
        gradientColors: const [Color(0xFFFF007A), Color(0xFF7928CA), Color(0xFF00DFD8)],
        shadowColor: const Color(0xFF7928CA),
        badgeTextColor: const Color(0xFFFFFFFF),
      );
    }
  }
}

/// Floating celebratory overlay for each 100-mark milestone achievement
class ScoreMilestoneBanner extends StatefulWidget {
  final int milestone;
  final VoidCallback onDismissed;

  const ScoreMilestoneBanner({
    super.key,
    required this.milestone,
    required this.onDismissed,
  });

  @override
  State<ScoreMilestoneBanner> createState() => _ScoreMilestoneBannerState();
}

class _ScoreMilestoneBannerState extends State<ScoreMilestoneBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _shimmerAnimation;
  late Animation<double> _rotateAnimation;
  late ScoreMilestoneConfig _config;

  @override
  void initState() {
    super.initState();
    _config = ScoreMilestoneConfig.forMilestone(widget.milestone);

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    // Elastic pop in 0.0 - 0.25
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.3, end: 1.1)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.1, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.8)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
    ]).animate(_controller);

    // Gentle upward float
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: const Offset(0, -0.2),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    // Shimmer beam sweep across card
    _shimmerAnimation = Tween<double>(begin: -1.2, end: 2.2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.85, curve: Curves.easeInOut),
      ),
    );

    // Continuous rotation for icon aura
    _rotateAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_controller);

    // Fade out towards the end
    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 65,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0),
        weight: 20,
      ),
    ]).animate(_controller);

    _controller.forward().then((_) {
      if (mounted) {
        widget.onDismissed();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: SlideTransition(
          position: _slideAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: FadeTransition(
              opacity: _opacityAnimation,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // Shimmer card container
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 24),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: _config.gradientColors,
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.5),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _config.shadowColor.withValues(alpha: 0.65),
                              blurRadius: 24,
                              spreadRadius: 3,
                              offset: const Offset(0, 6),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Stack(
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Rotating halo badge icon
                                  Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      RotationTransition(
                                        turns: _rotateAnimation,
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white.withValues(alpha: 0.4),
                                              width: 1.5,
                                            ),
                                            gradient: SweepGradient(
                                              colors: [
                                                Colors.white.withValues(alpha: 0.6),
                                                Colors.transparent,
                                                Colors.white.withValues(alpha: 0.4),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.all(9),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.25),
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          _config.icon,
                                          size: 26,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              _config.title,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 15,
                                                letterSpacing: 0.8,
                                                shadows: [
                                                  Shadow(
                                                    color: Colors.black45,
                                                    blurRadius: 4,
                                                    offset: Offset(0, 1),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withValues(alpha: 0.3),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '+${widget.milestone}',
                                                style: TextStyle(
                                                  color: _config.badgeTextColor,
                                                  fontWeight: FontWeight.w900,
                                                  fontSize: 11,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          _config.subtitle,
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.95),
                                            fontWeight: FontWeight.w600,
                                            fontSize: 11,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              // Diagonal Shimmer Light Sweep
                              Positioned.fill(
                                child: FractionalTranslation(
                                  translation: Offset(_shimmerAnimation.value, 0),
                                  child: Container(
                                    width: 60,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withValues(alpha: 0.28),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.0, 0.5, 1.0],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
