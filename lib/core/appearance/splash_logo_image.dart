import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../images/app_image_cache.dart';

/// The splash icon uploaded in the dashboard, read from the app's picture
/// cache (downloaded on an earlier launch, so it is there from the first
/// frame). PNG, JPG and WebP go through [CachedNetworkImage]; an SVG is
/// fetched into the same cache and drawn as a vector.
///
/// While it loads the box stays empty (no flash of the old icon); if it
/// cannot be loaded at all the app's own icon is shown instead.
class SplashLogoImage extends StatelessWidget {
  const SplashLogoImage({super.key, required this.url});

  final String url;

  static const String bundledIcon = 'assets/icons/splash_logo.svg';

  bool get _isSvg =>
      Uri.tryParse(url)?.path.toLowerCase().endsWith('.svg') ?? false;

  @override
  Widget build(BuildContext context) {
    const fallback = _Fallback();
    if (_isSvg) {
      return FutureBuilder<File>(
        key: ValueKey('splash-logo-svg:$url'),
        future: AppImageCacheManager.instance.getSingleFile(url),
        builder: (context, snapshot) {
          final file = snapshot.data;
          if (snapshot.hasError) return fallback;
          if (file == null) return const SizedBox.expand();
          return SvgPicture.file(
            file,
            key: const ValueKey('splash-logo'),
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => fallback,
          );
        },
      );
    }
    return CachedNetworkImage(
      key: const ValueKey('splash-logo'),
      imageUrl: url,
      cacheManager: AppImageCacheManager.instance,
      fit: BoxFit.contain,
      fadeInDuration: const Duration(milliseconds: 120),
      placeholder: (_, _) => const SizedBox.expand(),
      errorWidget: (_, _, _) => fallback,
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback();

  @override
  Widget build(BuildContext context) => FittedBox(
    key: const ValueKey('splash-logo-fallback'),
    child: SvgPicture.asset(SplashLogoImage.bundledIcon, width: 43, height: 39),
  );
}
