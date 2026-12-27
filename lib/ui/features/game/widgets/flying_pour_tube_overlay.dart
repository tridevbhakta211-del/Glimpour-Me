import 'dart:math' as math;
import 'package:flutter/material.dart';

class FlyingPourTubeOverlay extends StatefulWidget {
  final Rect fromRect;
  final Rect toRect;
  final Color liquidColor;
  final VoidCallback onComplete;

  const FlyingPourTubeOverlay({
    super.key,
    required this.fromRect,
    required this.toRect,
    required this.liquidColor,
    required this.onComplete,
  });

  @override
  State<FlyingPourTubeOverlay> createState() => _FlyingPourTubeOverlayState();
}

class _FlyingPourTubeOverlayState extends State<FlyingPourTubeOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          widget.onComplete();
        }
      });
    _controller.forward();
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
          final liftT = Curves.easeOutCubic.transform((t / 0.22).clamp(0.0, 1.0));
          final flyT = Curves.easeInOutCubic.transform(((t - 0.18) / 0.44).clamp(0.0, 1.0));
          final pourT = t < 0.52
              ? 0.0
              : t > 0.84
                  ? 1.0
                  : Curves.easeInOut.transform((t - 0.52) / 0.32);
          final retT = Curves.easeInCubic.transform(((t - 0.82) / 0.18).clamp(0.0, 1.0));

          final startCenter = widget.fromRect.center;
          final targetHover = Offset(
            widget.toRect.center.dx,
            widget.toRect.top - widget.fromRect.height * 0.48,
          );
          final liftedStart = Offset(startCenter.dx, startCenter.dy - 34 * liftT);
          final currentCenter = Offset.lerp(liftedStart, targetHover, flyT)!;
          final finalCenter = Offset.lerp(currentCenter, startCenter, retT)!;

          final dir = widget.fromRect.center.dx <= widget.toRect.center.dx ? 1.0 : -1.0;
          final tiltAngle = dir * (1.05 * pourT) * (1.0 - retT);

          final width = widget.fromRect.width;
          final height = widget.fromRect.height;

          return Stack(
            children: [
              Positioned(
                left: finalCenter.dx - width / 2,
                top: finalCenter.dy - height / 2,
                width: width,
                height: height,
                child: Transform.rotate(
                  angle: tiltAngle,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        margin: const EdgeInsets.all(5),
                        height: height * 0.55,
                        decoration: BoxDecoration(
                          color: widget.liquidColor.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      Image.asset(
                        'assets/images/generated_rewards/tube_glass_template.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
              if (pourT > 0.05 && retT < 0.5)
                Positioned(
                  left: widget.toRect.center.dx - 4,
                  top: targetHover.dy + 12,
                  width: 8,
                  height: math.max(0, (widget.toRect.bottom - (targetHover.dy + 12)) * pourT),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.liquidColor,
                          widget.liquidColor.withValues(alpha: 0.35),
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
