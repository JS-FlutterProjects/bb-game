import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import '../utils/block_colors.dart';
import '../utils/game_theme_config.dart';

/// Conversion rate constant: $1.00 = 10 coins
const int kCoinsPerDollar = 10;

/// Convert coins to dollar amount
double coinsToDollars(int coins) => coins / kCoinsPerDollar;

/// Format coins into a currency string (e.g. 15 coins -> "$1.50")
String formatCoinsToDollars(int coins) =>
    '\$${(coins / kCoinsPerDollar).toStringAsFixed(2)}';

/// Format a price tag displaying both dollars and coins (e.g. "$3.00 (30 🪙)")
String formatPriceTag(int coins) {
  if (coins <= 0) return 'Free';
  return '${formatCoinsToDollars(coins)} ($coins 🪙)';
}

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, int> _powerInventory = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _reloadInventory();
  }

  Future<void> _reloadInventory() async {
    final storage = StorageService();
    await storage.initialize();
    if (!mounted) return;
    setState(() => _powerInventory = storage.getPowerUpInventory());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _watchAdForCoins({
    String? promptItemName,
    int? promptItemCoinCost,
  }) async {
    final granted = await BlockStreakAdManager.instance.showRewardedCoinsFlow(
      context: context,
      onGrantCoins: (c) => ref.read(playerProvider.notifier).addCoins(c),
    );

    if (granted != null && mounted) {
      final updatedCoins = ref.read(playerProvider).coins;
      final dollarsEarned = granted / kCoinsPerDollar;
      final canNowAfford =
          promptItemCoinCost != null && updatedCoins >= promptItemCoinCost;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  canNowAfford
                      ? '+$granted coins earned (+\$${dollarsEarned.toStringAsFixed(2)})! You can now afford $promptItemName!'
                      : '+$granted coins earned (+\$${dollarsEarned.toStringAsFixed(2)})! Balance: $updatedCoins coins (≈ ${formatCoinsToDollars(updatedCoins)})',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  /// Displays a dialog when user attempts to buy an item without enough coins
  void _showInsufficientCoinsDialog({
    required String itemName,
    required int coinPrice,
    required int userCoins,
    required VoidCallback onWatchAd,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dollarPrice = coinPrice / kCoinsPerDollar;
    final userDollars = userCoins / kCoinsPerDollar;
    final neededCoins = coinPrice - userCoins;
    final neededDollars = neededCoins / kCoinsPerDollar;

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: isDark
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
                  : const Color(0xFFD97706).withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.monetization_on_rounded,
                  color: Colors.amber,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Need More Coins?',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'You do not have enough coins to purchase $itemName.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 14),
              // Price comparison breakdown
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF0F172A)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFCBD5E1),
                  ),
                ),
                child: Column(
                  children: [
                    _buildDialogStatRow(
                      label: 'Item Price',
                      value:
                          '\$${dollarPrice.toStringAsFixed(2)} ($coinPrice 🪙)',
                      valueColor: isDark
                          ? const Color(0xFF38BDF8)
                          : const Color(0xFF0284C7),
                      isDark: isDark,
                    ),
                    const Divider(height: 16),
                    _buildDialogStatRow(
                      label: 'Your Balance',
                      value:
                          '\$${userDollars.toStringAsFixed(2)} ($userCoins 🪙)',
                      valueColor: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                      isDark: isDark,
                    ),
                    const Divider(height: 16),
                    _buildDialogStatRow(
                      label: 'Coins Needed',
                      value:
                          '+$neededCoins 🪙 (≈ \$${neededDollars.toStringAsFixed(2)})',
                      valueColor: isDark
                          ? const Color(0xFFF87171)
                          : const Color(0xFFDC2626),
                      isBold: true,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Conversion explanation box
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: isDark ? 0.12 : 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Colors.amber,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Exchange Rate: \$1.00 = 10 Coins. Watch videos to get free coins!',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onWatchAd();
              },
              icon: const Icon(Icons.play_circle_fill, size: 18),
              label: const Text(
                'Watch Video',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF16A34A),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDialogStatRow({
    required String label,
    required String value,
    required Color valueColor,
    required bool isDark,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final player = ref.watch(playerProvider);
    final canvasColors = GameThemeConfig.forSkin(
      player.currentSkin,
    ).canvasForBrightness(isDark ? Brightness.dark : Brightness.light);

    final dollarBalance = coinsToDollars(player.coins);

    return Scaffold(
      backgroundColor: canvasColors.first,
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation Bar (responsive, non-overlapping)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.arrow_back,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 4),
                  Image.asset(
                    'assets/icon/shop_icon.png',
                    width: 32,
                    height: 32,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Shop',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                  const Spacer(),
                  // Compact coin pill in app bar
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.amber.shade500, Colors.amber.shade700],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/icon/coin_icon.png',
                          width: 16,
                          height: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${player.coins}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Top Wallet & Exchange Rate Banner (explicitly shows Coins = $USD with zero overlap)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.35)
                        : const Color(0xFFD97706).withValues(alpha: 0.25),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Coin balance & Dollar equivalence row
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                          child: Image.asset(
                            'assets/icon/coin_icon.png',
                            width: 24,
                            height: 24,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  children: [
                                    Text(
                                      '${player.coins} Coins',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w900,
                                        color: isDark
                                            ? const Color(0xFFF8FAFC)
                                            : const Color(0xFF0F172A),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '=',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '\$${dollarBalance.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: isDark
                                            ? const Color(0xFF4ADE80)
                                            : const Color(0xFF15803D),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'USD',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isDark
                                            ? const Color(0xFF86EFAC)
                                            : const Color(0xFF16A34A),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Exchange Rate: \$1.00 = 10 Coins',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFFFBBF24)
                                      : const Color(0xFFB45309),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // Watch video for coins button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _watchAdForCoins(),
                        icon: const Icon(Icons.play_circle_fill, size: 18),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Watch Video for Coins (+10-50 🪙)',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A34A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          elevation: 1,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),

            // Tab bar
            TabBar(
              controller: _tabController,
              indicatorColor: AppColors.primary,
              labelColor: AppColors.primary,
              unselectedLabelColor: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              tabs: const [
                Tab(icon: Icon(Icons.flash_on), text: 'Power-ups'),
                Tab(icon: Icon(Icons.palette), text: 'Themes'),
                Tab(icon: Icon(Icons.image), text: 'Backgrounds'),
              ],
            ),

            // Tab content
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildPowerUpsTab(player, isDark),
                  _buildThemesTab(player, isDark),
                  _buildBackgroundsTab(player, isDark),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPowerUpsTab(PlayerProfile player, bool isDark) {
    final powerUps = [
      _PowerUpItem(
        id: 'hammer',
        name: 'Hammer',
        description: 'Remove any single block from the grid',
        icon: Icons.construction,
        color: Colors.orange,
        price: 30, // $3.00
        count: _powerInventory['hammer'] ?? 0,
      ),
      _PowerUpItem(
        id: 'shuffle',
        name: 'Shuffle',
        description: 'Get 3 new random pieces',
        icon: Icons.shuffle,
        color: Colors.green,
        price: 40, // $4.00
        count: _powerInventory['shuffle'] ?? 0,
      ),
      _PowerUpItem(
        id: 'clearCol',
        name: 'Clear Column',
        description: 'Clear an entire column instantly',
        icon: Icons.vertical_align_center,
        color: Colors.purple,
        price: 50, // $5.00
        count: _powerInventory['clearCol'] ?? 0,
      ),
      _PowerUpItem(
        id: 'clearRow',
        name: 'Clear Row',
        description: 'Clear an entire row instantly',
        icon: Icons.horizontal_rule,
        color: Colors.blue,
        price: 50, // $5.00
        count: _powerInventory['clearRow'] ?? 0,
      ),
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: powerUps.length,
      itemBuilder: (context, index) {
        final item = powerUps[index];
        return _buildPowerUpCard(item, player, isDark);
      },
    );
  }

  Widget _buildPowerUpCard(
    _PowerUpItem item,
    PlayerProfile player,
    bool isDark,
  ) {
    final canAfford = player.coins >= item.price;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, color: item.color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? const Color(0xFFF8FAFC)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF475569),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        color: item.color,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Owned: ${item.count}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  // High contrast price display in both light and dark mode
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatCoinsToDollars(item.price),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: isDark
                                ? const Color(0xFF38BDF8)
                                : const Color(0xFF0369A1),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 1,
                          height: 12,
                          color: isDark
                              ? const Color(0xFF475569)
                              : const Color(0xFF94A3B8),
                        ),
                        const SizedBox(width: 6),
                        Image.asset(
                          'assets/icon/coin_icon.png',
                          width: 14,
                          height: 14,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${item.price} 🪙',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Buy Button: Always clickable to trigger purchase or prompt ad
            ElevatedButton(
              onPressed: () => _buyPowerUp(item),
              style: ElevatedButton.styleFrom(
                backgroundColor: canAfford
                    ? item.color
                    : (isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFE2E8F0)),
                foregroundColor: canAfford
                    ? Colors.white
                    : (isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF1E293B)),
                elevation: canAfford ? 2 : 0,
                side: canAfford
                    ? BorderSide.none
                    : BorderSide(
                        color: isDark
                            ? const Color(0xFF475569)
                            : const Color(0xFFCBD5E1),
                      ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              child: Text(
                canAfford ? 'Buy' : 'Buy',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _buyPowerUp(_PowerUpItem item) async {
    final player = ref.read(playerProvider);
    final canAfford = player.coins >= item.price;

    if (!canAfford) {
      _showInsufficientCoinsDialog(
        itemName: item.name,
        coinPrice: item.price,
        userCoins: player.coins,
        onWatchAd: () => _watchAdForCoins(
          promptItemName: item.name,
          promptItemCoinCost: item.price,
        ),
      );
      return;
    }

    EffectsService().mediumImpact();
    final success = await ref
        .read(playerProvider.notifier)
        .spendCoins(item.price);

    if (success) {
      final storage = StorageService();
      await storage.initialize();
      await storage.addPowerUp(item.id, 1);
      await _reloadInventory();
      if (mounted) {
        final dollarPrice = item.price / kCoinsPerDollar;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${item.name} purchased for \$${dollarPrice.toStringAsFixed(2)} (${item.price} coins)!',
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Widget _buildThemesTab(PlayerProfile player, bool isDark) {
    final themes = GameThemeConfig.builtIn
        .map(
          (config) => _ThemeItem(
            id: config.id,
            name: config.name,
            description: config.description,
            colors: config.blockPalette,
            price: config.shopPrice,
            isUnlocked: player.unlockedSkins.contains(config.id),
            unlockLevel: config.unlockLevel,
          ),
        )
        .toList();
    final legacyThemes =
        <_ThemeItem>[
          _ThemeItem(
            id: 'ocean',
            name: 'Ocean Breeze',
            description: 'Your previously owned ocean color palette.',
            colors: BlockColors.oceanPalette
                .map((scheme) => scheme.base)
                .toList(),
            price: 0,
            isUnlocked: true,
            unlockLevel: 0,
          ),
          _ThemeItem(
            id: 'sunset',
            name: 'Sunset Glow',
            description: 'Your previously owned sunset color palette.',
            colors: BlockColors.sunsetPalette
                .map((scheme) => scheme.base)
                .toList(),
            price: 0,
            isUnlocked: true,
            unlockLevel: 0,
          ),
          _ThemeItem(
            id: 'forest',
            name: 'Forest Mist',
            description: 'Your previously owned forest color palette.',
            colors: BlockColors.forestPalette
                .map((scheme) => scheme.base)
                .toList(),
            price: 0,
            isUnlocked: true,
            unlockLevel: 0,
          ),
          _ThemeItem(
            id: 'royal',
            name: 'Royal',
            description: 'Your previously owned royal color palette.',
            colors: BlockColors.royalPalette
                .map((scheme) => scheme.base)
                .toList(),
            price: 0,
            isUnlocked: true,
            unlockLevel: 0,
          ),
          _ThemeItem(
            id: 'neon',
            name: 'Cyber Neon',
            description: 'Your previously owned neon color palette.',
            colors: BlockColors.neonPalette
                .map((scheme) => scheme.base)
                .toList(),
            price: 0,
            isUnlocked: true,
            unlockLevel: 0,
          ),
        ].where(
          (theme) =>
              player.unlockedSkins.contains(theme.id) ||
              player.currentSkin == theme.id,
        );
    themes.addAll(legacyThemes);

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.64,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: themes.length,
      itemBuilder: (context, index) {
        final theme = themes[index];
        return _buildThemeCard(theme, player, isDark);
      },
    );
  }

  Widget _buildThemeCard(
    _ThemeItem theme,
    PlayerProfile player,
    bool isDark,
  ) {
    final isSelected = player.currentSkin == theme.id;
    final canAfford = player.coins >= theme.price;

    return Card(
      elevation: isSelected ? 4 : 2,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? const BorderSide(color: AppColors.primary, width: 2)
            : BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
              ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Color preview
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                color: theme.colors.first.withValues(alpha: 0.14),
              ),
              child: Center(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: theme.colors.map((color) {
                    return Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          // Info & Price section
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  theme.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  theme.isUnlocked || theme.unlockLevel == 0
                      ? theme.description
                      : theme.id == GameThemeConfig.zenWood.id
                      ? '${theme.description} Try once at Level 5, or buy.'
                      : '${theme.description} Unlock at Level ${theme.unlockLevel} or buy.',
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                if (theme.isUnlocked)
                  ElevatedButton(
                    onPressed: isSelected ? null : () => _selectTheme(theme),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isSelected
                          ? Colors.green
                          : AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 36),
                    ),
                    child: Text(isSelected ? 'Selected' : 'Select'),
                  )
                else ...[
                  // High contrast price display in both light and dark mode
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFCBD5E1),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            formatCoinsToDollars(theme.price),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? const Color(0xFF38BDF8)
                                  : const Color(0xFF0369A1),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '•',
                            style: TextStyle(
                              color: isDark ? Colors.white38 : Colors.black26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Image.asset(
                            'assets/icon/coin_icon.png',
                            width: 12,
                            height: 12,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${theme.price} 🪙',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? const Color(0xFFFDE68A)
                                  : const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Unlock / Buy Button: Always clickable (prompts ad if needed)
                  ElevatedButton(
                    onPressed: () => _buyTheme(theme),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canAfford
                          ? const Color(0xFFF59E0B)
                          : (isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFE2E8F0)),
                      foregroundColor: canAfford
                          ? const Color(0xFF0F172A)
                          : (isDark
                              ? const Color(0xFFF8FAFC)
                              : const Color(0xFF1E293B)),
                      side: canAfford
                          ? BorderSide.none
                          : BorderSide(
                              color: isDark
                                  ? const Color(0xFF475569)
                                  : const Color(0xFFCBD5E1),
                            ),
                      minimumSize: const Size(double.infinity, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            canAfford
                                ? Icons.shopping_bag_outlined
                                : Icons.play_circle_outline,
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            canAfford
                                ? 'Unlock ${formatCoinsToDollars(theme.price)}'
                                : 'Unlock (${theme.price} 🪙)',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _selectTheme(_ThemeItem theme) {
    EffectsService().selectionClick();
    ref.read(playerProvider.notifier).setCurrentSkin(theme.id);
    setState(() {});
  }

  Future<void> _buyTheme(_ThemeItem theme) async {
    final player = ref.read(playerProvider);
    final canAfford = player.coins >= theme.price;

    if (!canAfford) {
      _showInsufficientCoinsDialog(
        itemName: theme.name,
        coinPrice: theme.price,
        userCoins: player.coins,
        onWatchAd: () => _watchAdForCoins(
          promptItemName: theme.name,
          promptItemCoinCost: theme.price,
        ),
      );
      return;
    }

    EffectsService().mediumImpact();

    // Note: unlockSkin() handles spendCoins() internally — do NOT double-charge
    final success = await ref
        .read(playerProvider.notifier)
        .unlockSkin(theme.id, theme.price);

    if (success) {
      await ref.read(playerProvider.notifier).setCurrentSkin(theme.id);
      setState(() {});

      if (mounted) {
        final dollarPrice = theme.price / kCoinsPerDollar;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${theme.name} unlocked for \$${dollarPrice.toStringAsFixed(2)} (${theme.price} coins) and equipped!',
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Widget _buildBackgroundsTab(PlayerProfile player, bool isDark) {
    final backgrounds = [
      _BackgroundItem(
        id: 'classic',
        name: 'Classic Grid',
        description: 'Clean and simple',
        gradient: [Colors.grey.shade100, Colors.grey.shade200],
        price: 0,
        isUnlocked: true,
      ),
      _BackgroundItem(
        id: 'midnight',
        name: 'Midnight',
        description: 'Dark and focused',
        gradient: [Colors.indigo.shade900, Colors.blue.shade900],
        price: 150, // $15.00
        isUnlocked: player.unlockedBackgrounds.contains('midnight'),
      ),
      _BackgroundItem(
        id: 'sunrise',
        name: 'Sunrise',
        description: 'Bright and energizing',
        gradient: [Colors.orange.shade300, Colors.pink.shade300],
        price: 150, // $15.00
        isUnlocked: player.unlockedBackgrounds.contains('sunrise'),
      ),
      _BackgroundItem(
        id: 'nature',
        name: 'Nature',
        description: 'Peaceful green tones',
        gradient: [Colors.green.shade300, Colors.teal.shade400],
        price: 150, // $15.00
        isUnlocked: player.unlockedBackgrounds.contains('nature'),
      ),
      _BackgroundItem(
        id: 'neon',
        name: 'Cyber Neon',
        description: 'Dark with electric vibes',
        gradient: [const Color(0xFF31103F), const Color(0xFF09090B)],
        price: 200, // $20.00
        isUnlocked: player.unlockedBackgrounds.contains('neon'),
      ),
      _BackgroundItem(
        id: 'royal',
        name: 'Royal',
        description: 'Majestic violet depth',
        gradient: [const Color(0xFF2E1065), const Color(0xFF1E1B4B)],
        price: 200, // $20.00
        isUnlocked: player.unlockedBackgrounds.contains('royal'),
      ),
      _BackgroundItem(
        id: 'zen_wood',
        name: 'Zen Wood',
        description: 'Warm organic timber amber',
        gradient: [const Color(0xFF2E1C0C), const Color(0xFF1A120B)],
        price: 250, // $25.00
        isUnlocked: player.unlockedBackgrounds.contains('zen_wood'),
      ),
      _BackgroundItem(
        id: 'gem_royale',
        name: 'Gem Royale',
        description: 'Crystalline gemstone depth',
        gradient: [const Color(0xFF1E1B4B), const Color(0xFF0B1120)],
        price: 300, // $30.00
        isUnlocked: player.unlockedBackgrounds.contains('gem_royale'),
      ),
    ];

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: backgrounds.length,
      itemBuilder: (context, index) {
        final bg = backgrounds[index];
        return _buildBackgroundCard(bg, player, isDark);
      },
    );
  }

  Widget _buildBackgroundCard(
    _BackgroundItem bg,
    PlayerProfile player,
    bool isDark,
  ) {
    final isSelected = player.currentBackground == bg.id;
    final canAfford = player.coins >= bg.price;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: isSelected ? 4 : 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isSelected
            ? const BorderSide(color: AppColors.primary, width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: bg.isUnlocked ? () => _selectBackground(bg) : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 110),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              colors: bg.gradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        bg.name,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: bg.gradient[0].computeLuminance() > 0.5
                              ? Colors.black87
                              : Colors.white,
                        ),
                      ),
                      Text(
                        bg.description,
                        style: TextStyle(
                          fontSize: 14,
                          color:
                              (bg.gradient[0].computeLuminance() > 0.5
                                      ? Colors.black87
                                      : Colors.white)
                                  .withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                if (bg.isUnlocked)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.green
                          : Colors.white.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isSelected ? 'Selected' : 'Select',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : Colors.black87,
                      ),
                    ),
                  )
                else
                  // Buy Button: High contrast amber pill visible on any gradient
                  ElevatedButton(
                    onPressed: () => _buyBackground(bg),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canAfford
                          ? const Color(0xFFF59E0B)
                          : (isDark ? const Color(0xFF1E293B) : Colors.white),
                      foregroundColor: canAfford
                          ? const Color(0xFF0F172A)
                          : (isDark
                              ? const Color(0xFFFDE68A)
                              : const Color(0xFFB45309)),
                      elevation: 3,
                      side: BorderSide(
                        color: canAfford
                            ? const Color(0xFFD97706)
                            : (isDark
                                ? const Color(0xFFF59E0B)
                                : const Color(0xFFD97706)),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          formatCoinsToDollars(bg.price),
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '•',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: canAfford ? Colors.black45 : Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Image.asset(
                          'assets/icon/coin_icon.png',
                          width: 14,
                          height: 14,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${bg.price}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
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
    );
  }

  void _selectBackground(_BackgroundItem bg) {
    EffectsService().selectionClick();
    ref.read(playerProvider.notifier).setCurrentBackground(bg.id);
    setState(() {});
  }

  Future<void> _buyBackground(_BackgroundItem bg) async {
    final player = ref.read(playerProvider);
    final canAfford = player.coins >= bg.price;

    if (!canAfford) {
      _showInsufficientCoinsDialog(
        itemName: bg.name,
        coinPrice: bg.price,
        userCoins: player.coins,
        onWatchAd: () => _watchAdForCoins(
          promptItemName: bg.name,
          promptItemCoinCost: bg.price,
        ),
      );
      return;
    }

    EffectsService().mediumImpact();

    // Note: unlockBackground() handles spendCoins() internally — do NOT double-charge
    final success = await ref
        .read(playerProvider.notifier)
        .unlockBackground(bg.id, bg.price);

    if (success) {
      await ref.read(playerProvider.notifier).setCurrentBackground(bg.id);
      setState(() {});

      if (mounted) {
        final dollarPrice = bg.price / kCoinsPerDollar;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${bg.name} unlocked for \$${dollarPrice.toStringAsFixed(2)} (${bg.price} coins) and equipped!',
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}

// Shop item models
class _PowerUpItem {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final int price;
  final int count;

  _PowerUpItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.price,
    required this.count,
  });

  double get dollarPrice => price / kCoinsPerDollar;
  String get formattedDollarPrice => formatCoinsToDollars(price);
}

class _ThemeItem {
  final String id;
  final String name;
  final String description;
  final List<Color> colors;
  final int price;
  final int unlockLevel;
  final bool isUnlocked;

  _ThemeItem({
    required this.id,
    required this.name,
    required this.description,
    required this.colors,
    required this.price,
    required this.unlockLevel,
    required this.isUnlocked,
  });

  double get dollarPrice => price / kCoinsPerDollar;
  String get formattedDollarPrice => formatCoinsToDollars(price);
}

class _BackgroundItem {
  final String id;
  final String name;
  final String description;
  final List<Color> gradient;
  final int price;
  final bool isUnlocked;

  _BackgroundItem({
    required this.id,
    required this.name,
    required this.description,
    required this.gradient,
    required this.price,
    required this.isUnlocked,
  });

  double get dollarPrice => price / kCoinsPerDollar;
  String get formattedDollarPrice => formatCoinsToDollars(price);
}
