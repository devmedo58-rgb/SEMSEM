import 'package:flutter/material.dart';

/// Profile detail sections inspired by the supplied profile XML.
/// UI-only: provide real member data and navigation callbacks from the app later.
class ProfileDetailsSections extends StatelessWidget {
  const ProfileDetailsSections({
    super.key,
    this.achievements = const [],
    this.badges = const [],
    this.relationships = const [],
    this.giftWall = const [],
    this.registrationDate,
    this.onViewAllBadges,
    this.onViewAllRelationships,
    this.onViewAllGifts,
    this.onBadgeTap,
    this.onRelationshipTap,
    this.onGiftTap,
  });

  final List<ProfileAchievementItem> achievements;
  final List<ProfileBadgeItem> badges;
  final List<ProfileRelationshipItem> relationships;
  final List<ProfileGiftItem> giftWall;
  final DateTime? registrationDate;
  final VoidCallback? onViewAllBadges;
  final VoidCallback? onViewAllRelationships;
  final VoidCallback? onViewAllGifts;
  final ValueChanged<ProfileBadgeItem>? onBadgeTap;
  final ValueChanged<ProfileRelationshipItem>? onRelationshipTap;
  final ValueChanged<ProfileGiftItem>? onGiftTap;

  static const Color _panel = Color(0xFF211638);
  static const Color _accent = Color(0xFFB98CFF);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0D0527),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 76),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (achievements.isNotEmpty) ...[
            _sectionTitle('Achievements'),
            const SizedBox(height: 10),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: achievements.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) => _AchievementTile(item: achievements[index]),
              ),
            ),
            const SizedBox(height: 22),
          ],
          _sectionHeader('Badge Gallery', onViewAllBadges),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _accent.withOpacity(0.14)),
            ),
            child: badges.isEmpty
                ? const _EmptyHint(text: 'No badges yet')
                : GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: badges.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 5,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.9,
                    ),
                    itemBuilder: (context, index) {
                      final badge = badges[index];
                      return InkWell(
                        onTap: onBadgeTap == null ? null : () => onBadgeTap!(badge),
                        borderRadius: BorderRadius.circular(10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _NetworkOrIconImage(imageUrl: badge.imageUrl, icon: Icons.workspace_premium_rounded),
                            const SizedBox(height: 4),
                            Text(badge.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white70, fontSize: 9)),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 22),
          _sectionHeader('CP / Relationships', onViewAllRelationships),
          const SizedBox(height: 10),
          if (relationships.isEmpty)
            const _EmptyHint(text: 'No relationships to show')
          else
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: relationships.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = relationships[index];
                  return InkWell(
                    onTap: onRelationshipTap == null ? null : () => onRelationshipTap!(item),
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      width: 82,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(13)),
                      child: Column(
                        children: [
                          Expanded(child: _NetworkOrIconImage(imageUrl: item.photoUrl, icon: Icons.person_rounded, radius: 30)),
                          const SizedBox(height: 5),
                          Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600)),
                          Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: _accent, fontSize: 9)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: 22),
          _sectionHeader('Gift Wall', onViewAllGifts),
          const SizedBox(height: 10),
          if (giftWall.isEmpty)
            const _EmptyHint(text: 'No received gifts yet')
          else ...[
            SizedBox(
              height: 94,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: giftWall.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final gift = giftWall[index];
                  return InkWell(
                    onTap: onGiftTap == null ? null : () => onGiftTap!(gift),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 82,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        children: [
                          Expanded(child: _NetworkOrIconImage(imageUrl: gift.imageUrl, icon: Icons.card_giftcard_rounded, radius: 25)),
                          const SizedBox(height: 4),
                          Text(gift.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 10)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (registrationDate != null) ...[
            const SizedBox(height: 20),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: _panel, borderRadius: BorderRadius.circular(20)),
                child: Text(
                  'Joined ${registrationDate!.day.toString().padLeft(2, '0')}/'
                  '${registrationDate!.month.toString().padLeft(2, '0')}/${registrationDate!.year}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(title,
      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700));

  Widget _sectionHeader(String title, VoidCallback? onViewAll) => Row(
        children: [
          Expanded(child: _sectionTitle(title)),
          if (onViewAll != null)
            InkWell(
              onTap: onViewAll,
              child: const Row(children: [
                Text('View all', style: TextStyle(color: _accent, fontSize: 11)),
                SizedBox(width: 3),
                Icon(Icons.chevron_right_rounded, color: _accent, size: 18),
              ]),
            ),
        ],
      );
}

class ProfileAchievementItem {
  const ProfileAchievementItem({required this.title, this.imageUrl, this.icon = Icons.emoji_events_rounded});
  final String title;
  final String? imageUrl;
  final IconData icon;
}

class ProfileBadgeItem {
  const ProfileBadgeItem({required this.name, this.imageUrl, this.description});
  final String name;
  final String? imageUrl;
  final String? description;
}

class ProfileRelationshipItem {
  const ProfileRelationshipItem({required this.name, required this.label, this.photoUrl});
  final String name;
  final String label;
  final String? photoUrl;
}

class ProfileGiftItem {
  const ProfileGiftItem({required this.name, this.imageUrl});
  final String name;
  final String? imageUrl;
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.item});
  final ProfileAchievementItem item;

  @override
  Widget build(BuildContext context) => Container(
        width: 150,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF211638),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFB98CFF).withOpacity(0.18)),
        ),
        child: Row(children: [
          _NetworkOrIconImage(imageUrl: item.imageUrl, icon: item.icon, radius: 23),
          const SizedBox(width: 8),
          Expanded(child: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600))),
        ]),
      );
}

class _NetworkOrIconImage extends StatelessWidget {
  const _NetworkOrIconImage({required this.imageUrl, required this.icon, this.radius = 20});
  final String? imageUrl;
  final IconData icon;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return ClipOval(
        child: Image.network(imageUrl!, width: radius * 2, height: radius * 2, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _fallback()),
      );
    }
    return _fallback();
  }

  Widget _fallback() => CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF49316B),
        child: Icon(icon, color: const Color(0xFFDEC7FF), size: radius),
      );
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
        decoration: BoxDecoration(color: const Color(0xFF211638), borderRadius: BorderRadius.circular(12)),
        child: Text(text, textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 11)),
      );
}
