import 'package:flutter/material.dart';

/// Noble mini edge with a centered circular member avatar.
class NobleMiniEdge extends StatelessWidget {
  const NobleMiniEdge({
    super.key,
    required this.edge,
    required this.avatar,
    this.top = 112,
    this.height = 64,
    this.avatarSize = 64,
    this.borderColor = const Color(0x1AFFFFFF),
    this.borderWidth = 1,
  });

  final Widget edge;
  final ImageProvider avatar;
  final double top;
  final double height;
  final double avatarSize;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Stack(
        children: [
          Positioned(
            top: top,
            left: 0,
            right: 0,
            height: height,
            child: edge,
          ),
          Positioned(
            top: top + (height - avatarSize) / 2,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor,
                    width: borderWidth,
                  ),
                ),
                child: ClipOval(
                  child: Image(
                    image: avatar,
                    width: avatarSize,
                    height: avatarSize,
                    fit: BoxFit.cover,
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
