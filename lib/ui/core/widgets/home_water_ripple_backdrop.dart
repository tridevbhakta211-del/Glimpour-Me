import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:watersort/ui/core/theme/app_colors.dart';
import 'package:watersort/core/feedback/glimpour_wiring.dart';

class _WaterRipple {
  _WaterRipple({
    required this.origin,
    required this.color,
    required this.secondaryColor,
    required this.startMs,
    required this.durationMs,
  });

  final Offset origin;
  final Color color;
  final Color secondaryColor;
  final int startMs;
  final int durationMs;
}

class HomeWaterRippleBackdrop extends StatefulWidget {
  const HomeWaterRippleBackdrop({
    super.key,
    required this.child,
    this.flowDuration = const Duration(seconds: 13),
    this.dimOpacity = 0.46,
  });

  final Widget child;
  final Duration flowDuration;
  final double dimOpacity;

  @override
  State<HomeWaterRippleBackdrop> createState() => _HomeWaterRippleBackdropState();
}

class _HomeWaterRippleBackdropState extends State<HomeWaterRippleBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final List<_WaterRipple> _ripples = [];
  final math.Random _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.flowDuration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _vibrantPaletteColor(int offset) {
    final palette = AppColors.waterColors;
    if (palette.isEmpty) return AppColors.accent;
    final idx = (_rng.nextInt(palette.length) + offset) % palette.length;
    final base = palette[idx];
    final hsl = HSLColor.fromColor(base);
    return hsl
        .withSaturation((hsl.saturation * 1.25).clamp(0.0, 1.0))
        .withLightness(hsl.lightness.clamp(0.54, 0.82))
        .toColor();
  }

  void _spawnRipple(Offset localPos) {
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _ripples.removeWhere((r) => now - r.startMs >= r.durationMs);
    while (_ripples.length >= 1) {
      _ripples.removeAt(0);
    }
    _ripples.clear();
    _ripples.add(
      _WaterRipple(
        origin: localPos,
        color: _vibrantPaletteColor(0),
        secondaryColor: _vibrantPaletteColor(2),
        startMs: now,
        durationMs: 1050 + _rng.nextInt(320),
      ),
    );
    if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    _ripples.removeWhere((r) => now - r.startMs >= r.durationMs);
                    return CustomPaint(
                      painter: _HomeWaterPainter(
                        t: _controller.value,
                        palette: AppColors.waterColors,
                        accent: AppColors.accent,
                        dimOpacity: widget.dimOpacity.clamp(0.20, 0.75),
                        ripples: List<_WaterRipple>.unmodifiable(_ripples),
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
    required this.ripples,
    required this.nowMs,
  });

  final double t;
  final List<Color> palette;
  final Color accent;
  final double dimOpacity;
  final List<_WaterRipple> ripples;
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
    final idx2 = (idx0 + 3) % count;
    final frac = phase - phase.floor();

    final cA = _lerp(colors[idx0], colors[idx1], frac);
    final cB = _lerp(colors[idx1], colors[idx2], frac);
    final cC = _lerp(colors[idx2], colors[idx0], frac);

    final angle = t * math.pi * 2;
    final begin = Alignment(math.cos(angle) * 0.95, math.sin(angle) * 0.95);
    final end = Alignment(-math.cos(angle) * 0.95, -math.sin(angle) * 0.95);

    const deepBase = Color(0xFF080D17);
    final flowPaint = Paint()
      ..shader = LinearGradient(
        begin: begin,
        end: end,
        colors: [
          _lerp(deepBase, cA, 0.62),
          _lerp(deepBase, cB, 0.56),
          _lerp(deepBase, cC, 0.58),
          _lerp(deepBase, cA, 0.48),
        ],
        stops: const [0.0, 0.34, 0.70, 1.0],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, flowPaint);

    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: dimOpacity),
    );

    // Full-screen reach from any tap point to the farthest corner.
    final maxReach = math.sqrt(size.width * size.width + size.height * size.height) * 0.92;

    for (final r in ripples) {
      final p = ((nowMs - r.startMs) / r.durationMs).clamp(0.0, 1.0);
      final ease = Curves.easeOutQuart.transform(p);
      final fade = math.pow(1.0 - p, 1.35).toDouble().clamp(0.0, 1.0);
      final radius = 18.0 + ease * maxReach;

      // Soft colored water wash inside the expanding wave.
      final washRect = Rect.fromCircle(center: r.origin, radius: radius);
      final washPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            r.color.withValues(alpha: fade * 0.22),
            r.secondaryColor.withValues(alpha: fade * 0.14),
            r.color.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(washRect);
      canvas.drawCircle(r.origin, radius, washPaint);

      // 3D refraction shadow just behind the crest.
      if (radius > 14) {
        final shadowPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.0 + fade * 10.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8)
          ..color = Colors.black.withValues(alpha: fade * 0.42);
        canvas.drawCircle(r.origin, (radius - 7.0).clamp(1.0, maxReach), shadowPaint);
      }

      // Main vibrant crest.
      final crestPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 + fade * 6.5
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
        ..color = r.color.withValues(alpha: fade * 0.72);
      canvas.drawCircle(r.origin, radius, crestPaint);

      // Crisp specular highlight rim for 3D depth.
      final highlightPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0 + fade * 2.2
        ..color = Colors.white.withValues(alpha: fade * 0.45);
      canvas.drawCircle(r.origin, radius + 2.5, highlightPaint);

      // Secondary inner echo ring.
      final innerRadius = radius * 0.64;
      if (innerRadius > 10) {
        final innerPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2 + fade * 3.0
          ..color = r.secondaryColor.withValues(alpha: fade * 0.42);
        canvas.drawCircle(r.origin, innerRadius, innerPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HomeWaterPainter oldDelegate) => true;
}
