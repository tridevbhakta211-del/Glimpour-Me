import 'package:flutter/material.dart';

class TrikWatermark extends StatelessWidget {
  static const String text =
      'Made With Love By Tridev Bhakta (TRIK LABS) Thank you Family!';

  final Widget child;

  const TrikWatermark({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF080D17),
      child: Column(
        children: [
          Expanded(child: child),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: IgnorePointer(
              ignoring: true,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                      decoration: TextDecoration.none,
                      color: Colors.white.withValues(alpha: 0.52),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
