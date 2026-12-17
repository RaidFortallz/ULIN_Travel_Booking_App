import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/app_assets.dart';

class DestinationImage extends StatelessWidget {
  final String source;
  final BoxFit fit;
  final int? cacheWidth;

  const DestinationImage({
    super.key,
    required this.source,
    this.fit = BoxFit.cover,
    this.cacheWidth,
  });

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: source,
        httpHeaders: const {'ngrok-skip-browser-warning': 'true'},
        fit: fit,
        memCacheWidth: cacheWidth,
        placeholder: (context, url) =>
            const ColoredBox(color: Color(0xFFE6E6E6)),
        errorWidget: (context, url, error) =>
            Image.asset(kFallbackDestinationImage, fit: fit),
      );
    }

    return Image.asset(source, fit: fit, cacheWidth: cacheWidth);
  }
}