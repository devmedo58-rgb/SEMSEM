import 'package:flutter/material.dart';

/// Gift/rank summary card translated from the supplied Android XML.
class GiftRankSummaryCard extends StatelessWidget {
  const GiftRankSummaryCard({
    super.key,
    this.giftImage,
    this.rank = '',
    this.amount = '0',
    this.giftName = '',
    this.info = '',
    this.isShown = true,
    this.onVisibilityTap,
    this.coinIcon,
  });

  final Widget? giftImage;
  final Widget? coinIcon;
  final String rank;
  final String amount;
  final String giftName;
  final String info;
  final bool isShown;
  final VoidCallback? onVisibilityTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
      elevation: 4,
      color: const Color(0x05000000),
      shadowColor: const Color(0x0D000000),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(minHeight: 80),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Center(
                          child: Text(
                            rank,
                            maxLines: 1,
                            style: const TextStyle(
                              color: Color(0xFF242423),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 56,
                        height: 56,
                        child: giftImage ??
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.black12,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.card_giftcard,
                                  color: Colors.black45),
                            ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                giftName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF242423),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                info,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xCC242423),
                                  fontSize: 14,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: coinIcon ??
                            const Icon(Icons.monetization_on,
                                size: 20, color: Color(0xFFE0A72E)),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        amount,
                        style: const TextStyle(
                          color: Color(0xFF242423),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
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
              child: InkWell(
                onTap: onVisibilityTap,
                borderRadius: const BorderRadiusDirectional.only(
                  topEnd: Radius.circular(16),
                  bottomStart: Radius.circular(8),
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECECEC),
                    borderRadius: const BorderRadiusDirectional.only(
                      topEnd: Radius.circular(16),
                      bottomStart: Radius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isShown ? Icons.visibility : Icons.visibility_off,
                        size: 16,
                        color: Colors.black87,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        isShown ? 'Shown' : 'Hidden',
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
