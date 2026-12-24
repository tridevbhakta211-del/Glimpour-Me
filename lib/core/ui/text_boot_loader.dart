import 'dart:async';
import 'package:flutter/material.dart';

class TextBootLoader extends StatefulWidget {
  final Future<void> Function()? onInit;
  final WidgetBuilder builder;
  final Duration minShowDuration;
  final Duration maxWaitDuration;

  const TextBootLoader({
    super.key,
    required this.builder,
    this.onInit,
    this.minShowDuration = const Duration(milliseconds: 450),
    this.maxWaitDuration = const Duration(seconds: 4),
  });

  @override
  State<TextBootLoader> createState() => _TextBootLoaderState();
}

class _TextBootLoaderState extends State<TextBootLoader> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _runStartup();
  }

  Future<void> _runStartup() async {
    final minDelay = Future<void>.delayed(widget.minShowDuration);
    final initTask = widget.onInit != null
        ? widget.onInit!().timeout(widget.maxWaitDuration, onTimeout: () {})
        : Future<void>.value();

    try {
      await Future.wait([initTask, minDelay]);
    } catch (_) {
      // Never block opening the game if a background task fails.
    }

    if (mounted) {
      setState(() => _ready = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) {
      return widget.builder(context);
    }

    return const Scaffold(
      backgroundColor: Color(0xFF0B0D12),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Loading... The game is getting ready to improve your IQ 🤓.. hang on till it updates your neurones 🧠',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 18),
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
