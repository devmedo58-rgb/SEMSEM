import 'dart:ui';

import 'package:flutter/material.dart';

/// Room close dialog with minimize/exit choices and a follow suggestion footer.
class RoomCloseChoiceOverlay extends StatelessWidget {
  const RoomCloseChoiceOverlay({
    super.key,
    required this.child,
    this.avatar,
    this.name = '',
    this.genderAge,
    this.description = 'Follow this user',
    this.isFollowing = false,
    this.onMinimize,
    this.onExit,
    this.onFollow,
  });

  /// The room screen shown behind the blurred overlay.
  final Widget child;
  final Widget? avatar;
  final String name;
  final Widget? genderAge;
  final String description;
  final bool isFollowing;
  final VoidCallback? onMinimize;
  final VoidCallback? onExit;
  final VoidCallback? onFollow;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(color: const Color(0xB3000000)),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _CloseChoice(
                    icon: Icons.picture_in_picture_alt_outlined,
                    label: 'Minimize',
                    onTap: onMinimize,
                  ),
                  const SizedBox(width: 48),
                  _CloseChoice(
                    icon: Icons.close_rounded,
                    label: 'Exit',
                    onTap: onExit,
                  ),
                ],
              ),
              const Spacer(),
              _FollowFooter(
                avatar: avatar,
                name: name,
                genderAge: genderAge,
                description: description,
                isFollowing: isFollowing,
                onFollow: onFollow,
              ),
              const SizedBox(height: 34),
            ],
          ),
        ),
      ],
    );
  }
}

class _CloseChoice extends StatelessWidget {
  const _CloseChoice({
    required this.icon,
    required this.label,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 104,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _FollowFooter extends StatelessWidget {
  const _FollowFooter({
    this.avatar,
    required this.name,
    this.genderAge,
    required this.description,
    required this.isFollowing,
    this.onFollow,
  });

  final Widget? avatar;
  final String name;
  final Widget? genderAge;
  final String description;
  final bool isFollowing;
  final VoidCallback? onFollow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 94,
      child: Row(
        children: [
          const SizedBox(width: 16),
          ClipOval(
            child: SizedBox(
              width: 48,
              height: 48,
              child: avatar ??
                  Container(
                    color: Colors.white12,
                    child: const Icon(Icons.person, color: Colors.white54),
                  ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (genderAge != null) ...[
                      const SizedBox(width: 4),
                      genderAge!,
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _FollowButton(
            isFollowing: isFollowing,
            onTap: isFollowing ? null : onFollow,
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.isFollowing, this.onTap});

  final bool isFollowing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        constraints: const BoxConstraints(minWidth: 70),
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: isFollowing
              ? null
              : const LinearGradient(
                  colors: [Color(0xFFFF9F01), Color(0xFFC222FC)],
                ),
          color: isFollowing ? Colors.white.withValues(alpha: 0.05) : null,
        ),
        child: Text(
          isFollowing ? 'Following' : 'Follow',
          style: TextStyle(
            color: isFollowing ? Colors.white30 : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
