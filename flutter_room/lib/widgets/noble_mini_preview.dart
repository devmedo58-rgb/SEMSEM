import 'package:flutter/material.dart';

/// Full-screen Noble mini preview with a positioned background and foreground layer.
class NobleMiniPreview extends StatelessWidget {
  const NobleMiniPreview({
    super.key,
    required this.background,
    required this.foreground,
    this.backgroundTop = 100,
    this.backgroundHeight = 250,
    this.backgroundColor = Colors.transparent,
  });

  final Widget background;
  final Widget foreground;
  final double backgroundTop;
  final double backgroundHeight;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: ColoredBox(
        color: backgroundColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: backgroundTop,
              left: 0,
              right: 0,
              height: backgroundHeight,
              child: background,
            ),
            Positioned.fill(child: foreground),
          ],
        ),
      ),
    );
  }
}
