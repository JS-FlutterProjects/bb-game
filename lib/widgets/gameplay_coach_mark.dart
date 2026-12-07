import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';

Future<void> showGameplayCoachMark({
  required BuildContext context,
  required String modeId,
  required String modeName,
  required bool hasBoosters,
}) async {
  final storage = StorageService();
  await storage.initialize();
  if (!context.mounted || storage.hasSeenGameplayCoachMark(modeId)) return;

  final acknowledged = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _GameplayCoachMarkDialog(modeName: modeName, hasBoosters: hasBoosters),
  );
  if (acknowledged != true || !context.mounted) return;

  final saved = await storage.setGameplayCoachMarkSeen(modeId);
  if (!saved && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not save this gameplay tip.')),
    );
  }
}

class _GameplayCoachMarkDialog extends StatefulWidget {
  const _GameplayCoachMarkDialog({
    required this.modeName,
    required this.hasBoosters,
  });

  final String modeName;
  final bool hasBoosters;

  @override
  State<_GameplayCoachMarkDialog> createState() =>
      _GameplayCoachMarkDialogState();
}

class _GameplayCoachMarkDialogState extends State<_GameplayCoachMarkDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _handController;

  @override
  void initState() {
    super.initState();
    _handController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
  }

  @override
  void dispose() {
    _handController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430, maxHeight: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.touch_app_rounded,
                  color: Color(0xFF6C63FF),
                  size: 31,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Quick tip for ${widget.modeName}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: foreground,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Drag a block from the tray and release it on the board.',
                textAlign: TextAlign.center,
                style: TextStyle(color: secondary, fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 14),
              Semantics(
                label:
                    'Animated demonstration: drag a block from the tray onto the board',
                child: ExcludeSemantics(child: _buildDragDemo(isDark)),
              ),
              const SizedBox(height: 14),
              if (widget.hasBoosters) _buildBoosterTip(foreground, secondary),
              if (!widget.hasBoosters) _buildPuzzleTip(secondary),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: const Text('Let’s play'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDragDemo(bool isDark) {
    final blockColor = isDark
        ? const Color(0xFF8B83FF)
        : const Color(0xFF5146D8);
    final boardColor = isDark
        ? const Color(0xFF3B4359)
        : const Color(0xFFD8DFEC);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.black.withValues(alpha: 0.14)
            : const Color(0xFFF4F6FC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 62,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final travel = (constraints.maxWidth - 68)
                    .clamp(0.0, 250.0)
                    .toDouble();
                return AnimatedBuilder(
                  animation: _handController,
                  builder: (context, _) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(
                          Icons.widgets_rounded,
                          color: blockColor,
                          size: 34,
                        ),
                      ),
                      Icon(
                        Icons.arrow_right_alt_rounded,
                        color: secondaryColor(context),
                        size: 46,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: boardColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: const Color(0xFF6C63FF),
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 18 + travel * _handController.value,
                        child: Icon(
                          Icons.back_hand_rounded,
                          color: const Color(0xFFFFB74D),
                          size: 27,
                          shadows: const [
                            Shadow(color: Colors.black26, blurRadius: 4),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'BLOCK TRAY',
                style: TextStyle(
                  color: secondaryColor(context),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              Text(
                'BOARD',
                style: TextStyle(
                  color: secondaryColor(context),
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBoosterTip(Color foreground, Color secondary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bolt_rounded,
                color: Color(0xFF6C63FF),
                size: 19,
              ),
              const SizedBox(width: 6),
              Text(
                'Using boosters',
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Choose Bomb for a 3×3 blast, Laser for a row and column, or '
            'Hammer to remove one block, then tap the board. Shuffle redeals '
            'your tray right away.',
            style: TextStyle(color: secondary, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 10),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _BoosterIcon(icon: Icons.whatshot_rounded, label: 'Bomb'),
              _BoosterIcon(icon: Icons.electric_bolt_rounded, label: 'Laser'),
              _BoosterIcon(icon: Icons.gavel_rounded, label: 'Hammer'),
              _BoosterIcon(icon: Icons.shuffle_rounded, label: 'Shuffle'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPuzzleTip(Color secondary) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        'Match each tile to its glowing picture cell. Stuck? Tap Hint for a '
        'nudge toward a useful move.',
        style: TextStyle(color: secondary, fontSize: 13, height: 1.45),
        textAlign: TextAlign.center,
      ),
    );
  }

  Color secondaryColor(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;
  }
}

class _BoosterIcon extends StatelessWidget {
  const _BoosterIcon({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFF6C63FF), size: 20),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }
}
