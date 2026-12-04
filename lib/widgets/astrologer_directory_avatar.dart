import 'dart:convert';
import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Displays an astrologer's profile image (cloud URL or optimized base64 data URI)
/// with a cosmic default profile avatar fallback when no image is uploaded.
class AstrologerDirectoryAvatar extends StatelessWidget {
  final String imageUrl;
  final double radius;

  const AstrologerDirectoryAvatar({
    super.key,
    required this.imageUrl,
    this.radius = 28,
  });

  Uint8List? _decodeDataUrl(String url) {
    if (!url.startsWith('data:image/')) return null;
    final commaIdx = url.indexOf(',');
    if (commaIdx == -1 || commaIdx + 1 >= url.length) return null;
    try {
      return base64Decode(url.substring(commaIdx + 1));
    } catch (_) {
      return null;
    }
  }

  Widget _buildDefaultAvatar() {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryGold.withValues(alpha: 0.16),
      child: Icon(
        Icons.person_rounded,
        color: AppColors.lightGold,
        size: radius * 1.1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = imageUrl.trim();
    if (trimmed.isEmpty) {
      return _buildDefaultAvatar();
    }

    final memoryBytes = _decodeDataUrl(trimmed);
    if (memoryBytes != null) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.backgroundMid,
        backgroundImage: MemoryImage(memoryBytes),
        onBackgroundImageError: (_, __) {},
      );
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return ClipOval(
        child: SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: CachedNetworkImage(
            imageUrl: trimmed,
            fit: BoxFit.cover,
            placeholder: (_, __) => _buildDefaultAvatar(),
            errorWidget: (_, __, ___) => _buildDefaultAvatar(),
          ),
        ),
      );
    }

    return _buildDefaultAvatar();
  }
}
