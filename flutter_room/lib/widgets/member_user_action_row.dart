import 'package:flutter/material.dart';

/// Four equally spaced actions displayed beneath a member mini profile.
class MemberUserActionRow extends StatelessWidget {
  const MemberUserActionRow({
    super.key,
    this.visible = false,
    this.onChat,
    this.onFollow,
    this.onRemind,
    this.onGift,
    this.chatIcon,
    this.followIcon,
    this.remindIcon,
    this.giftIcon,
    this.chatLabel = 'Chat',
    this.followLabel = 'Follow',
    this.remindLabel = 'Remind',
    this.giftLabel = 'Send Gift',
    this.labelColor = const Color(0x80FFFFFF),
  });

  final bool visible;
  final VoidCallback? onChat;
  final VoidCallback? onFollow;
  final VoidCallback? onRemind;
  final VoidCallback? onGift;
  final Widget? chatIcon;
  final Widget? followIcon;
  final Widget? remindIcon;
  final Widget? giftIcon;
  final String chatLabel;
  final String followLabel;
  final String remindLabel;
  final String giftLabel;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16, left: 16, right: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _MemberAction(
              icon: chatIcon ?? const Icon(Icons.chat_outlined),
              label: chatLabel,
              onTap: onChat,
              labelColor: labelColor,
            ),
          ),
          Expanded(
            child: _MemberAction(
              icon: followIcon ?? const Icon(Icons.person_add_alt_1),
              label: followLabel,
              onTap: onFollow,
              labelColor: labelColor,
            ),
          ),
          Expanded(
            child: _MemberAction(
              icon: remindIcon ?? const Icon(Icons.alternate_email),
              label: remindLabel,
              onTap: onRemind,
              labelColor: labelColor,
            ),
          ),
          Expanded(
            child: _MemberAction(
              icon: giftIcon ?? const Icon(Icons.card_giftcard),
              label: giftLabel,
              onTap: onGift,
              labelColor: labelColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberAction extends StatelessWidget {
  const _MemberAction({
    required this.icon,
    required this.label,
    required this.labelColor,
    this.onTap,
  });

  final Widget icon;
  final String label;
  final Color labelColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              height: 32,
              child: Center(
                child: IconTheme(
                  data: const IconThemeData(size: 32, color: Colors.white),
                  child: icon,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: labelColor,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
