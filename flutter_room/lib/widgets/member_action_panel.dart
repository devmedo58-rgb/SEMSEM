import 'package:flutter/material.dart';

/// Action popover shown for a member mini-card.
/// Visibility and permissions are supplied by the room screen.
class MemberActionPanel extends StatelessWidget {
  const MemberActionPanel({
    super.key,
    this.showManageActions = false,
    this.showSelfActions = true,
    this.showAdmin = false,
    this.showMic = false,
    this.showInvite = false,
    this.showBan = false,
    this.showStandUp = false,
    this.showKick = false,
    this.showSelfMic = true,
    this.showSelfStandUp = true,
    this.onAdmin,
    this.onMic,
    this.onInvite,
    this.onBan,
    this.onStandUp,
    this.onKick,
    this.onSelfMic,
    this.onSelfStandUp,
  });

  final bool showManageActions, showSelfActions;
  final bool showAdmin, showMic, showInvite, showBan, showStandUp, showKick;
  final bool showSelfMic, showSelfStandUp;
  final VoidCallback? onAdmin, onMic, onInvite, onBan, onStandUp, onKick;
  final VoidCallback? onSelfMic, onSelfStandUp;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      if (showAdmin) _action('Admin', Icons.admin_panel_settings_outlined, onAdmin),
      if (showMic) _action('Mic', Icons.mic_none_rounded, onMic),
      if (showInvite) _action('Invite', Icons.mail_outline_rounded, onInvite),
      if (showBan) _action('Ban', Icons.block_rounded, onBan),
      if (showStandUp) _action('Down', Icons.person_remove_alt_1_rounded, onStandUp),
      if (showKick) _action('Kick', Icons.logout_rounded, onKick),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: const BoxDecoration(
        color: Color(0xFF302344),
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showManageActions && actions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: actions,
            ),
          ],
          if (showSelfActions && (showSelfMic || showSelfStandUp)) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (showSelfMic)
                  SizedBox(width: 75, child: _action('Mic', Icons.mic_rounded, onSelfMic)),
                if (showSelfMic && showSelfStandUp) const SizedBox(width: 8),
                if (showSelfStandUp)
                  SizedBox(width: 75, child: _action('Down', Icons.person_remove_alt_1_rounded, onSelfStandUp)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _action(String label, IconData icon, VoidCallback? onTap) {
    return SizedBox(
      width: 75,
      child: Material(
        color: Colors.white.withOpacity(.07),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 19, color: const Color(0xFFE7DDF5)),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
