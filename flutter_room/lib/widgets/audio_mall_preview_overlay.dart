import 'dart:ui';

import 'package:flutter/material.dart';

/// Full-screen blurred preview overlay for Audio Mall items.
class AudioMallPreviewOverlay extends StatelessWidget {
  const AudioMallPreviewOverlay({
    super.key,
    this.userComing,
    this.avatarPreview,
    this.bubblePreview,
    this.commonPreview,
    this.backgroundPreview,
    this.loading = false,
    this.miniCard,
    this.carEffect,
    this.showAvatarPreview = false,
    this.showBubblePreview = false,
    this.showCommonPreview = false,
    this.showBackgroundPreview = false,
    this.showMiniCard = false,
    this.showCloseButton = true,
    this.blurSigma = 20,
    this.overlayColor = const Color(0x80000000),
    this.onClose,
  });

  final Widget? userComing;
  final Widget? avatarPreview;
  final Widget? bubblePreview;
  final Widget? commonPreview;
  final Widget? backgroundPreview;
  final Widget? miniCard;
  final Widget? carEffect;
  final bool loading;
  final bool showAvatarPreview;
  final bool showBubblePreview;
  final bool showCommonPreview;
  final bool showBackgroundPreview;
  final bool showMiniCard;
  final bool showCloseButton;
  final double blurSigma;
  final Color overlayColor;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: ColoredBox(color: overlayColor),
              ),
            ),
          ),
          if (carEffect != null)
            Positioned.fill(child: IgnorePointer(child: carEffect!)),
          if (userComing != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 223,
              child: Center(child: userComing!),
            ),
          if (showAvatarPreview && avatarPreview != null)
            Center(child: avatarPreview!),
          if (showBubblePreview && bubblePreview != null)
            Center(
              child: SizedBox(
                width: 200,
                height: 100,
                child: bubblePreview!,
              ),
            ),
          if (showCommonPreview && commonPreview != null)
            Center(
              child: FractionallySizedBox(
                widthFactor: 0.8,
                child: commonPreview!,
              ),
            ),
          if (showBackgroundPreview && backgroundPreview != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: AspectRatio(
                  aspectRatio: 1.78,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: backgroundPreview!,
                  ),
                ),
              ),
            ),
          if (showMiniCard && miniCard != null)
            Positioned.fill(child: miniCard!),
          if (loading)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0x33000000),
                child: const Center(
                  child: CircularProgressIndicator(),
                ),
              ),
            ),
          if (showCloseButton)
            Positioned(
              top: 120,
              right: 24,
              child: SafeArea(
                child: IconButton(
                  onPressed: onClose,
                  icon: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black26,
                    fixedSize: const Size(32, 32),
                    padding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
