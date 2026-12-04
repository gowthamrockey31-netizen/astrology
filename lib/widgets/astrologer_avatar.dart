import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Displays an astrologer's profile image safely across Web, Android, and tests:
/// - `data:image/...;base64,...` -> decoded `MemoryImage`
/// - `http(s)://...` -> `CachedNetworkImageProvider`
/// - empty / invalid -> default cosmic gold profile avatar
class AstrologerAvatar extends StatelessWidget {
  final String photoUrl;
  final double radius;

  const AstrologerAvatar({
    super.key,
    required this.photoUrl,
    this.radius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = photoUrl.trim();
    if (trimmed.isEmpty) {
      return _buildDefaultAvatar();
    }

    if (trimmed.startsWith('data:image')) {
      try {
        final commaIndex = trimmed.indexOf(',');
        if (commaIndex != -1) {
          final bytes = base64Decode(trimmed.substring(commaIndex + 1));
          return CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.backgroundMid,
            backgroundImage: MemoryImage(bytes),
            onBackgroundImageError: (_, __) {},
          );
        }
      } catch (_) {
        return _buildDefaultAvatar();
      }
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.backgroundMid,
        backgroundImage: CachedNetworkImageProvider(trimmed),
        onBackgroundImageError: (_, __) {},
      );
    }

    return _buildDefaultAvatar();
  }

  Widget _buildDefaultAvatar() {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryGold.withValues(alpha: 0.18),
      child: Icon(
        Icons.person_rounded,
        color: AppColors.lightGold,
        size: radius * 1.15,
      ),
    );
  }
}
