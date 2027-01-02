import 'package:flutter/material.dart';

/// Flutter replacement for the Xena-style red-packet barrage row.
/// Keep this widget self-contained until it is wired to RoomScreen's
/// sender/profile metadata during the final integration pass.
class RoomGiftTickerCard extends StatelessWidget {
  const RoomGiftTickerCard({
    super.key,
    required this.displayName,
    required this.message,
    this.avatarUrl,
    this.rewardText,
    this.isOwner = false,
    this.isAdmin = false,
    this.vipLabel,
    this.wealthLabel,
    this.glamourLabel,
    this.onTap,
  });

  final String displayName;
  final String message;
  final String? avatarUrl;
  final String? rewardText;
  final bool isOwner;
  final bool isAdmin;
  final String? vipLabel;
  final String? wealthLabel;
  final String? glamourLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        child: SizedBox(
      height: 66,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          Positioned(
            left: 8,
            right: 0,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsetsDirectional.only(
                start: 54,
                end: 12,
                top: 7,
                bottom: 7,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF04B55), Color(0xFF9F183C)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFFFB0A5), width: 1),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x55000000),
                    blurRadius: 9,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isOwner) _tag('OWNER', const Color(0xFFFFD36A)),
                        if (isAdmin) _tag('ADMIN', const Color(0xFFB9A1FF)),
                        if (vipLabel?.isNotEmpty == true) _tag(vipLabel!, const Color(0xFFFFD36A)),
                        if (wealthLabel?.isNotEmpty == true) _tag(wealthLabel!, const Color(0xFFFFC27A)),
                        if (glamourLabel?.isNotEmpty == true) _tag(glamourLabel!, const Color(0xFFFF9DCE)),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFFFEFA0),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (rewardText?.isNotEmpty == true)
                    Text(
                      rewardText!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFFE08A),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
          ),
          PositionedDirectional(
            start: 0,
            child: Container(
              width: 66,
              height: 66,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD36A), Color(0xFFEF596A), Color(0xFF8D42D8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: const [
                  BoxShadow(color: Color(0x77000000), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: ClipOval(
                  child: avatarUrl?.isNotEmpty == true
                      ? Image.network(
                          avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _avatarFallback(),
                        )
                      : _avatarFallback(),
                ),
              ),
            ),
          ),
        ],
      ),
    )),
    );
  }

  Widget _tag(String label, Color color) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 4),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: color.withOpacity(.20),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withOpacity(.8), width: .6),
          ),
          child: Text(
            label,
            style: TextStyle(color: color, fontSize: 8, fontWeight: FontWeight.w900),
          ),
        ),
      );

  Widget _avatarFallback() => Container(
        color: const Color(0xFF4B285D),
        alignment: Alignment.center,
        child: const Icon(Icons.person_rounded, color: Colors.white, size: 30),
      );
}
