import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:watersort/ui/core/theme/app_colors.dart';

class _WaterRipple {
  _WaterRipple({
    required this.origin,
    required this.color,
    required this.startMs,
    required this.durationMs,
  });

  final Offset origin;
  final Color color;
  final int startMs;
  final int durationMs;
}

class HomeWaterRippleBackdrop extends StatefulWidget {
  const HomeWaterRippleBackdrop({
    super.key,
    required this.child,
    this.flowDuration = const Duration(seconds: 13),
    this.dimOpacity = 0.46,
    this.animationsEnabled = true,
    this.staticColor = const Color(0xFF2A1026),
  });

  final Widget child;
  final Duration flowDuration;
  final double dimOpacity;
  final bool animationsEnabled;
  final Color staticColor;

  @override
  State<HomeWaterRippleBackdrop> createState() => _HomeWaterRippleBackdropState();
}

class _HomeWaterRippleBackdropState extends State<HomeWaterRippleBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  _WaterRipple? _ripple;
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.flowDuration,
    );
    if (widget.animationsEnabled) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant HomeWaterRippleBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animationsEnabled) {
      _ripple = null;
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _vibrantPaletteColor() {
    final palette = AppColors.waterColors;
    if (palette.isEmpty) return AppColors.accent;
    final base = palette[_rng.nextInt(palette.length)];
    final hsl = HSLColor.fromColor(base);
    return hsl
        .withSaturation((hsl.saturation * 1.2).clamp(0.0, 1.0))
        .withLightness(hsl.lightness.clamp(0.54, 0.80))
        .toColor();
  }

  void _spawnRipple(Offset localPos) {
    if (!mounted || !widget.animationsEnabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _ripple = _WaterRipple(
      origin: localPos,
      color: _vibrantPaletteColor(),
      startMs: now,
      durationMs: 950,
    );
    if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.animationsEnabled) {
      return ColoredBox(
        color: widget.staticColor,
        child: widget.child,
      );
    }

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) => _spawnRipple(event.localPosition),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final now = DateTime.now().millisecondsSinceEpoch;
                    final r = _ripple;
                    if (r != null && now - r.startMs >= r.durationMs) {
                      _ripple = null;
                    }
                    return CustomPaint(
                      painter: _HomeWaterPainter(
                        t: _controller.value,
                        palette: AppColors.waterColors,
                        accent: AppColors.accent,
                        dimOpacity: widget.dimOpacity.clamp(0.20, 0.75),
                        ripple: _ripple,
                        nowMs: now,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _HomeWaterPainter extends CustomPainter {
  const _HomeWaterPainter({
    required this.t,
    required this.palette,
    required this.accent,
    required this.dimOpacity,
    required this.ripple,
    required this.nowMs,
  });

  final double t;
  final List<Color> palette;
  final Color accent;
  final double dimOpacity;
  final _WaterRipple? ripple;
  final int nowMs;

  Color _lerp(Color a, Color b, double amount) => Color.lerp(a, b, amount) ?? a;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final colors = palette.isNotEmpty ? palette : <Color>[accent];
    final count = colors.length;
    final phase = t * count;
    final idx0 = phase.floor() % count;
    final idx1 = (idx0 + 1) % count;
    final frac = phase - phase.floor();

    final cA = _lerp(colors[idx0], colors[idx1], frac);
    final angle = t * math.pi * 2;
    const deepBase = Color(0xFF1A0B1A);

    final flowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(math.cos(angle) * 0.9, math.sin(angle) * 0.9),
        end: Alignment(-math.cos(angle) * 0.9, -math.sin(angle) * 0.9),
        colors: [
          _lerp(deepBase, cA, 0.55),
          const Color(0xFF2A1026),
        ],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, flowPaint);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: dimOpacity),
    );

    final r = ripple;
    if (r == null) return;

    final p = ((nowMs - r.startMs) / r.durationMs).clamp(0.0, 1.0);
    final ease = Curves.easeOutQuart.transform(p);
    final fade = (1.0 - p).clamp(0.0, 1.0);
    final maxReach = math.sqrt(size.width * size.width + size.height * size.height) * 0.55;
    final radius = 16.0 + ease * maxReach;

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..color = r.color.withValues(alpha: fade * 0.78);
    canvas.drawCircle(r.origin, radius, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _HomeWaterPainter oldDelegate) => true;
}
