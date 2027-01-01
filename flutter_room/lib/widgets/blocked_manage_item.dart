import 'package:flutter/material.dart';

/// Compact icon-and-label item used in the blocked-member management area.
class BlockedManageItem extends StatelessWidget {
  const BlockedManageItem({
    super.key,
    required this.label,
    required this.icon,
    this.onTap,
    this.width = 88,
    this.iconSize = 24,
    this.labelColor = const Color(0xFFB9A8D8),
    this.enabled = true,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onTap;
  final double width;
  final double iconSize;
  final Color labelColor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: iconSize,
                height: iconSize,
                child: Center(child: icon),
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: enabled ? labelColor : labelColor.withValues(alpha: 0.4),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
