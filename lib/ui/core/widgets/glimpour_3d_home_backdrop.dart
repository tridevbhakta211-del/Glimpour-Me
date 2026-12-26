import 'dart:math' as math;
import 'package:flutter/material.dart';

class Glimpour3DHomeBackdrop extends StatefulWidget {
  final Widget child;
  final Color primaryColor;
  final Color secondaryColor;
  final double maxRippleRadius;

  const Glimpour3DHomeBackdrop({
    super.key,
    required this.child,
    this.primaryColor = const Color(0xFF2563EB),
    this.secondaryColor = const Color(0xFF06B6D4),
    this.maxRippleRadius = 44,
  });

  @override
  State<Glimpour3DHomeBackdrop> createState() => _Glimpour3DHomeBackdropState();
}

class _Glimpour3DHomeBackdropState extends State<Glimpour3DHomeBackdrop>
    with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );

  Offset? _tap;
  int _serial = 0;

  @override
  void dispose() {
    _ambient.dispose();
    _ripple.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    _serial += 1;
    _tap = e.localPosition;
    _ripple.stop();
    _ripple.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: AnimatedBuilder(
        animation: Listenable.merge([_ambient, _ripple]),
        builder: (context, child) => CustomPaint(
          painter: _BackdropPainter(
            t: _ambient.value,
            rt: _ripple.isAnimating ? _ripple.value : 0.0,
            active: _ripple.isAnimating,
            serial: _serial,
            tap: _tap,
            c1: widget.primaryColor,
            c2: widget.secondaryColor,
            maxR: widget.maxRippleRadius,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  final double t, rt, maxR;
  final bool active;
  final int serial;
  final Offset? tap;
  final Color c1, c2;

  _BackdropPainter({
    required this.t,
    required this.rt,
    required this.active,
    required this.serial,
    required this.tap,
    required this.c1,
    required this.c2,
    required this.maxR,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final a = t * math.pi * 2;
    final sx = math.cos(a) * 0.25;
    final sy = math.sin(a) * 0.20;
    final top = Color.lerp(c1, const Color(0xFF38BDF8), 0.30 + 0.15 * math.sin(a))!;
    final bot = Color.lerp(c2, const Color(0xFFA855F7), 0.25 + 0.15 * math.cos(a))!;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(-0.7 + sx, -1.0 + sy),
          end: Alignment(0.8 - sx, 1.0 - sy),
          colors: [
            const Color(0xFF14223E),
            top.withValues(alpha: 0.78),
            bot.withValues(alpha: 0.68),
            const Color(0xFF1B2E54),
          ],
        ).createShader(rect),
    );

    if (active && tap != null) {
      final e = Curves.easeOutCubic.transform(rt);
      final r = 6.0 + (maxR - 6.0) * e;
      final alpha = (1.0 - e).clamp(0.0, 1.0) * 0.75;
      canvas.drawCircle(
        tap!,
        r,
        Paint()
          ..color = const Color(0xFFE0F2FE).withValues(alpha: alpha)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.t != t || old.rt != rt || old.active != active || old.serial != serial || old.tap != tap;
}
