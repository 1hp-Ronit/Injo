import 'dart:io';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_typography.dart';

class ImageViewerArgs {
  const ImageViewerArgs({
    required this.imagePath,
    required this.heroTag,
    this.caption,
  });

  final String imagePath;
  final String heroTag;
  final String? caption;
}

class ImageViewerScreen extends StatelessWidget {
  const ImageViewerScreen({
    super.key,
    required this.args,
  });

  final ImageViewerArgs args;

  @override
  Widget build(BuildContext context) {
    final file = File(args.imagePath);

    return Scaffold(
      backgroundColor: const Color(0xF50B0B0A),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => context.pop(),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Center(
                    child: Hero(
                      tag: args.heroTag,
                      child: Image.file(
                        file,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) => Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.broken_image_outlined,
                              color: Color(0xFF9D9A95),
                              size: 40,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Image unavailable.',
                              style: AppTypography.helper(
                                const Color(0xFF9D9A95),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12,
              right: 12,
              child: IconButton(
                onPressed: () => context.pop(),
                tooltip: 'Close image viewer',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0x66141412),
                ),
                icon: const Icon(
                  Icons.close_rounded,
                  color: Color(0xFFE9E8E4),
                  size: 24,
                ),
              ),
            ),
            if (args.caption != null && args.caption!.trim().isNotEmpty)
              Positioned(
                left: 24,
                right: 24,
                bottom: 24,
                child: IgnorePointer(
                  child: Text(
                    args.caption!,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.timestamp(
                      const Color(0xCCDFDDD8),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
