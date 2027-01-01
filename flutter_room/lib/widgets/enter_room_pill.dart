import 'package:flutter/material.dart';

/// Compact gradient "Enter Room" pill used on a member mini-card.
class EnterRoomPill extends StatelessWidget {
  const EnterRoomPill({
    super.key,
    this.label = 'Enter Room',
    this.onTap,
    this.leading,
    this.height = 40,
    this.horizontalPadding = 12,
    this.startColor = const Color(0xFF1B72FF),
    this.endColor = const Color(0xFF7D27FF),
  });

  final String label;
  final VoidCallback? onTap;
  final Widget? leading;
  final double height;
  final double horizontalPadding;
  final Color startColor;
  final Color endColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [startColor, endColor],
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 12,
                height: 12,
                child: leading ??
                    const Icon(
                      Icons.graphic_eq_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
              ),
              const SizedBox(width: 2),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
