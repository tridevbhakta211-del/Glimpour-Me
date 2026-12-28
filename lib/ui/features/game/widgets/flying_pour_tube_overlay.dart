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
          final t = Curves.easeInOutCubic.transform(_controller.value);
          final fromCenter = widget.fromRect.center;
          final toCenter = widget.toRect.center;
          final arcLift = -90.0 * (4 * t * (1 - t));
          final finalCenter = Offset(
            fromCenter.dx + (toCenter.dx - fromCenter.dx) * t,
            fromCenter.dy + (toCenter.dy - fromCenter.dy) * t + arcLift,
          );
          final width = widget.fromRect.width + (widget.toRect.width - widget.fromRect.width) * t;
          final height = widget.fromRect.height + (widget.toRect.height - widget.fromRect.height) * t;
          final tiltAngle = 0.55 * (4 * t * (1 - t)) * ((toCenter.dx >= fromCenter.dx) ? 1.0 : -1.0);
          final liquidFraction = (1.0 - 0.35 * t).clamp(0.25, 1.0);

          return IgnorePointer(
            child: Stack(
              children: [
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
                        const SizedBox.shrink(),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.75),
                              width: 2,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
