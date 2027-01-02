import 'package:flutter/material.dart';

/// Full-screen member photo and achievement viewer.
///
/// Pass the selected member's real profile values and badge list from the
/// existing profile/member model. This widget is presentation-only; it does
/// not fetch or invent membership levels.
class MemberShowcaseScreen extends StatefulWidget {
  const MemberShowcaseScreen({
    super.key,
    required this.displayName,
    required this.avatarUrl,
    required this.memberImages,
    required this.badges,
    required this.level,
    required this.vipLevel,
    required this.nobleLevel,
    required this.charmingLevel,
    this.initialPage = 0,
  });

  final String displayName;
  final String avatarUrl;
  final List<String> memberImages;
  final List<MemberShowcaseBadge> badges;
  final int level;
  final String vipLevel;
  final String nobleLevel;
  final int charmingLevel;
  final int initialPage;

  @override
  State<MemberShowcaseScreen> createState() => _MemberShowcaseScreenState();
}

class MemberShowcaseBadge {
  const MemberShowcaseBadge({
    required this.name,
    required this.imageUrl,
    this.description,
  });

  final String name;
  final String imageUrl;
  final String? description;
}

class _MemberShowcaseScreenState extends State<MemberShowcaseScreen> {
  late final PageController _pageController;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    final pages = _pages;
    _page = pages.isEmpty
        ? 0
        : widget.initialPage.clamp(0, pages.length - 1);
    _pageController = PageController(initialPage: _page);
  }

  List<String> get _pages {
    final images = <String>[];
    if (widget.avatarUrl.isNotEmpty) images.add(widget.avatarUrl);
    for (final url in widget.memberImages) {
      if (url.isNotEmpty && !images.contains(url)) images.add(url);
    }
    return images;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages;
    return Scaffold(
      backgroundColor: const Color(0xFF160D27),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (pages.isNotEmpty)
            Image.network(
              pages[_page],
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.expand(),
            ),
          Container(color: const Color(0xCC180B2B)),
          // Soft purple overlay creates a blurred-gallery feel without
          // requiring an extra blur package.
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF4A2474).withOpacity(.48),
                  const Color(0xFF170D29).withOpacity(.94),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    tooltip: 'إغلاق',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  ),
                ),
                Expanded(
                  child: pages.isEmpty
                      ? const Center(
                          child: Icon(Icons.account_circle,
                              color: Colors.white54, size: 112),
                        )
                      : PageView.builder(
                          controller: _pageController,
                          itemCount: pages.length,
                          onPageChanged: (index) => setState(() => _page = index),
                          itemBuilder: (context, index) => Padding(
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(22),
                              child: Image.network(
                                pages[index],
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.broken_image,
                                      color: Colors.white54, size: 60),
                                ),
                              ),
                            ),
                          ),
                        ),
                ),
                if (pages.length > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${_page + 1} / ${pages.length}',
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                _memberDetails(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _memberDetails() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
      decoration: BoxDecoration(
        color: const Color(0xEE211333),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(color: const Color(0xFF8052B5).withOpacity(.55)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 13),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _statChip('Level', '${widget.level}', Icons.stars),
              _statChip('VIP', widget.vipLevel, Icons.workspace_premium),
              _statChip('Noble', widget.nobleLevel, Icons.diamond),
              _statChip('Charming', '${widget.charmingLevel}', Icons.favorite),
            ],
          ),
          if (widget.badges.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerRight,
              child: Text(
                'الشارات والأوسمة',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: widget.badges.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final badge = widget.badges[index];
                  return SizedBox(
                    width: 66,
                    child: Column(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            badge.imageUrl,
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const SizedBox(
                              width: 48,
                              height: 48,
                              child: Icon(Icons.verified,
                                  color: Colors.amber, size: 34),
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          badge.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 9),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statChip(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF39234F),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF9363C5).withOpacity(.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFFFD36B), size: 15),
          const SizedBox(width: 5),
          Text(
            '$title: $value',
            style: const TextStyle(
                color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
