import 'dart:io';

import 'package:flutter/material.dart';

/// Shows user avatar: local file (highest priority), then network URL, then emoji fallback.
///
/// Pass [cacheKey] to bust the image cache (e.g. after uploading a new photo).
class AvatarWidget extends StatelessWidget {
  final String avatar; // URL or emoji
  final double radius;
  final File? localFile; // Local file shown immediately (optimistic UI)
  final String? cacheKey; // Change this to force a network image refresh

  const AvatarWidget({
    super.key,
    required this.avatar,
    this.radius = 20,
    this.localFile,
    this.cacheKey,
  });

  bool get _isUrl =>
      avatar.startsWith('http://') || avatar.startsWith('https://');

  @override
  Widget build(BuildContext context) {
    final diameter = radius * 2;

    // 1. Local file – shown instantly without any network call
    if (localFile != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF1E293B),
        child: ClipOval(
          child: Image.file(
            localFile!,
            width: diameter,
            height: diameter,
            fit: BoxFit.cover,
            errorBuilder: (ctx, err, st) => _emoji(),
          ),
        ),
      );
    }

    // 2. Network URL
    if (_isUrl) {
      // Append cacheKey as a query param to bust Flutter's image cache
      final url = cacheKey != null 
          ? (avatar.contains('?') ? '$avatar&v=$cacheKey' : '$avatar?v=$cacheKey') 
          : avatar;
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF1E293B),
        child: ClipOval(
          child: Image.network(
            url,
            width: diameter,
            height: diameter,
            fit: BoxFit.cover,
            // Show a subtle progress indicator while loading
            loadingBuilder: (_, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return SizedBox(
                width: diameter,
                height: diameter,
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: Colors.white38,
                    value: loadingProgress.expectedTotalBytes != null
                        ? loadingProgress.cumulativeBytesLoaded /
                              loadingProgress.expectedTotalBytes!
                        : null,
                  ),
                ),
              );
            },
            // Fall back to emoji if URL is broken / 403 / etc.
            errorBuilder: (ctx, err, st) => _emoji(),
          ),
        ),
      );
    }

    // 3. Emoji / text fallback
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF1E293B),
      child: _emoji(),
    );
  }

  Widget _emoji() => Text(
    avatar.isNotEmpty ? avatar : '👤',
    style: TextStyle(fontSize: radius * 0.7),
  );
}
