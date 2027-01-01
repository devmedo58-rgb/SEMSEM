import 'package:flutter/material.dart';

/// Bottom action menu for group member management.
class GroupMemberBottomMenu extends StatelessWidget {
  const GroupMemberBottomMenu({
    super.key,
    this.showKickOut = true,
    this.showSetAdmin = true,
    this.onKickOut,
    this.onSetAdmin,
    this.onCancel,
  });

  final bool showKickOut;
  final bool showSetAdmin;
  final VoidCallback? onKickOut;
  final VoidCallback? onSetAdmin;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF30283D),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showKickOut)
            _MenuAction(
              label: 'Kick out of group',
              onTap: onKickOut,
            ),
          if (showSetAdmin)
            _MenuAction(
              label: 'Set as administrator',
              onTap: onSetAdmin,
            ),
          if (showKickOut || showSetAdmin)
            Container(height: 8, color: Colors.black.withValues(alpha: 0.10)),
          _MenuAction(
            label: 'Cancel',
            onTap: onCancel ?? () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}

class _MenuAction extends StatelessWidget {
  const _MenuAction({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          shape: const RoundedRectangleBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
