import 'package:flutter/material.dart';

/// Compact SeMo Chat member profile card. The XML's live/on-air animation
/// is intentionally excluded; this card only shows ordinary online status.
class MemberProfileCard extends StatelessWidget {
  const MemberProfileCard({
    super.key,
    required this.displayName,
    required this.avatarUrl,
    this.isOnline = false,
    this.vipLabel,
    this.nobleLabel,
    this.level,
    this.charmingLevel,
    this.badges = const [],
    this.photoUrls = const [],
    this.signature,
    this.actionLabel,
    this.onAction,
    this.onAvatarTap,
    this.onPhotoTap,
    this.onMorePhotosTap,
    this.onBadgeTap,
    this.glow = true,
  });

  final String displayName;
  final String avatarUrl;
  final bool isOnline;
  final String? vipLabel;
  final String? nobleLabel;
  final int? level;
  final int? charmingLevel;
  final List<MemberProfileBadge> badges;
  final List<String> photoUrls;
  final String? signature;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onAvatarTap;
  final ValueChanged<int>? onPhotoTap;
  final VoidCallback? onMorePhotosTap;
  final ValueChanged<MemberProfileBadge>? onBadgeTap;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(.12)),
          boxShadow: glow
              ? [BoxShadow(color: const Color(0xFF8B4CCB).withOpacity(.16), blurRadius: 22, spreadRadius: 1)]
              : const [],
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF38234F), Color(0xFF21152F), Color(0xFF191124)],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                GestureDetector(
                  onTap: onAvatarTap,
                  child: SizedBox(
                    width: 58, height: 58,
                    child: Stack(children: [
                      Positioned.fill(
                        child: ClipOval(
                          child: Image.network(avatarUrl, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const ColoredBox(
                              color: Color(0xFF49345D),
                              child: Icon(Icons.person, color: Colors.white70, size: 34),
                            )),
                        ),
                      ),
                      Positioned.fill(child: DecoratedBox(
                        decoration: BoxDecoration(shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(.22))),
                      )),
                      if (isOnline)
                        Positioned(right: 1, bottom: 1, child: Container(
                          width: 12, height: 12,
                          decoration: BoxDecoration(color: const Color(0xFF35D477),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF281936), width: 2)),
                        )),
                    ]),
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(displayName, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 7),
                    Wrap(spacing: 5, runSpacing: 5, children: [
                      if (level != null) _tag('Level $level'),
                      if (vipLabel != null && vipLabel!.isNotEmpty) _tag(vipLabel!),
                      if (nobleLabel != null && nobleLabel!.isNotEmpty) _tag(nobleLabel!),
                      if (charmingLevel != null) _tag('Charming $charmingLevel'),
                      ...badges.take(3).map((badge) => GestureDetector(
                        onTap: onBadgeTap == null ? null : () => onBadgeTap!(badge),
                        child: _tag(badge.name),
                      )),
                    ]),
                  ],
                )),
                if (actionLabel != null && actionLabel!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(foregroundColor: Colors.white,
                      backgroundColor: const Color(0xFF8247B8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: const Size(0, 34), shape: const StadiumBorder()),
                    child: Text(actionLabel!, maxLines: 1, style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ]),
              if (photoUrls.isNotEmpty) ...[
                const SizedBox(height: 13),
                SizedBox(height: 66, child: Row(children: [
                  for (var i = 0; i < photoUrls.length.clamp(0, 5); i++)
                    Expanded(child: Padding(
                      padding: EdgeInsets.only(right: i == 4 ? 0 : 4),
                      child: GestureDetector(
                        onTap: () => onPhotoTap?.call(i),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Stack(fit: StackFit.expand, children: [
                            Image.network(photoUrls[i], fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const ColoredBox(
                                color: Color(0xFF49345D),
                                child: Icon(Icons.image, color: Colors.white54))),
                            if (i == 4 && photoUrls.length > 5)
                              Container(color: Colors.black54, alignment: Alignment.center,
                                child: Text('+' + (photoUrls.length - 5).toString(),
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                          ]),
                        ),
                      ),
                    )),
                ])),
                if (photoUrls.length > 5)
                  Align(alignment: Alignment.centerRight,
                    child: TextButton(onPressed: onMorePhotosTap,
                      child: const Text('عرض المزيد', style: TextStyle(color: Color(0xFFD2A8FF)))),
                  ),
              ],
              if (signature != null && signature!.trim().isNotEmpty) ...[
                const SizedBox(height: 11),
                Divider(color: Colors.white.withOpacity(.10), height: 1),
                const SizedBox(height: 9),
                Text(signature!, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white.withOpacity(.78), fontSize: 12)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
    decoration: BoxDecoration(color: const Color(0xFF704394).withOpacity(.58),
      borderRadius: BorderRadius.circular(7),
      border: Border.all(color: Colors.white.withOpacity(.10))),
    child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w600)),
  );
}

class MemberProfileBadge {
  const MemberProfileBadge({required this.name, this.description, this.imageUrl});
  final String name;
  final String? description;
  final String? imageUrl;
}
