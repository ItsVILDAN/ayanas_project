import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Avatar of the DummyJSON user who owns an imported task.
///
/// Loaded once and cached on disk by `cached_network_image`, so it still
/// shows in airplane mode after the first view. Shows a placeholder while
/// loading and a fallback icon if the image cannot be loaded.
class OwnerAvatar extends StatelessWidget {
  const OwnerAvatar({
    super.key,
    required this.url,
    required this.userId,
    this.size = 20,
  });

  final String url;
  final int userId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    Widget fallback(IconData icon) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: s.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: size * 0.6, color: s.onPrimaryContainer),
    );

    return Semantics(
      image: true,
      label: 'Avatar of sample user $userId',
      excludeSemantics: true,
      child: ClipOval(
        child: CachedNetworkImage(
          imageUrl: url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          fadeInDuration: const Duration(milliseconds: 150),
          placeholder: (_, _) => fallback(Icons.person_outline),
          errorWidget: (_, _, _) => fallback(Icons.person_off_outlined),
        ),
      ),
    );
  }
}
