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
    this.flowDuration = const Duration(seconds: 14),
    this.dimOpacity = 0.42,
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

  Color _pickRandomPaletteColor() {
    final palette = AppColors.waterColors;
    if (palette.isEmpty) return AppColors.accent;
    final base = palette[_rng.nextInt(palette.length)];
    final shift = (_rng.nextDouble() - 0.5) * 0.25;
    return Color.lerp(base, AppColors.accent, shift.abs().clamp(0.0, 0.35)) ?? base;
  }

  void _spawnRipple(Offset localPos) {
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    _ripples.removeWhere((r) => now - r.startMs >= r.durationMs);
    if (_ripples.length >= 7) {
      _ripples.removeAt(0);
    }
    _ripples.add(
      _WaterRipple(
        origin: localPos,
        color: _pickRandomPaletteColor(),
        startMs: now,
        durationMs: 720 + _rng.nextInt(280),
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
                        dimOpacity: widget.dimOpacity.clamp(0.15, 0.75),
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

    const deepBase = Color(0xFF090D16);
    final flowPaint = Paint()
      ..shader = LinearGradient(
        begin: begin,
        end: end,
        colors: [
          _lerp(deepBase, cA, 0.42),
          _lerp(deepBase, cB, 0.36),
          _lerp(deepBase, cC, 0.38),
          _lerp(deepBase, cA, 0.32),
        ],
        stops: const [0.0, 0.36, 0.72, 1.0],
      ).createShader(Offset.zero & size);

    canvas.drawRect(Offset.zero & size, flowPaint);

    // Dimming veil so foreground labels/buttons stay crisp over shifting colors.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.black.withValues(alpha: dimOpacity),
    );

    final maxR = math.max(size.width, size.height) * 0.38;
    for (final r in ripples) {
      final p = ((nowMs - r.startMs) / r.durationMs).clamp(0.0, 1.0);
      final ease = Curves.easeOutCubic.transform(p);
      final fade = (1.0 - p).clamp(0.0, 1.0);

      final ring = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 + fade * 4.0
        ..color = r.color.withValues(alpha: fade * 0.52);
      canvas.drawCircle(r.origin, 14 + ease * maxR, ring);

      final wave = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 + fade * 2.0
        ..color = Colors.white.withValues(alpha: fade * 0.18);
      canvas.drawCircle(r.origin, 8 + ease * maxR * 0.62, wave);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeWaterPainter oldDelegate) => true;
}
