import 'package:flutter/material.dart';

/// Compact item used in the Mystery Box result strip.
class MysteryBoxResultCard extends StatelessWidget {
  const MysteryBoxResultCard({
    super.key,
    required this.giftIcon,
    required this.price,
    required this.count,
    this.coinIcon,
    this.backgroundColor = const Color(0xFF332344),
    this.countBackgroundColor = const Color(0xFF8E3BC2),
    this.onTap,
  });

  final Widget giftIcon;
  final String price;
  final String count;
  final Widget? coinIcon;
  final Color backgroundColor;
  final Color countBackgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 52,
          height: 52,
          margin: const EdgeInsetsDirectional.only(end: 4),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: Colors.white.withOpacity(.10)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 32, height: 32, child: Center(child: giftIcon)),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 12,
                          height: 12,
                          child: coinIcon ??
                              const Icon(Icons.monetization_on, size: 12, color: Color(0xFFFFD45C)),
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              height: 1,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 14, minWidth: 14),
                  padding: const EdgeInsetsDirectional.symmetric(horizontal: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: countBackgroundColor,
                    borderRadius: const BorderRadiusDirectional.only(
                      topEnd: Radius.circular(6),
                      bottomStart: Radius.circular(5),
                    ),
                  ),
                  child: Text(
                    count,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1,
                    ),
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
