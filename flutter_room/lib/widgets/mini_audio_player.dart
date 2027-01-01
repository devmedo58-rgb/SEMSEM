import 'package:flutter/material.dart';

/// Compact bottom mini audio player with playlist, volume and seek controls.
class MiniAudioPlayer extends StatelessWidget {
  const MiniAudioPlayer({
    super.key,
    required this.title,
    this.isPlaying = false,
    this.progress = 0,
    this.volume = 0.7,
    this.currentPosition = '0:00',
    this.duration = '0:00',
    this.showVolume = false,
    this.onClose,
    this.onPlayPause,
    this.onNext,
    this.onPlaylist,
    this.onVolumeToggle,
    this.onProgressChanged,
    this.onVolumeChanged,
  });

  final String title;
  final bool isPlaying;
  final double progress;
  final double volume;
  final String currentPosition;
  final String duration;
  final bool showVolume;
  final VoidCallback? onClose;
  final VoidCallback? onPlayPause;
  final VoidCallback? onNext;
  final VoidCallback? onPlaylist;
  final VoidCallback? onVolumeToggle;
  final ValueChanged<double>? onProgressChanged;
  final ValueChanged<double>? onVolumeChanged;

  @override
  Widget build(BuildContext context) {
    final safeProgress = progress.clamp(0.0, 1.0);
    final safeVolume = volume.clamp(0.0, 1.0);

    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (showVolume)
            Positioned(
              bottom: 116,
              left: 0,
              right: 0,
              child: Center(
                child: SizedBox(
                  width: 220,
                  height: 40,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Slider(
                        value: safeVolume,
                        onChanged: onVolumeChanged,
                        activeColor: const Color(0xFFBCA4F4),
                        inactiveColor: Colors.white24,
                      ),
                      const Positioned(
                        left: 12,
                        child: IgnorePointer(
                          child: Icon(Icons.volume_down_rounded,
                              color: Colors.white70, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Container(
            height: 96,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xE6000000),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 17),
                Row(
                  children: [
                    _ControlIcon(
                      icon: Icons.close,
                      onTap: onClose,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    _ControlIcon(
                      icon: Icons.queue_music_rounded,
                      onTap: onPlaylist,
                    ),
                    const SizedBox(width: 16),
                    _ControlIcon(
                      icon: Icons.volume_up_rounded,
                      onTap: onVolumeToggle,
                    ),
                  ],
                ),
                const Spacer(),
                Row(
                  children: [
                    _ControlIcon(
                      icon: isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      onTap: onPlayPause,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 4,
                          thumbShape:
                              const RoundSliderThumbShape(enabledThumbRadius: 5),
                          overlayShape:
                              const RoundSliderOverlayShape(overlayRadius: 9),
                        ),
                        child: Slider(
                          value: safeProgress,
                          onChanged: onProgressChanged,
                          activeColor: const Color(0xFFBCA4F4),
                          inactiveColor: Colors.white24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _ControlIcon(
                      icon: Icons.skip_next_rounded,
                      onTap: onNext,
                    ),
                  ],
                ),
                Row(
                  children: [
                    const SizedBox(width: 32),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(currentPosition,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10)),
                          Text(duration,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 10)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlIcon extends StatelessWidget {
  const _ControlIcon({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 24,
      child: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
