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
      duration: const Duration(milliseconds: 680),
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
          final liftT = Curves.easeOutCubic.transform((t / 0.20).clamp(0.0, 1.0));
          final flyT = Curves.easeInOutCubic.transform(((t - 0.16) / 0.40).clamp(0.0, 1.0));
          final pourWave = t < 0.48
              ? 0.0
              : t > 0.84
                  ? 0.0
                  : math.sin(((t - 0.48) / 0.36) * math.pi).clamp(0.0, 1.0);
          final drainT = t < 0.50
              ? 0.0
              : t > 0.84
                  ? 1.0
                  : Curves.easeInOut.transform((t - 0.50) / 0.34);
          final retT = Curves.easeInCubic.transform(((t - 0.82) / 0.18).clamp(0.0, 1.0));

          final width = widget.fromRect.width;
          final height = widget.fromRect.height;
          final dir = widget.fromRect.center.dx <= widget.toRect.center.dx ? 1.0 : -1.0;

          final startCenter = widget.fromRect.center;
          final targetHover = Offset(
            widget.toRect.center.dx - dir * (width * 0.45),
            widget.toRect.top - height * 0.46,
          );
          final liftedStart = Offset(startCenter.dx, startCenter.dy - 34 * liftT);
          final midCenter = Offset.lerp(liftedStart, targetHover, flyT)!;
          final finalCenter = Offset.lerp(midCenter, startCenter, retT)!;

          final tiltAngle = dir * 1.12 * pourWave;
          final liquidFraction = (0.58 * (1.0 - 0.45 * drainT)).clamp(0.12, 0.75);

          final lipX = widget.toRect.center.dx - dir * (width * 0.12);
          final streamTop = targetHover.dy + height * 0.18;
          final streamBottom = widget.toRect.top + widget.toRect.height * 0.55;
          final streamHeight = math.max(0.0, (streamBottom - streamTop) * pourWave);

          return Stack(
            children: [
              if (pourWave > 0.06)
                Positioned(
                  left: lipX - 4,
                  top: streamTop,
                  width: 8,
                  height: streamHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(99),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          widget.liquidColor,
                          widget.liquidColor.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: finalCenter.dx - width / 2,
                top: finalCenter.dy - height / 2,
                width: width,
                height: height,
                child: Transform.rotate(
                  angle: tiltAngle,
                  alignment: Alignment.bottomCenter,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        margin: const EdgeInsets.all(5),
                        height: height * liquidFraction,
                        decoration: BoxDecoration(
                          color: widget.liquidColor.withValues(alpha: 0.80),
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      Image.asset(
                        'assets/images/generated_rewards/tube_glass_template.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.75),
                                width: 2,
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
    );
  }
}
