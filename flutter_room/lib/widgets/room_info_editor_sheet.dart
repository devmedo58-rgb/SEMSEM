import 'package:flutter/material.dart';

/// Scrollable room information editor sheet.
class RoomInfoEditorSheet extends StatelessWidget {
  const RoomInfoEditorSheet({
    super.key,
    this.cover,
    this.roomLabel = '',
    this.announcement = '',
    this.announcementPicture,
    this.announcementVip,
    this.managerCount = '0/5',
    this.pictureEnabled = true,
    this.applySitDownEnabled = false,
    this.hideMiniCardEnabled = false,
    this.showApplySitDown = false,
    this.showHideMiniCard = false,
    this.adminList,
    this.onEditCover,
    this.onEditLabel,
    this.onEditAnnouncement,
    this.onEditAnnouncementPicture,
    this.onEditManagers,
    this.onPictureChanged,
    this.onApplySitDownChanged,
    this.onHideMiniCardChanged,
    this.topTabs,
  });

  final Widget? cover;
  final String roomLabel;
  final String announcement;
  final Widget? announcementPicture;
  final Widget? announcementVip;
  final String managerCount;
  final bool pictureEnabled;
  final bool applySitDownEnabled;
  final bool hideMiniCardEnabled;
  final bool showApplySitDown;
  final bool showHideMiniCard;
  final Widget? adminList;
  final Widget? topTabs;
  final VoidCallback? onEditCover;
  final VoidCallback? onEditLabel;
  final VoidCallback? onEditAnnouncement;
  final VoidCallback? onEditAnnouncementPicture;
  final VoidCallback? onEditManagers;
  final ValueChanged<bool>? onPictureChanged;
  final ValueChanged<bool>? onApplySitDownChanged;
  final ValueChanged<bool>? onHideMiniCardChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Spacer(flex: 4),
        Expanded(
          flex: 6,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF29213D),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Stack(
              children: [
                SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (topTabs != null) topTabs!,
                      _RoomInfoRow(
                        title: 'Room cover',
                        trailing: cover ??
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: Colors.white10,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.image_outlined,
                                  color: Colors.white54),
                            ),
                        onTap: onEditCover,
                        verticalPadding: 16,
                      ),
                      _RoomInfoRow(
                        title: 'Room label',
                        value: roomLabel,
                        onTap: onEditLabel,
                      ),
                      _RoomInfoRow(
                        title: 'Announcement',
                        value: announcement,
                        onTap: onEditAnnouncement,
                      ),
                      _RoomInfoRow(
                        title: 'Announcement picture',
                        trailing: announcementPicture ??
                            announcementVip ??
                            const SizedBox(width: 24, height: 24),
                        onTap: onEditAnnouncementPicture,
                      ),
                      _RoomInfoRow(
                        title: 'Admins',
                        value: managerCount,
                        onTap: onEditManagers,
                      ),
                      _SwitchRow(
                        title: 'Room picture',
                        value: pictureEnabled,
                        onChanged: onPictureChanged,
                      ),
                      if (showApplySitDown)
                        _SwitchRow(
                          title: 'Apply to take a seat',
                          value: applySitDownEnabled,
                          onChanged: onApplySitDownChanged,
                        ),
                      if (showHideMiniCard)
                        _SwitchRow(
                          title: 'Hide mini card',
                          value: hideMiniCardEnabled,
                          onChanged: onHideMiniCardChanged,
                        ),
                      if (adminList != null) ...[
                        const SizedBox(height: 12),
                        adminList!,
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RoomInfoRow extends StatelessWidget {
  const _RoomInfoRow({
    required this.title,
    this.value,
    this.trailing,
    this.onTap,
    this.verticalPadding = 18,
  });

  final String title;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final double verticalPadding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: verticalPadding),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Colors.white54, fontSize: 16),
              ),
            ),
            if (trailing != null)
              trailing!
            else if (value != null)
              Flexible(
                child: Text(
                  value!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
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

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.value,
    this.onChanged,
  });

  final String title;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(color: Colors.white54, fontSize: 16),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFF9D72F5),
          ),
        ],
      ),
    );
  }
}
