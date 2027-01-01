import 'package:flutter/material.dart';

/// General room information/settings panel translated from the supplied XML.
class RoomInfoGeneralSettings extends StatelessWidget {
  const RoomInfoGeneralSettings({
    super.key,
    this.tabBar,
    this.roomCover,
    this.roomLabel = '',
    this.roomId = '',
    this.adminCount = '0',
    this.micMode = '',
    this.isLocked = false,
    this.onEditRoom,
    this.onEditBackground,
    this.onEditAdmins,
    this.onEditMicMode,
    this.onLockChanged,
  });

  final Widget? tabBar;
  final Widget? roomCover;
  final String roomLabel;
  final String roomId;
  final String adminCount;
  final String micMode;
  final bool isLocked;
  final VoidCallback? onEditRoom;
  final VoidCallback? onEditBackground;
  final VoidCallback? onEditAdmins;
  final VoidCallback? onEditMicMode;
  final ValueChanged<bool>? onLockChanged;

  static const Color _muted = Color(0x80FFFFFF);
  static const Color _bright = Color(0xE6FFFFFF);
  static const Color _accent = Color(0xFF9B70F4);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: Directionality.of(context),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (tabBar != null) tabBar!,
            const SizedBox(height: 16),
            InkWell(
              onTap: onEditRoom,
              borderRadius: BorderRadius.circular(10),
              child: Row(
                children: [
                  SizedBox(
                    width: 80,
                    height: 80,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: roomCover ??
                          Container(
                            color: Colors.white10,
                            child: const Icon(Icons.image_outlined,
                                color: Colors.white54, size: 30),
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          roomLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          roomId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _muted, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white54),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _SettingRow(
              title: 'Room background',
              onTap: onEditBackground,
            ),
            _SettingRow(
              title: 'Admins',
              value: adminCount,
              onTap: onEditAdmins,
            ),
            _SettingRow(
              title: 'Mic mode',
              value: micMode,
              onTap: onEditMicMode,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Lock room',
                      style: TextStyle(
                        color: _bright,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: isLocked,
                    onChanged: onLockChanged,
                    activeColor: _accent,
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

class _SettingRow extends StatelessWidget {
  const _SettingRow({required this.title, this.value, this.onTap});

  final String title;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0x80FFFFFF),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (value != null)
              Flexible(
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xE6FFFFFF),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: Colors.white70, size: 24),
          ],
        ),
      ),
    );
  }
}
