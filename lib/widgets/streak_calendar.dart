import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/player_provider.dart';
import '../services/services.dart';
import '../models/models.dart';
import '../utils/app_theme.dart';

class StreakRewardItem {
  final int day;
  final String title;
  final String rewardDescription;
  final IconData icon;
  final Color accentColor;
  final int coins;
  final String? boosterType;

  const StreakRewardItem({
    required this.day,
    required this.title,
    required this.rewardDescription,
    required this.icon,
    required this.accentColor,
    required this.coins,
    this.boosterType,
  });
}

/// 7-Day Progressive Streak Calendar modal with Day 7 Gold Mystery Chest.
class StreakCalendarModal extends ConsumerStatefulWidget {
  const StreakCalendarModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const StreakCalendarModal(),
    );
  }

  static const List<StreakRewardItem> rewards = [
    StreakRewardItem(
      day: 1,
      title: 'Day 1',
      rewardDescription: '+50 Coins',
      icon: Icons.monetization_on_rounded,
      accentColor: Color(0xFFFFB300),
      coins: 50,
    ),
    StreakRewardItem(
      day: 2,
      title: 'Day 2',
      rewardDescription: '+1 Hammer',
      icon: Icons.gavel_rounded,
      accentColor: Color(0xFF10B981),
      coins: 20,
      boosterType: 'hammer',
    ),
    StreakRewardItem(
      day: 3,
      title: 'Day 3',
      rewardDescription: '+100 Coins',
      icon: Icons.monetization_on_rounded,
      accentColor: Color(0xFFFF9800),
      coins: 100,
    ),
    StreakRewardItem(
      day: 4,
      title: 'Day 4',
      rewardDescription: '+1 Bomb 3x3',
      icon: Icons.whatshot_rounded,
      accentColor: Color(0xFFFF5722),
      coins: 30,
      boosterType: 'bomb',
    ),
    StreakRewardItem(
      day: 5,
      title: 'Day 5',
      rewardDescription: '+150 Coins',
      icon: Icons.monetization_on_rounded,
      accentColor: Color(0xFFF59E0B),
      coins: 150,
    ),
    StreakRewardItem(
      day: 6,
      title: 'Day 6',
      rewardDescription: '+1 Laser Wipe',
      icon: Icons.electric_bolt_rounded,
      accentColor: Color(0xFF00E5FF),
      coins: 40,
      boosterType: 'lightning',
    ),
    StreakRewardItem(
      day: 7,
      title: 'Day 7',
      rewardDescription: 'GOLD CHEST!\n+300 Coins & Boosters',
      icon: Icons.card_giftcard_rounded,
      accentColor: Color(0xFFFFD700),
      coins: 300,
      boosterType: 'shuffle',
    ),
  ];

  @override
  ConsumerState<StreakCalendarModal> createState() =>
      _StreakCalendarModalState();
}

class _StreakCalendarModalState extends ConsumerState<StreakCalendarModal> {
  bool _claimedToday = false;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    _checkTodayStatus();
  }

  void _checkTodayStatus() {
    final storage = StorageService();
    final today = AdEconomy.dayKey(DateTime.now());
    final lastClaimed = storage.getDailyLoginBonusDay();
    setState(() {
      _claimedToday = (lastClaimed == today);
    });
  }

  Future<void> _claimReward(int currentStreakDay) async {
    if (_claimedToday || _claiming) return;
    setState(() => _claiming = true);

    EffectsService().heavyImpact();
    final storage = StorageService();
    final today = AdEconomy.dayKey(DateTime.now());
    await storage.setDailyLoginBonusDay(today);

    final rewardIndex =
        (currentStreakDay - 1) % StreakCalendarModal.rewards.length;
    final reward = StreakCalendarModal.rewards[rewardIndex];

    final playerNotifier = ref.read(playerProvider.notifier);
    await playerNotifier.addCoins(reward.coins);

    if (reward.boosterType != null) {
      await storage.addPowerUp(reward.boosterType!, 1);
    }
    if (reward.day == 7) {
      // Day 7 extra bonus
      await storage.addPowerUp('bomb', 1);
      await storage.addPowerUp('shuffle', 1);
    }

    setState(() {
      _claimedToday = true;
      _claiming = false;
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '🎉 Claimed Day ${reward.day}: ${reward.rewardDescription}!',
          ),
          backgroundColor: Colors.amber.shade800,
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final streak = player.currentStreak;
    final currentStreakDay = streak > 0 ? ((streak - 1) % 7) + 1 : 1;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131826) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 30,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6D00), Color(0xFFFFAB00)],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.local_fire_department_rounded,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '7-Day Streak Calendar',
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : AppColors.textPrimaryLight,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        '$streak Day Streak Active!',
                        style: const TextStyle(
                          color: Color(0xFFFF9100),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(
                  Icons.close_rounded,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // 7 Days Grid: 3 columns for Days 1-6, full width for Day 7 Gold Chest
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.95,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final item = StreakCalendarModal.rewards[index];
              final isCompleted = item.day < currentStreakDay;
              final isToday = item.day == currentStreakDay;

              return _buildDayCard(item, isCompleted, isToday, isDark);
            },
          ),
          const SizedBox(height: 8),

          // Day 7 Gold Chest Card
          _buildDay7Card(
            StreakCalendarModal.rewards[6],
            7 < currentStreakDay,
            7 == currentStreakDay,
            isDark,
          ),
          const SizedBox(height: 20),

          // Claim CTA Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _claimedToday
                  ? null
                  : () => _claimReward(currentStreakDay),
              icon: Icon(
                _claimedToday
                    ? Icons.check_circle_rounded
                    : Icons.card_giftcard_rounded,
                size: 22,
              ),
              label: Text(
                _claimedToday
                    ? 'CLAIMED TODAY'
                    : 'CLAIM DAY $currentStreakDay REWARD',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF9800),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayCard(
    StreakRewardItem item,
    bool isCompleted,
    bool isToday,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isToday
            ? item.accentColor.withValues(alpha: isDark ? 0.2 : 0.12)
            : (isDark ? const Color(0xFF1E2436) : const Color(0xFFF8FAFC)),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isToday
              ? item.accentColor
              : (isDark ? const Color(0xFF283248) : const Color(0xFFE2E8F0)),
          width: isToday ? 2.0 : 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isToday
                      ? item.accentColor
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
              if (isCompleted || (isToday && _claimedToday))
                const Icon(
                  Icons.check_circle,
                  color: Color(0xFF10B981),
                  size: 14,
                )
              else if (isToday)
                const Icon(
                  Icons.star_rounded,
                  color: Color(0xFFFF9800),
                  size: 14,
                )
              else
                Icon(Icons.lock_outline, color: Colors.grey.shade500, size: 12),
            ],
          ),
          const Spacer(),
          Icon(item.icon, color: item.accentColor, size: 28),
          const Spacer(),
          Text(
            item.rewardDescription,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDay7Card(
    StreakRewardItem item,
    bool isCompleted,
    bool isToday,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF3B2A08), const Color(0xFF1F1706)]
              : [const Color(0xFFFEF3C7), const Color(0xFFFDE68A)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFFFD700),
          width: isToday ? 2.5 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFD700).withValues(alpha: 0.25),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD700).withValues(alpha: 0.4),
                  blurRadius: 8,
                ),
              ],
            ),
            child: const Icon(
              Icons.card_giftcard_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Text(
                      'DAY 7: GOLD MYSTERY CHEST',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFD97706),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '+300 Coins, Bomb & Shuffle Boosters!',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          if (isCompleted || (isToday && _claimedToday))
            const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF10B981),
              size: 24,
            )
          else
            const Icon(Icons.lock_rounded, color: Color(0xFFD97706), size: 20),
        ],
      ),
    );
  }
}
