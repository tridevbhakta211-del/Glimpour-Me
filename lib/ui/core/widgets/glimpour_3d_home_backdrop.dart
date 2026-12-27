import 'dart:math' as math;
import 'package:flutter/material.dart';

class Glimpour3DHomeBackdrop extends StatefulWidget {
  final Widget child;
  final Color primaryColor;
  final Color secondaryColor;
  final double maxRippleRadius;
  final bool animationsEnabled;
  final Color staticColor;

  const Glimpour3DHomeBackdrop({
    super.key,
    required this.child,
    this.primaryColor = const Color(0xFF2563EB),
    this.secondaryColor = const Color(0xFF06B6D4),
    this.maxRippleRadius = 44,
    this.animationsEnabled = true,
    this.staticColor = const Color(0xFF2A1026),
  });

  @override
  State<Glimpour3DHomeBackdrop> createState() => _Glimpour3DHomeBackdropState();
}

class _Glimpour3DHomeBackdropState extends State<Glimpour3DHomeBackdrop>
    with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animationsEnabled) {
      _ambient.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant Glimpour3DHomeBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animationsEnabled) {
      _ambient.stop();
    } else if (!_ambient.isAnimating) {
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animationsEnabled) {
      return ColoredBox(color: widget.staticColor, child: widget.child);
    }
    return AnimatedBuilder(
      animation: _ambient,
      builder: (context, child) => CustomPaint(
        painter: _BackdropPainter(
          t: _ambient.value,
          c1: widget.primaryColor,
          c2: widget.secondaryColor,
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final double t;
  final Color c1, c2;

  _BackdropPainter({required this.t, required this.c1, required this.c2});

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * math.pi * 2;
    final top = Color.lerp(c1, const Color(0xFF38BDF8), 0.25 + 0.12 * math.sin(a))!;
    final bot = Color.lerp(c2, const Color(0xFFA855F7), 0.22 + 0.12 * math.cos(a))!;
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-0.7 + math.cos(a) * 0.2, -1.0 + math.sin(a) * 0.2),
          end: Alignment(0.8 - math.cos(a) * 0.2, 1.0 - math.sin(a) * 0.2),
          colors: [
            const Color(0xFF1A0B1A),
            top.withValues(alpha: 0.65),
            bot.withValues(alpha: 0.55),
            const Color(0xFF2A1026),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) => old.t != t;
}
