import 'package:watersort/data/economy/star_reward_service.dart';
import 'package:watersort/core/feedback/glimpour_prefs.dart';
import 'package:watersort/ui/core/widgets/coin_badge.dart';
import 'package:watersort/core/audio/bgm_player.dart';
import 'package:flutter/material.dart';
import 'package:watersort/core/audio/glimpour_feedback.dart';

/// 1. Compact single-circle tap feedback (no large screen ripple).
class CompactCircleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double maxRadius;
  final Color color;

  const CompactCircleTap({
    super.key,
    required this.child,
    this.onTap,
    this.maxRadius = 22,
    this.color = const Color(0x55FFFFFF),
  });

  @override
  State<CompactCircleTap> createState() => _CompactCircleTapState();
}

class _CompactCircleTapState extends State<CompactCircleTap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Offset? _localPos;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _trigger(Offset local) {
    setState(() => _localPos = local);
    _ctrl.forward(from: 0);
    GlimpourFeedback.instance.play(GlimpourCue.tap);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (d) => _trigger(d.localPosition),
      child: CustomPaint(
        foregroundPainter: _SingleCirclePainter(
          progress: _ctrl,
          center: _localPos,
          maxRadius: widget.maxRadius,
          color: widget.color,
        ),
        child: widget.child,
      ),
    );
  }
}

class _SingleCirclePainter extends CustomPainter {
  final Animation<double> progress;
  final Offset? center;
  final double maxRadius;
  final Color color;

  _SingleCirclePainter({
    required this.progress,
    required this.center,
    required this.maxRadius,
    required this.color,
  }) : super(repaint: progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (center == null || progress.value == 0 || progress.value >= 1) return;
    final t = Curves.easeOut.transform(progress.value);
    final paint = Paint()
      ..color = color.withValues(alpha: (1 - t) * 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center!, 4 + (maxRadius - 4) * t, paint);
  }

  @override
  bool shouldRepaint(covariant _SingleCirclePainter oldDelegate) => true;
}

/// 3. Compact top-border Sound & Haptic toggles for HomeView.
class TopBorderAudioHapticBar extends StatelessWidget {
  final bool soundOn;
  final bool hapticsOn;
  final VoidCallback onToggleSound;
  final VoidCallback onToggleHaptics;
  final Widget? trailing;
  final Widget? coinBadge;

  const TopBorderAudioHapticBar({
    super.key,
    required this.soundOn,
    required this.hapticsOn,
    required this.onToggleSound,
    required this.onToggleHaptics,
    this.trailing,
    this.coinBadge = const CoinBadge(),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _pill(
          icon: soundOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
          active: soundOn,
          onTap: onToggleSound,
        ),
        const SizedBox(width: 6),
        _pill(
          icon: hapticsOn ? Icons.vibration_rounded : Icons.smartphone_rounded,
          active: hapticsOn,
          onTap: onToggleHaptics,
        ),
        if (coinBadge != null) ...[const SizedBox(width: 6), coinBadge!],
          if (trailing != null) ...[const SizedBox(width: 6), trailing!],
      ],
    );
  }

  Widget _pill({
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: active ? const Color(0x3322D3EE) : const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: active ? const Color(0xAA67E8F9) : const Color(0x33FFFFFF),
          ),
        ),
        child: Icon(icon, size: 18, color: Colors.white),
      ),
    );
  }
}

/// 5. Solid plain tube liquid fill + completed-tube glow frame.
class SolidTubeGlowFrame extends StatelessWidget {
  final bool isCompleted;
  final Color glowColor;
  final Widget child;

  const SolidTubeGlowFrame({
    super.key,
    required this.isCompleted,
    required this.glowColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: isCompleted
            ? [
                BoxShadow(
                  color: glowColor.withValues(alpha: 0.85),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ]
            : const [],
      ),
      child: child,
    );
  }
}

/// 8. Arc pouring stream overlay between two tube coordinates.
class PourStreamOverlay extends StatelessWidget {
  final Animation<double> progress;
  final Offset start;
  final Offset end;
  final Color color;

  const PourStreamOverlay({
    super.key,
    required this.progress,
    required this.start,
    required this.end,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          return CustomPaint(
            size: Size.infinite,
            painter: _PourArcPainter(
              t: progress.value,
              start: start,
              end: end,
              color: color,
            ),
          );
        },
      ),
    );
  }
}

class _PourArcPainter extends CustomPainter {
  final double t;
  final Offset start;
  final Offset end;
  final Color color;

  _PourArcPainter({
    required this.t,
    required this.start,
    required this.end,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final mid = Offset((start.dx + end.dx) / 2, (start.dy < end.dy ? start.dy : end.dy) - 70);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy);

    final metric = path.computeMetrics().first;
    final startDist = (metric.length * (t - 0.35)).clamp(0.0, metric.length);
    final endDist = (metric.length * (t + 0.15)).clamp(0.0, metric.length);
    final sub = metric.extractPath(startDist, endDist);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(sub, paint);
  }

  @override
  bool shouldRepaint(covariant _PourArcPainter oldDelegate) => true;
}


/// Reusable toggles for Colorblind Patterns and Snowfall overlay.
class GlimpourAccessibilityPrefsCard extends StatefulWidget {
  const GlimpourAccessibilityPrefsCard({super.key});

  @override
  State<GlimpourAccessibilityPrefsCard> createState() =>
      _GlimpourAccessibilityPrefsCardState();
}

class _GlimpourAccessibilityPrefsCardState
    extends State<GlimpourAccessibilityPrefsCard> {
  bool _colorblind = false;
  bool _snowfall = true;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cb = await GlimpourPrefs.colorblindPatterns();
    final sn = await GlimpourPrefs.snowfallEnabled();
    if (!mounted) return;
    setState(() {
      _colorblind = cb;
      _snowfall = sn;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const SizedBox.shrink();
    return Card(
      color: const Color(0xFF151C28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            title: const Text('Colorblind Tube Patterns'),
            subtitle: const Text('Add stripes and dots on liquid layers'),
            value: _colorblind,
            onChanged: (v) async {
              await GlimpourPrefs.setColorblindPatterns(v);
              if (mounted) setState(() => _colorblind = v);
            },
          ),
          SwitchListTile(
            title: const Text('Snowfall Overlay'),
            subtitle: const Text('Show snow during holiday mode'),
            value: _snowfall,
            onChanged: (v) async {
              await GlimpourPrefs.setSnowfallEnabled(v);
              if (mounted) setState(() => _snowfall = v);
            },
          ),
        ],
      ),
    );
  }
}


/// Compact breakdown card for WinRewardResult on level completion.
class WinRewardBreakdownCard extends StatelessWidget {
  const WinRewardBreakdownCard({super.key, required this.reward});

  final WinRewardResult reward;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF141C2B),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Stars: ${reward.stars} / 3'),
          const SizedBox(height: 4),
          Text('Base Win: +${reward.winCoins} coins'),
          Text('Star Bonus: +${reward.starBonusCoins} coins'),
          const Divider(height: 12),
          Text(
            'Total Earned: +${reward.totalCoinsEarned} coins',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
