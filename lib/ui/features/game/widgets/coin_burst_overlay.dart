import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:watersort/core/rewards/generated_reward_assets.dart';

class CoinBurstOverlay extends StatefulWidget {
  final Offset start;
  final Offset end;
  final int coins;
  final VoidCallback onDone;
  const CoinBurstOverlay({super.key, required this.start, required this.end, required this.coins, required this.onDone});

  @override
  State<CoinBurstOverlay> createState() => _CoinBurstOverlayState();
}

class _CoinBurstOverlayState extends State<CoinBurstOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) widget.onDone();
    })
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final t = _c.value;
          return Stack(
            children: [
              for (int i = 0; i < 10; i++)
                Builder(
                  builder: (_) {
                    final lt = ((t - i * 0.025) / 0.75).clamp(0.0, 1.0);
                    final p = Offset.lerp(widget.start, widget.end, Curves.easeInOutCubic.transform(lt))! +
                        Offset(math.sin(i * 1.2) * 40 * math.sin(lt * math.pi), -35 * math.sin(lt * math.pi));
                    return Positioned(
                      left: p.dx - 12,
                      top: p.dy - 12,
                      child: Image.asset(
                        GeneratedRewardAssets.coinGold,
                        width: 24,
                        height: 24,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.monetization_on_rounded,
                          size: 20,
                          color: Color(0xFFFFC857),
                        ),
                      ),
                    );
                  },
                ),
              Positioned(
                left: widget.start.dx - 28,
                top: widget.start.dy - 48 - t * 36,
                child: Opacity(
                  opacity: (1 - t).clamp(0.0, 1.0),
                  child: Text(
                    '+${widget.coins}',
                    style: const TextStyle(fontFamily: 'BebasNeue', fontSize: 28, color: Color(0xFFFFE08A)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
