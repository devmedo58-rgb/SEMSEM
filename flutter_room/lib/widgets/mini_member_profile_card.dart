import 'package:flutter/material.dart';

/// Compact member card for SeMo Chat.
/// UI-only: pass member data and connect callbacks to the existing app services.
class MiniMemberProfileCard extends StatelessWidget {
  const MiniMemberProfileCard({
    super.key,
    required this.name,
    this.memberId,
    this.specialId,
    this.country,
    this.age,
    this.gender,
    this.avatarUrl,
    this.coverUrl,
    this.vipLabel,
    this.nobleLabel,
    this.levelLabel,
    this.charmLabel,
    this.badges = const [],
    this.giftPreviewUrls = const [],
    this.isVerified = false,
    this.isCp = false,
    this.cpAvatarUrl,
    this.cpLabel,
    this.primaryActionLabel = 'Add Friend',
    this.onPrimaryAction,
    this.onMessage,
    this.onMore,
    this.onViewAllGifts,
  });

  final String name;
  final String? memberId;
  final String? specialId;
  final String? country;
  final String? age;
  final String? gender;
  final String? avatarUrl;
  final String? coverUrl;
  final String? vipLabel;
  final String? nobleLabel;
  final String? levelLabel;
  final String? charmLabel;
  final List<String> badges;
  final List<String> giftPreviewUrls;
  final bool isVerified;
  final bool isCp;
  final String? cpAvatarUrl;
  final String? cpLabel;
  final String primaryActionLabel;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onMessage;
  final VoidCallback? onMore;
  final VoidCallback? onViewAllGifts;

  static const Color _purple = Color(0xFF9B62FF);
  static const Color _deep = Color(0xFF160B2D);
  static const Color _panel = Color(0xFF24143D);

  Widget _networkImage(String? url, {double? width, double? height}) {
    if (url == null || url.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: _panel,
        alignment: Alignment.center,
        child: const Icon(Icons.person, color: Colors.white54, size: 34),
      );
    }
    return Image.network(
      url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        width: width,
        height: height,
        color: _panel,
        alignment: Alignment.center,
        child: const Icon(Icons.person, color: Colors.white54, size: 34),
      ),
    );
  }

  Widget _tag(String label, {Color color = _purple}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _deep,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _purple.withValues(alpha: 0.65)),
          boxShadow: [
            BoxShadow(
              color: _purple.withValues(alpha: 0.18),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 176,
              child: coverUrl == null || coverUrl!.isEmpty
                  ? const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFF56308A), Color(0xFF21123D), _deep],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    )
                  : _networkImage(coverUrl, height: 176),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 176,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.08),
                      _deep.withValues(alpha: 0.98),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      IconButton(
                        onPressed: onMore,
                        icon: const Icon(Icons.more_horiz, color: Colors.white),
                        tooltip: 'More',
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        width: 104,
                        height: 104,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: _purple, width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: _purple.withValues(alpha: 0.35),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: ClipOval(child: _networkImage(avatarUrl)),
                      ),
                      if (isCp && cpAvatarUrl != null)
                        Positioned(
                          right: -2,
                          bottom: 0,
                          child: Container(
                            width: 38,
                            height: 38,
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: _deep,
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(child: _networkImage(cpAvatarUrl)),
                          ),
                        ),
                    ],
                  ),
                  if (isCp && (cpLabel?.isNotEmpty ?? false)) ...[
                    const SizedBox(height: 7),
                    _tag(cpLabel!, color: const Color(0xFFFF6FAE)),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 5),
                        const Icon(Icons.verified, color: Color(0xFF64C7FF), size: 18),
                      ],
                    ],
                  ),
                  if (specialId?.isNotEmpty == true || memberId?.isNotEmpty == true) ...[
                    const SizedBox(height: 5),
                    Text(
                      specialId?.isNotEmpty == true
                          ? 'ID: $specialId'
                          : 'ID: $memberId',
                      style: const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (country?.isNotEmpty == true) _tag(country!, color: const Color(0xFF43B8C8)),
                      if (gender?.isNotEmpty == true) _tag(gender!, color: const Color(0xFF8E9BFF)),
                      if (age?.isNotEmpty == true) _tag(age!, color: const Color(0xFFFFB45C)),
                      if (levelLabel?.isNotEmpty == true) _tag(levelLabel!),
                      if (charmLabel?.isNotEmpty == true) _tag(charmLabel!, color: const Color(0xFF61C6FF)),
                      if (vipLabel?.isNotEmpty == true) _tag(vipLabel!, color: const Color(0xFFFFC857)),
                      if (nobleLabel?.isNotEmpty == true) _tag(nobleLabel!, color: const Color(0xFFFF6B78)),
                    ],
                  ),
                  if (badges.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'BADGES',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: badges.take(8).map((badge) => _tag(badge)).toList(),
                    ),
                  ],
                  if (giftPreviewUrls.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'GIFT WALL',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: onViewAllGifts,
                          child: const Text('View All', style: TextStyle(color: Color(0xFFC6A5FF), fontSize: 11)),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 54,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: giftPreviewUrls.take(6).length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) => ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: _networkImage(giftPreviewUrls[index], width: 54, height: 54),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onMessage,
                          icon: const Icon(Icons.chat_bubble_outline, size: 16),
                          label: const Text('Message'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: _purple.withValues(alpha: 0.8)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: onPrimaryAction,
                          style: FilledButton.styleFrom(
                            backgroundColor: _purple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                          child: Text(primaryActionLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
