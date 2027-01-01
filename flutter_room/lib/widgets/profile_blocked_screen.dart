import 'package:flutter/material.dart';

/// Blocked profile screen with an unblock action and optional room controls.
class ProfileBlockedScreen extends StatelessWidget {
  const ProfileBlockedScreen({
    super.key,
    this.description = 'You have blocked this member.',
    this.unblockLabel = 'Unblock',
    this.onUnblock,
    this.showRoomManagement = false,
    this.showAudioManagement = false,
    this.showLiveManagement = false,
    this.audioActions = const [],
    this.liveActions = const [],
    this.backgroundColor = const Color(0xFF0D0527),
  });

  final String description;
  final String unblockLabel;
  final VoidCallback? onUnblock;
  final bool showRoomManagement;
  final bool showAudioManagement;
  final bool showLiveManagement;
  final List<Widget> audioActions;
  final List<Widget> liveActions;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 80,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0x4DFFFFFF),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: onUnblock,
                        borderRadius: BorderRadius.circular(100),
                        child: Ink(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                Color(0xFF9F01FF),
                                Color(0xFFC222FC),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(100),
                          ),
                          child: Center(
                            child: Text(
                              unblockLabel,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showRoomManagement)
              Positioned(
                left: 0,
                right: 0,
                bottom: 34,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (showAudioManagement && audioActions.isNotEmpty)
                      _ActionGroup(children: audioActions),
                    if (showLiveManagement && liveActions.isNotEmpty)
                      _ActionGroup(children: liveActions),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ActionGroup extends StatelessWidget {
  const _ActionGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      ),
    );
  }
}
