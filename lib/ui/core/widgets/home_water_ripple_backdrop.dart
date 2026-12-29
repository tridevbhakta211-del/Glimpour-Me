import 'dart:math';
import 'package:flutter/material.dart';
import 'package:watersort/ui/core/theme/app_colors.dart';

class HomeWaterRippleBackdrop extends StatefulWidget {
  const HomeWaterRippleBackdrop({
    super.key,
    required this.child,
    this.dimOpacity = 0.68,
    this.animationsEnabled = true,
    this.staticColor,
  });

  final Widget child;
  final double dimOpacity;
  final bool animationsEnabled;
  final Color? staticColor;

  @override
  State<HomeWaterRippleBackdrop> createState() => _HomeWaterRippleBackdropState();
}

class _HomeWaterRippleBackdropState extends State<HomeWaterRippleBackdrop>
    with TickerProviderStateMixin {
  static const int _frameIntervalMs = 42;

  late final AnimationController _flowCtrl;
  late final AnimationController _rippleCtrl;
  Offset? _tapPos;
  Color _rippleColor = AppColors.ripplePalette.first;
  int _colorIdx = 0;
  int _lastPaintMs = 0;
  double _cachedFlowT = 0.0;
  double _cachedRippleT = 0.0;

  @override
  void initState() {
    super.initState();
    _flowCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 14));
    if (widget.animationsEnabled) _flowCtrl.repeat();
    _rippleCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed && mounted) {
          setState(() {
            _cachedRippleT = 0.0;
            _tapPos = null;
          });
        }
      });
  }

  @override
  void dispose() {
    _flowCtrl.dispose();
    _rippleCtrl.dispose();
    super.dispose();
  }

  void _triggerSingleRipple(Offset localPos) {
    if (!widget.animationsEnabled) return;
    _colorIdx = (_colorIdx + 1) % AppColors.ripplePalette.length;
    _lastPaintMs = 0;
    setState(() {
      _tapPos = localPos;
      _rippleColor = AppColors.ripplePalette[_colorIdx];
      _cachedRippleT = 0.01;
    });
    _rippleCtrl.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (e) => _triggerSingleRipple(e.localPosition),
      child: AnimatedBuilder(
        animation: Listenable.merge([_flowCtrl, _rippleCtrl]),
        builder: (context, _) {
          if (!widget.animationsEnabled && widget.staticColor != null) {
            return ColoredBox(color: widget.staticColor!, child: widget.child);
          }
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          final active = _tapPos != null && _rippleCtrl.isAnimating;
          if (_lastPaintMs == 0 || nowMs - _lastPaintMs >= _frameIntervalMs || !active) {
            _lastPaintMs = nowMs;
            _cachedFlowT = _flowCtrl.value;
            _cachedRippleT = _tapPos == null ? 0.0 : _rippleCtrl.value;
          }
          return CustomPaint(
            painter: _WaterFlowAndSingle24FpsRipplePainter(
              flowT: _cachedFlowT,
              rippleT: _cachedRippleT,
              tapPos: _tapPos,
              rippleColor: _rippleColor,
              dimOpacity: widget.dimOpacity,
            ),
            child: widget.child,
          );
        },
      ),
    );
  }
}

class _WaterFlowAndSingle24FpsRipplePainter extends CustomPainter {
  _WaterFlowAndSingle24FpsRipplePainter({
    required this.flowT,
    required this.rippleT,
    required this.tapPos,
    required this.rippleColor,
    required this.dimOpacity,
  });

  final double flowT;
  final double rippleT;
  final Offset? tapPos;
  final Color rippleColor;
  final double dimOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final palette = AppColors.vibrantWaterGradients;
    final scaled = flowT * palette.length;
    final i0 = scaled.floor() % palette.length;
    final i1 = (i0 + 1) % palette.length;
    final mix = scaled - scaled.floor();
    final cA = Color.lerp(palette[i0][0], palette[i1][0], mix)!;
    final cB = Color.lerp(palette[i0][1], palette[i1][1], mix)!;

    final angle = flowT * pi * 2;
    final bgRect = Offset.zero & size;
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(cos(angle) * 0.9, sin(angle) * 0.9),
          end: Alignment(-cos(angle) * 0.9, -sin(angle) * 0.9),
          colors: [cA.withValues(alpha: 0.92), cB.withValues(alpha: 0.85), const Color(0xFF090B1A)],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(bgRect),
    );
    canvas.drawRect(
      bgRect,
      Paint()..color = Colors.black.withValues(alpha: dimOpacity.clamp(0.56, 0.76)),
    );

    if (tapPos != null && rippleT > 0.0 && rippleT < 1.0) {
      final eased = Curves.easeOutQuart.transform(rippleT);
      final fade = pow(1.0 - rippleT, 1.35).toDouble().clamp(0.0, 1.0);
      final radius = 14.0 + eased * max(size.width, size.height) * 0.36;
      final center = tapPos!;

      if (radius > 12) {
        final troughPaint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (8.0 * fade).clamp(1.5, 8.0)
          ..color = Colors.black.withValues(alpha: 0.45 * fade);
        canvas.drawCircle(center, radius - 5, troughPaint);
      }

      final crestPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (11.0 * fade).clamp(2.5, 11.0)
        ..color = rippleColor.withValues(alpha: 0.90 * fade);
      canvas.drawCircle(center, radius, crestPaint);

      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (3.0 * fade).clamp(1.0, 3.0)
        ..color = Colors.white.withValues(alpha: 0.95 * fade);
      canvas.drawCircle(center, radius + 2.0, rimPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WaterFlowAndSingle24FpsRipplePainter old) {
    return old.flowT != flowT ||
        old.rippleT != rippleT ||
        old.tapPos != tapPos ||
        old.rippleColor != rippleColor ||
        old.dimOpacity != dimOpacity;
  }
}
