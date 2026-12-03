import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../theme/category_style.dart';

/// Product picture. Without a photo (or if it fails to load), shows a colourful
/// gradient with the category icon so the menu still looks appetising.
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.url,
    this.categoryName,
    this.size,
    this.radius = 16,
  });

  final String? url;
  final String? categoryName;

  /// Square size. Null = fill the parent (use inside an AspectRatio / SizedBox).
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final resolved = ApiConfig.resolveMediaUrl(url);
    final placeholder = _Placeholder(style: CategoryStyle.of(categoryName), size: size);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: resolved == null
            ? placeholder
            : Image.network(
                resolved,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
                frameBuilder: (context, child, frame, wasSync) {
                  if (wasSync || frame != null) {
                    return AnimatedOpacity(
                      opacity: 1,
                      duration: const Duration(milliseconds: 250),
                      child: child,
                    );
                  }
                  return placeholder;
                },
              ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.style, this.size});

  final CategoryStyle style;
  final double? size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: style.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = size ??
              (constraints.biggest.shortestSide.isFinite
                  ? constraints.biggest.shortestSide
                  : 96.0);
          return Center(
            child: Icon(style.icon, color: Colors.white.withValues(alpha: 0.9), size: side * 0.42),
          );
        },
      ),
    );
  }
}
