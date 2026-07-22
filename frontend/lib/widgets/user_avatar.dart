import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class UserAvatar extends StatelessWidget {
  final String? profileImageUrl;
  final String username;
  final double radius;
  final VoidCallback? onTap;

  const UserAvatar({
    super.key,
    required this.profileImageUrl,
    required this.username,
    this.radius = 20.0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget avatarChild;
    final bool hasImage = profileImageUrl != null && profileImageUrl!.isNotEmpty && profileImageUrl != 'https://placehold.co/200x200/1E1E2C/FFFFFF/png?text=User';
    final String initial = username.isNotEmpty ? username[0].toUpperCase() : '?';

    if (hasImage) {
      avatarChild = ClipOval(
        child: CachedNetworkImage(
          imageUrl: profileImageUrl!,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          placeholder: (context, url) => Shimmer.fromColors(
            baseColor: Colors.grey[800]!,
            highlightColor: Colors.grey[600]!,
            child: Container(
              width: radius * 2,
              height: radius * 2,
              color: Colors.white,
            ),
          ),
          errorWidget: (context, url, error) => CircleAvatar(
            radius: radius,
            backgroundColor: Colors.cyanAccent.withValues(alpha: 0.2),
            child: Text(
              initial,
              style: TextStyle(
                color: Colors.cyanAccent,
                fontWeight: FontWeight.bold,
                fontSize: radius * 0.8,
              ),
            ),
          ),
        ),
      );
    } else {
      avatarChild = CircleAvatar(
        radius: radius,
        backgroundColor: Colors.cyanAccent.withValues(alpha: 0.2),
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.cyanAccent,
            fontWeight: FontWeight.bold,
            fontSize: radius * 0.8,
          ),
        ),
      );
    }

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: avatarChild,
      );
    }

    return avatarChild;
  }
}
