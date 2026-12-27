import 'dart:math' as math;
import 'package:flutter/material.dart';

class FlyingPourTubeOverlay extends StatefulWidget {
  const FlyingPourTubeOverlay({
    super.key,
    required this.fromRect,
    required this.toRect,
    required this.liquidColor,
    required this.onCompleted,
    this.duration = const Duration(milliseconds: 680),
  });

  final Rect fromRect;
  final Rect toRect;
  final Color liquidColor;
  final VoidCallback onCompleted;
  final Duration duration;

  @override
  State<FlyingPourTubeOverlay> createState() => _FlyingPourTubeOverlayState();
}

class _FlyingPourTubeOverlayState extends State<FlyingPourTubeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onCompleted();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final flyT = Curves.easeInOutCubic.transform((t / 0.45).clamp(0.0, 1.0));
          final pourT = t <= 0.45
              ? 0.0
              : t >= 0.82
                  ? 1.0
                  : Curves.easeInOut.transform((t - 0.45) / 0.37);
          final retT = t <= 0.82
              ? 0.0
              : Curves.easeInOutCubic.transform((t - 0.82) / 0.18);

          final targetCenter = Offset(
            widget.toRect.center.dx + (widget.fromRect.center.dx < widget.toRect.center.dx ? -46 : 46),
            widget.toRect.top - 58,
          );
          final startCenter = widget.fromRect.center;
          final arcLift = -64 * math.sin(flyT * math.pi);

          final pos = Offset.lerp(startCenter, targetCenter, flyT)!;
          final finalPos = Offset.lerp(pos, startCenter, retT)! + Offset(0, arcLift * (1 - retT));

          final dir = widget.fromRect.center.dx < widget.toRect.center.dx ? 1.0 : -1.0;
          final tiltAngle = dir * (0.92 * pourT) * (1 - retT * 0.85);

          return Stack(
            children: [
              Positioned(
                left: finalPos.dx - widget.fromRect.width / 2,
                top: finalPos.dy - widget.fromRect.height / 2,
                width: widget.fromRect.width,
                height: widget.fromRect.height,
                child: Transform.rotate(
                  angle: tiltAngle,
                  child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2),
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          widget.liquidColor.withValues(alpha: 0.92),
                          widget.liquidColor.withValues(alpha: 0.45),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.liquidColor.withValues(alpha: 0.45),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                  ),
                                  Image.asset(
                                    'assets/images/generated_rewards/tube_glass_template.png',
                                    fit: BoxFit.fill,
                                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                ),
              ),
              if (pourT > 0.05 && retT < 0.4)
                Positioned(
                  left: widget.toRect.center.dx - 3,
                  top: widget.toRect.top - 52,
                  width: 6,
                  height: (widget.toRect.height * 0.65) * pourT,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.liquidColor,
                          widget.liquidColor.withValues(alpha: 0.65),
                        ],
                      ),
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
