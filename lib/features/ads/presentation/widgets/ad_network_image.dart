import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/observability/telemetry.dart';

/// Network image for ad artwork, used by both the dashboard carousel and the
/// admin list so caching and failure reporting behave identically.
///
/// The engine differs by platform on purpose:
///
///  * **Mobile/desktop** use `CachedNetworkImage` — a real disk cache, so a
///    repeating signage rotation re-decodes rather than re-downloads, and the
///    fade-in removes the flash between slides.
///  * **Web** uses `Image.network` with [WebHtmlElementStrategy.fallback].
///    `CachedNetworkImage` fetches bytes over HTTP, which is subject to CORS —
///    exactly what blocks Firebase Storage URLs on web. The `<img>` fallback
///    bypasses the same-origin policy, and the browser's own HTTP cache already
///    covers the caching that package would have added.
class AdNetworkImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;

  /// Thumbnail mode: a bare icon on failure instead of the explanatory card.
  final bool compact;

  const AdNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.compact = false,
  });

  @override
  Widget build(BuildContext buildContext) {
    if (kIsWeb) {
      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : _placeholder(),
        errorBuilder: (context, error, stackTrace) => _error(error, stackTrace),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (context, _) => _placeholder(),
      errorWidget: (context, _, error) => _error(error, StackTrace.current),
    );
  }

  Widget _placeholder() {
    return ColoredBox(
      color: AppColors.cardDark,
      child: Center(
        child: SizedBox(
          width: compact ? 16 : 26,
          height: compact ? 16 : 26,
          child: const CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.accent,
          ),
        ),
      ),
    );
  }

  /// A silent broken-image icon makes a failing URL impossible to diagnose, so
  /// the cause goes to the console, Crashlytics and (when there is room) the
  /// screen.
  Widget _error(Object error, StackTrace? stackTrace) {
    telemetry.recordError(
      error,
      stackTrace,
      reason: 'ad-image-load-failed: $url',
    );

    if (compact) {
      return const ColoredBox(
        color: AppColors.cardDark,
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.textMutedDark,
          size: 20,
        ),
      );
    }

    return ColoredBox(
      color: AppColors.cardDark,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.broken_image_outlined,
              color: AppColors.textMutedDark,
              size: 36,
            ),
            const SizedBox(height: 8),
            const Text(
              'Image failed to load',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondaryDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              describeImageFailure(error),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textMutedDark,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Turns a raw image exception into the actionable part. A Storage URL that
/// opens fine in a browser but fails here is almost always CORS, which the raw
/// message never says.
String describeImageFailure(Object error) {
  final text = error.toString();
  if (kIsWeb &&
      (text.contains('Failed to load') ||
          text.contains('NetworkImageLoadException') ||
          text.contains('statusCode: 0'))) {
    return 'Blocked on web — the Storage bucket needs a CORS rule allowing '
        'this origin.';
  }
  if (text.contains('statusCode: 403') || text.contains('403')) {
    return '403 — Storage rules deny read access to this file.';
  }
  if (text.contains('statusCode: 404') || text.contains('404')) {
    return '404 — the file no longer exists at that URL.';
  }
  return text.length <= 120 ? text : '${text.substring(0, 120)}…';
}
