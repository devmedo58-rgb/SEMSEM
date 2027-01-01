import 'package:flutter/material.dart';

/// Compact member action popover translated from the supplied Android XML.
/// Ban is deliberately shown only to the room owner.
class MemberActionPopover extends StatelessWidget {
  const MemberActionPopover({
    super.key,
    this.showHostActions = false,
    this.showHostMute = false,
    this.showHostKick = false,
    this.showAnchorActions = false,
    this.showAdmin = false,
    this.showCall = false,
    this.showBan = false,
    this.showKick = false,
    this.isOwner = false,
    this.onHostMute,
    this.onHostKick,
    this.onAdmin,
    this.onCall,
    this.onBan,
    this.onKick,
  });

  final bool showHostActions;
  final bool showHostMute;
  final bool showHostKick;
  final bool showAnchorActions;
  final bool showAdmin;
  final bool showCall;
  final bool showBan;
  final bool showKick;
  final bool isOwner;

  final VoidCallback? onHostMute;
  final VoidCallback? onHostKick;
  final VoidCallback? onAdmin;
  final VoidCallback? onCall;
  final VoidCallback? onBan;
  final VoidCallback? onKick;

  static const Color _popover = Color(0xFF30283D);
  static const Color _accent = Color(0xFFB58BFF);

  @override
  Widget build(BuildContext context) {
    final hostButtons = <Widget>[
      if (showHostMute)
        _ActionButton(
          icon: Icons.mic_off_outlined,
          label: 'Mute host',
          onTap: onHostMute,
        ),
      if (showHostKick)
        _ActionButton(
          icon: Icons.person_remove_outlined,
          label: 'Kick host',
          onTap: onHostKick,
        ),
    ];

    final anchorButtons = <Widget>[
      if (showAdmin)
        _ActionButton(
          icon: Icons.admin_panel_settings_outlined,
          label: 'Admin',
          onTap: onAdmin,
        ),
      if (showCall)
        _ActionButton(
          icon: Icons.call_outlined,
          label: 'Invite',
          onTap: onCall,
        ),
      if (isOwner && showBan)
        _ActionButton(
          icon: Icons.block_outlined,
          label: 'Ban',
          onTap: onBan,
          danger: true,
        ),
      if (showKick)
        _ActionButton(
          icon: Icons.logout,
          label: 'Kick',
          onTap: onKick,
        ),
    ];

    return Material(
      color: _popover,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showHostActions && hostButtons.isNotEmpty)
              _ActionRow(children: hostButtons),
            if (showAnchorActions && anchorButtons.isNotEmpty) ...[
              if (showHostActions && hostButtons.isNotEmpty)
                const SizedBox(height: 16),
              _ActionRow(children: anchorButtons),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: children,
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 75,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor:
              danger ? const Color(0xFFFF7777) : const Color(0xFFE8DFFF),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 23),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, height: 1.15),
            ),
          ],
        ),
      ),
    );
  }
}
