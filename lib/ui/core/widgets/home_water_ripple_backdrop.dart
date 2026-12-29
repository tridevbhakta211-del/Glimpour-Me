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
  late final AnimationController _flowCtrl;
  late final AnimationController _rippleCtrl;
  Offset? _tapPos;
  Color _rippleColor = AppColors.ripplePalette.first;
  int _colorIdx = 0;

  @override
  void initState() {
    super.initState();
    _flowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    if (widget.animationsEnabled) {
      _flowCtrl.repeat();
    }
    _rippleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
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
    setState(() {
      _tapPos = localPos;
      _rippleColor = AppColors.ripplePalette[_colorIdx];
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
          return CustomPaint(
            painter: _WaterFlowAnd3DRipplePainter(
              flowT: _flowCtrl.value,
              rippleT: _tapPos == null ? 0.0 : _rippleCtrl.value,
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

class _WaterFlowAnd3DRipplePainter extends CustomPainter {
  _WaterFlowAnd3DRipplePainter({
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
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment(cos(angle) * 0.9, sin(angle) * 0.9),
        end: Alignment(-cos(angle) * 0.9, -sin(angle) * 0.9),
        colors: [
          cA.withValues(alpha: 0.92),
          cB.withValues(alpha: 0.85),
          const Color(0xFF090B1A),
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(bgRect);
    canvas.drawRect(bgRect, bgPaint);

    final wavePaint = Paint()
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.screen;
    for (int band = 0; band < 3; band++) {
      final path = Path();
      final baseY = size.height * (0.22 + band * 0.28);
      path.moveTo(0, size.height);
      for (double x = 0; x <= size.width; x += 24) {
        final phase = (x / size.width) * pi * 2 + angle * (band + 1) * 0.6;
        final y = baseY + sin(phase) * 34;
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.close();
      wavePaint.color = (band.isEven ? cA : cB).withValues(alpha: 0.14);
      canvas.drawPath(path, wavePaint);
    }

    canvas.drawRect(
      bgRect,
      Paint()..color = Colors.black.withValues(alpha: dimOpacity.clamp(0.56, 0.76)),
    );

    if (tapPos != null && rippleT > 0.0 && rippleT < 1.0) {
      final eased = Curves.easeOutCubic.transform(rippleT);
      final fade = (1.0 - rippleT).clamp(0.0, 1.0);
      final maxR = max(size.width, size.height) * 0.44;
      final radius = 16.0 + eased * maxR;
      final center = tapPos!;

      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              Colors.transparent,
              rippleColor.withValues(alpha: 0.16 * fade),
              Colors.transparent,
            ],
            stops: const [0.65, 0.90, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );

      if (radius > 10) {
        canvas.drawCircle(
          center,
          radius - 6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (10 * fade).clamp(1.5, 10.0)
            ..color = Colors.black.withValues(alpha: 0.42 * fade),
        );
      }

      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (14 * fade).clamp(2.5, 14.0)
          ..color = rippleColor.withValues(alpha: 0.88 * fade)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0 * fade + 0.5),
      );

      canvas.drawCircle(
        center,
        radius + 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (3.5 * fade).clamp(0.8, 3.5)
          ..color = Colors.white.withValues(alpha: 0.92 * fade),
      );

      if (rippleT > 0.14) {
        final echoT = ((rippleT - 0.14) / 0.86).clamp(0.0, 1.0);
        final echoFade = (1.0 - echoT).clamp(0.0, 1.0);
        final echoR = 12.0 + Curves.easeOutCubic.transform(echoT) * maxR * 0.62;
        canvas.drawCircle(
          center,
          echoR,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (2.5 * echoFade).clamp(0.6, 2.5)
            ..color = Colors.white.withValues(alpha: 0.48 * echoFade),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WaterFlowAnd3DRipplePainter old) => true;
}
