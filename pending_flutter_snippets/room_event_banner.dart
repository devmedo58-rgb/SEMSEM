import 'dart:async';

import 'package:flutter/material.dart';

/// A compact, dismissible event banner for the top of a SeMo Chat room.
///
/// The banner is UI-only. Pass event data and callbacks from the room layer.
/// A countdown is shown only when [eventEndsAt] is provided.
class RoomEventBanner extends StatefulWidget {
  const RoomEventBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.eventEndsAt,
    this.isRaining = false,
    this.leadingIcon = Icons.celebration_rounded,
    this.onTap,
    this.onClose,
  });

  final String title;
  final String subtitle;
  final DateTime? eventEndsAt;
  final bool isRaining;
  final IconData leadingIcon;
  final VoidCallback? onTap;
  final VoidCallback? onClose;

  @override
  State<RoomEventBanner> createState() => _RoomEventBannerState();
}

class _RoomEventBannerState extends State<RoomEventBanner> {
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _startClock();
  }

  @override
  void didUpdateWidget(covariant RoomEventBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eventEndsAt != widget.eventEndsAt) {
      _startClock();
    }
  }

  void _startClock() {
    _timer?.cancel();
    if (widget.eventEndsAt != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _now = DateTime.now());
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _countdownText() {
    final end = widget.eventEndsAt;
    if (end == null) return '';
    final difference = end.difference(_now);
    if (difference.isNegative || difference == Duration.zero) return '00:00';
    final hours = difference.inHours;
    final minutes = difference.inMinutes.remainder(60);
    final seconds = difference.inSeconds.remainder(60);
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.isRaining
        ? const Color(0xFFFF526D)
        : const Color(0xFFB98CFF);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          width: double.infinity,
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF211238), Color(0xFF382052), Color(0xFF211238)],
            ),
            border: Border.all(color: accent.withOpacity(0.65), width: 1),
            boxShadow: [
              BoxShadow(color: accent.withOpacity(0.16), blurRadius: 12, spreadRadius: 1),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(widget.leadingIcon, color: accent, size: 25),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.isRaining ? 'Tap to grab' : widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.76),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.eventEndsAt != null) ...[
                const SizedBox(width: 7),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.24),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: accent.withOpacity(0.35)),
                  ),
                  child: Text(
                    _countdownText(),
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
              if (widget.onClose != null) ...[
                const SizedBox(width: 3),
                IconButton(
                  onPressed: widget.onClose,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(width: 27, height: 32),
                  icon: Icon(Icons.close_rounded, color: Colors.white.withOpacity(0.72), size: 18),
                  tooltip: 'Close event banner',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
