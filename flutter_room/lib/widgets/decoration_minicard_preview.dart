import 'package:flutter/material.dart';

/// Preview of a profile decoration mini-card, matching the supplied Android XML.
class DecorationMiniCardPreview extends StatelessWidget {
  const DecorationMiniCardPreview({
    super.key,
    required this.name,
    this.decorationImage,
    this.backgroundImage,
    this.avatarImage,
    this.backgroundColor = const Color(0xFF24143D),
    this.nameStyle,
  });

  final String name;
  final ImageProvider? decorationImage;
  final ImageProvider? backgroundImage;
  final ImageProvider? avatarImage;
  final Color backgroundColor;
  final TextStyle? nameStyle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final cardHeight = width * 200 / 375;
        return SizedBox(
          width: double.infinity,
          height: 36 + cardHeight,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: 36,
                left: 0,
                right: 0,
                height: cardHeight,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: backgroundImage == null
                      ? ColoredBox(color: backgroundColor)
                      : Image(
                          image: backgroundImage!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                        ),
                ),
              ),
              if (decorationImage != null)
                Positioned(
                  top: 6,
                  left: 0,
                  right: 0,
                  height: width / 6,
                  child: Image(
                    image: decorationImage!,
                    fit: BoxFit.contain,
                    alignment: Alignment.topCenter,
                  ),
                ),
              Positioned(
                top: 0,
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.9),
                      width: 2,
                    ),
                    image: avatarImage == null
                        ? null
                        : DecorationImage(
                            image: avatarImage!,
                            fit: BoxFit.cover,
                          ),
                    color: const Color(0xFF514268),
                  ),
                  child: avatarImage == null
                      ? const Icon(Icons.person, color: Colors.white, size: 36)
                      : null,
                ),
              ),
              Positioned(
                top: 88,
                left: 24,
                right: 24,
                child: Text(
                  name,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: nameStyle ??
                      const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
