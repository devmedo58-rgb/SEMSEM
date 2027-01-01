import 'package:flutter/material.dart';

/// Scrollable member profile mini-card based on the supplied Android layout.
/// The room screen supplies profile data, badges, gift-wall items and actions.
class ProfileMiniCard extends StatelessWidget {
  const ProfileMiniCard({
    super.key,
    required this.name,
    this.uid,
    this.country,
    this.avatar,
    this.cardBackground,
    this.decoration,
    this.cpIcon,
    this.cpAvatar,
    this.isCp = false,
    this.isOfficial = false,
    this.isVerified = false,
    this.isVipPrivate = false,
    this.identityLabel,
    this.roleLabel,
    this.badges = const [],
    this.honors = const [],
    this.giftItems = const [],
    this.onMore,
    this.onViewAllGifts,
    this.bottomActions,
    this.backgroundColor = const Color(0xFF21193E),
  });

  final String name;
  final String? uid, country, identityLabel, roleLabel;
  final ImageProvider? avatar, cardBackground, decoration, cpIcon, cpAvatar;
  final bool isCp, isOfficial, isVerified, isVipPrivate;
  final List<Widget> badges, honors, giftItems;
  final VoidCallback? onMore, onViewAllGifts;
  final Widget? bottomActions;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF21182F),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _profileHeader(context)),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (honors.isNotEmpty) ...[
                            const Text('Honors', style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 8),
                            Wrap(spacing: 6, runSpacing: 6, children: honors),
                            const SizedBox(height: 14),
                          ],
                          if (giftItems.isNotEmpty) ...[
                            Row(
                              children: [
                                const Expanded(
                                  child: Text('Gift Wall', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                                ),
                                InkWell(
                                  onTap: onViewAllGifts,
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('View all', style: TextStyle(color: Color(0xFFC9B4F4), fontSize: 12)),
                                      SizedBox(width: 3),
                                      Icon(Icons.chevron_right, color: Color(0xFFC9B4F4), size: 17),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, runSpacing: 8, children: giftItems),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (bottomActions != null) ...[
              Container(
                height: 30,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x0021193E), Color(0xFF21193E)],
                  ),
                ),
              ),
              Container(
                width: double.infinity,
                color: backgroundColor,
                padding: const EdgeInsets.only(bottom: 10),
                child: bottomActions!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _profileHeader(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 100),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: SizedBox(
              width: double.infinity,
              height: MediaQuery.sizeOf(context).width * 375 / 250,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (cardBackground != null)
                    Image(image: cardBackground!, fit: BoxFit.cover)
                  else
                    ColoredBox(color: backgroundColor),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x4D21193E), Color(0xFF21193E)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (decoration != null)
          Positioned(
            top: 78,
            left: 0,
            right: 0,
            height: MediaQuery.sizeOf(context).width / 6,
            child: Image(image: decoration!, fit: BoxFit.contain),
          ),
        Positioned(
          top: 48,
          left: 0,
          right: 0,
          child: Center(
            child: _avatar(120, avatar, decorated: true),
          ),
        ),
        if (isCp)
          Positioned(
            top: 48,
            left: 0,
            right: 0,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (avatar != null) _avatar(84, avatar, decorated: true),
                  const SizedBox(width: 4),
                  if (cpIcon != null) _avatar(64, cpIcon),
                  const SizedBox(width: 4),
                  if (cpAvatar != null) _avatar(84, cpAvatar, decorated: true),
                ],
              ),
            ),
          ),
        Positioned(
          top: 8,
          right: 12,
          child: IconButton(
            onPressed: onMore,
            icon: const Icon(Icons.more_horiz, color: Colors.white),
            style: IconButton.styleFrom(backgroundColor: Colors.black26),
          ),
        ),
        Positioned(
          top: 184,
          left: 24,
          right: 24,
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (isVerified) const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Icon(Icons.verified, color: Color(0xFF75B9FF), size: 18),
                  ),
                  if (isOfficial) const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text('OFFICIAL', style: TextStyle(color: Color(0xFFE5C477), fontSize: 9, letterSpacing: .5)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (uid != null || country != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (uid != null) Text(uid!, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    if (uid != null && country != null)
                      Container(width: 1, height: 10, margin: const EdgeInsets.symmetric(horizontal: 8), color: Colors.white30),
                    if (country != null) Text(country!, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ],
                ),
              if (roleLabel != null || identityLabel != null) ...[
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 5,
                  children: [
                    if (roleLabel != null) _tag(roleLabel!),
                    if (identityLabel != null) _tag(identityLabel!),
                    if (isVipPrivate) _tag('VIP Privacy'),
                  ],
                ),
              ],
              if (badges.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(alignment: WrapAlignment.center, spacing: 4, runSpacing: 4, children: badges),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatar(double size, ImageProvider? image, {bool decorated = false}) {
    return Container(
      width: size,
      height: size,
      padding: decorated ? const EdgeInsets.all(4) : EdgeInsets.zero,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF5A466F),
        border: decorated ? Border.all(color: const Color(0xFFD9C2FF), width: 2) : null,
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 10)],
      ),
      child: ClipOval(
        child: image == null
            ? Icon(Icons.person, color: Colors.white70, size: size * .48)
            : Image(image: image, fit: BoxFit.cover),
      ),
    );
  }

  Widget _tag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: Colors.white.withOpacity(.12), borderRadius: BorderRadius.circular(5)),
    child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10)),
  );
}
