import 'dart:async';
import 'package:flutter/material.dart';
import 'package:watersort/core/ads/daily_app_open_ad.dart';

class BootSplashShell extends StatefulWidget {
  final Widget child;
  final Future<void> Function()? onWarmup;

  const BootSplashShell({
    super.key,
    required this.child,
    this.onWarmup,
  });

  @override
  State<BootSplashShell> createState() => _BootSplashShellState();
}

class _BootSplashShellState extends State<BootSplashShell> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    if (widget.onWarmup != null) {
      unawaited(
        widget.onWarmup!().timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        ),
      );
    }

    if (mounted) {
      setState(() => _ready = true);
    }

    // Delay App Open ad slightly so gameplay/home renders first on slower phones.
    Future<void>.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      unawaited(
        DailyAppOpenAd.showIfNeeded().timeout(
          const Duration(seconds: 5),
          onTimeout: () {},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const ColoredBox(color: Color(0xFF0B1020));
    }
    return widget.child;
  }
}
