import 'package:flutter/material.dart';

/// A compact gift tile for the SeMo Chat gift panel.
///
/// This is a UI-only pending component. Connect [onTap] to the existing
/// gift-send flow so the sender's Xcoins balance is validated and charged
/// by the backend; never deduct currency locally as the source of truth.
class GiftPanelItem extends StatelessWidget {
  const GiftPanelItem({
    super.key,
    required this.name,
    required this.imageUrl,
    required this.price,
    this.fallbackIcon = Icons.card_giftcard,
    this.currencyLabel = 'Xcoins',
    this.isNew = false,
    this.gameplayLabel,
    this.description,
    this.lotteryLabel,
    this.quantityLabel,
    this.weeklyOwnerAvatarUrl,
    this.showExpIcon = false,
    this.onTap,
  });

  final String name;
  final String imageUrl;
  final int price;
  final IconData fallbackIcon;
  final String currencyLabel;
  final bool isNew;
  final String? gameplayLabel;
  final String? description;
  final String? lotteryLabel;
  final String? quantityLabel;
  final String? weeklyOwnerAvatarUrl;
  final bool showExpIcon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: .68);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(minWidth: 88, maxWidth: 116),
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 7),
          decoration: BoxDecoration(
            color: const Color(0xFF251B3B),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF7251A3).withValues(alpha: .48)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: Color(0xFF38294F),
                            child: Icon(fallbackIcon, color: Colors.white70, size: 28),
                          ),
                        ),
                      ),
                    ),
                    if (isNew)
                      const Positioned(
                        top: -3,
                        right: -4,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                          child: SizedBox(width: 9, height: 9),
                        ),
                      ),
                    if (gameplayLabel != null && gameplayLabel!.isNotEmpty)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: -5,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B42D6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              gameplayLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 8, height: 1.2),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 9),
              SizedBox(
                height: 17,
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(showExpIcon ? Icons.bolt : Icons.monetization_on,
                      size: 12, color: showExpIcon ? Colors.lightBlueAccent : const Color(0xFFFFD45C)),
                  const SizedBox(width: 3),
                  Flexible(
                    child: Text(
                      '$price',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFFFD978), fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              if (currencyLabel.isNotEmpty)
                Text(currencyLabel, style: TextStyle(color: muted, fontSize: 8)),
              if (description != null && description!.isNotEmpty)
                Text(description!, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted, fontSize: 8)),
              if (lotteryLabel != null && lotteryLabel!.isNotEmpty)
                _smallTag(lotteryLabel!, const Color(0xFFB84DCE)),
              if (quantityLabel != null && quantityLabel!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(quantityLabel!, style: TextStyle(color: muted, fontSize: 9)),
                ),
              if (weeklyOwnerAvatarUrl != null && weeklyOwnerAvatarUrl!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: CircleAvatar(
                    radius: 9,
                    backgroundImage: NetworkImage(weeklyOwnerAvatarUrl!),
                    onBackgroundImageError: (_, __) {},
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _smallTag(String text, Color color) => Container(
        margin: const EdgeInsets.only(top: 3),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(7)),
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 8)),
      );
}
