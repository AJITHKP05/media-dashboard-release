import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/observability/telemetry.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/presentation/widgets/ad_visuals.dart';

/// Plays the `video` ads back to back, advancing when one finishes.
///
/// YouTube links go through the iframe player; anything else (mp4, m3u8, …) is
/// handled by `video_player`, so the `url` field can hold either.
class VideoPlayerWidget extends StatefulWidget {
  final List<AdEntity> ads;

  /// Location, expiry and the skip controls are operator information, so they
  /// are shown to admins only. Viewers get a clean, uninterrupted rotation.
  final bool isAdmin;

  const VideoPlayerWidget({super.key, required this.ads, this.isAdmin = false});

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  int _index = 0;
  bool _muted = true;

  /// Bumped on every advance and folded into the child's key, so re-selecting
  /// the *same* ad (a single-video playlist looping) rebuilds the player and
  /// actually replays it instead of sitting on a finished video.
  int _playToken = 0;

  /// Set while the fullscreen route is open so the inline player stops and the
  /// two copies never play over each other.
  bool _pausedForFullscreen = false;

  /// Pending auto-skip past an ad that failed to load.
  Timer? _skipTimer;

  @override
  void dispose() {
    _skipTimer?.cancel();
    super.dispose();
  }

  /// A broken URL never reports "ended", which would park the rotation on it
  /// forever. Move on so the rest of the list keeps looping.
  void _onAdFailed(AdEntity ad, String message) {
    telemetry.recordError(
      'Video ad failed to play: ${ad.url}',
      StackTrace.current,
      reason: 'video-ad-unplayable',
    );
    if (widget.ads.length < 2) return; // Nothing else to move to.
    _skipTimer?.cancel();
    _skipTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) _next();
    });
  }

  @override
  void didUpdateWidget(covariant VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.ads.length) _index = 0;
  }

  /// Wraps in both directions, so the last video rolls back to the first.
  void _advance(int delta) {
    if (widget.ads.isEmpty) return;
    _skipTimer?.cancel();
    setState(() {
      final count = widget.ads.length;
      _index = ((_index + delta) % count + count) % count;
      _playToken++;
    });
  }

  void _next() => _advance(1);

  void _previous() => _advance(-1);

  Future<void> _openFullscreen() async {
    if (widget.ads.isEmpty) return;
    final ad = widget.ads[_index];
    setState(() => _pausedForFullscreen = true);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => FullscreenVideoPage(
          ad: ad,
          muted: _muted,
          showName: widget.isAdmin,
        ),
      ),
    );
    if (mounted) setState(() => _pausedForFullscreen = false);
  }

  @override
  Widget build(BuildContext buildContext) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: widget.ads.isEmpty ? _emptyState() : _player(),
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.videocam_off_outlined,
            size: 56,
            color: AppColors.textMutedDark,
          ),
          SizedBox(height: 12),
          Text(
            'No active video ads',
            style: TextStyle(color: AppColors.textSecondaryDark, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _player() {
    final ad = widget.ads[_index];
    return Column(
      children: [
        _header(ad),
        Expanded(
          child: ColoredBox(
            color: Colors.black,
            child: Center(
              child: isYoutubeUrl(ad.url)
                  ? _YoutubeAdView(
                      key: ValueKey('yt-$_playToken-${ad.id}'),
                      url: ad.url,
                      muted: _muted,
                      paused: _pausedForFullscreen,
                      onEnded: _next,
                      onFailed: (message) => _onAdFailed(ad, message),
                    )
                  : _FileAdView(
                      key: ValueKey('file-$_playToken-${ad.id}'),
                      url: ad.url,
                      muted: _muted,
                      paused: _pausedForFullscreen,
                      onEnded: _next,
                      onFailed: (message) => _onAdFailed(ad, message),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(AdEntity ad) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: Colors.white.withValues(alpha: 0.04),
      child: Row(
        children: [
          // Admin-only operator metadata. The metadata shares one Expanded so a
          // long location or expiry label ellipsises rather than overflowing.
          if (widget.isAdmin)
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: AdLocationChip(location: ad.location, compact: true),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      AdVisuals.expiryLabel(ad),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textMutedDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const Spacer(),
          Text(
            '${_index + 1}/${widget.ads.length}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondaryDark,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          _iconButton(
            icon: _muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            tooltip: _muted ? 'Unmute' : 'Mute',
            onPressed: () => setState(() => _muted = !_muted),
          ),
          if (widget.isAdmin) ...[
            _iconButton(
              icon: Icons.skip_previous_rounded,
              tooltip: 'Previous video ad',
              onPressed: widget.ads.length < 2 ? null : _previous,
            ),
            _iconButton(
              icon: Icons.skip_next_rounded,
              tooltip: 'Next video ad',
              onPressed: widget.ads.length < 2 ? null : _next,
            ),
          ],
          _iconButton(
            icon: Icons.fullscreen_rounded,
            tooltip: 'Play fullscreen',
            onPressed: _openFullscreen,
          ),
        ],
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: AppColors.textSecondaryDark,
      disabledColor: AppColors.textMutedDark.withValues(alpha: 0.4),
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
    );
  }
}

/// One YouTube ad. Recreated (via widget key) whenever the ad changes.
class _YoutubeAdView extends StatefulWidget {
  final String url;
  final bool muted;
  final bool paused;
  final VoidCallback onEnded;

  /// Reported when the ad cannot play at all, so the parent can skip it.
  final ValueChanged<String>? onFailed;

  const _YoutubeAdView({
    super.key,
    required this.url,
    required this.muted,
    required this.onEnded,
    this.paused = false,
    this.onFailed,
  });

  @override
  State<_YoutubeAdView> createState() => _YoutubeAdViewState();
}

class _YoutubeAdViewState extends State<_YoutubeAdView> {
  late final YoutubePlayerController _controller;
  StreamSubscription<YoutubePlayerValue>? _subscription;
  String? _error;

  /// The iframe emits `ended` on every value change while the video sits at the
  /// end, so without this latch one finished video advanced the playlist
  /// repeatedly and appeared to jump back to the first ad.
  bool _notifiedEnd = false;

  @override
  void initState() {
    super.initState();
    final videoId = YoutubePlayerController.convertUrlToId(widget.url);
    if (videoId == null || videoId.isEmpty) {
      _error = 'Not a recognisable YouTube link.';
      _controller = YoutubePlayerController();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onFailed?.call(_error!),
      );
      return;
    }
    _controller = YoutubePlayerController.fromVideoId(
      videoId: videoId,
      autoPlay: true,
      // Muted autoplay is what browsers/webviews allow unattended; the viewer
      // can unmute from the panel header.
      params: YoutubePlayerParams(
        showControls: true,
        showFullscreenButton: true,
        mute: widget.muted,
        showVideoAnnotations: false,
        loop: false,
      ),
    );
    _subscription = _controller.stream.listen((value) {
      if (value.playerState != PlayerState.ended) {
        // Reset once playback moves off the end (e.g. a manual replay).
        _notifiedEnd = false;
        return;
      }
      if (_notifiedEnd) return;
      _notifiedEnd = true;
      widget.onEnded();
    });
  }

  @override
  void didUpdateWidget(covariant _YoutubeAdView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_error != null) return;
    if (oldWidget.muted != widget.muted) {
      widget.muted ? _controller.mute() : _controller.unMute();
    }
    if (oldWidget.paused != widget.paused) {
      widget.paused ? _controller.pauseVideo() : _controller.playVideo();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _controller.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    if (_error != null) {
      return _VideoErrorView(url: widget.url, message: _error!);
    }
    return YoutubePlayer(
      controller: _controller,
      aspectRatio: 16 / 9,
      autoFullScreen: false,
      enableFullScreenOnVerticalDrag: false,
      // The package's default controls overlay has a minimum height that
      // overflows the short player box on a 720p landscape screen. This is
      // unattended signage anyway — mute and skip live in the panel header —
      // so render the bare video surface instead.
      builder: (context, player, controller) => player,
    );
  }
}

/// One direct-file ad (mp4 / hls). Recreated whenever the ad changes.
class _FileAdView extends StatefulWidget {
  final String url;
  final bool muted;
  final bool paused;
  final VoidCallback onEnded;

  /// Reported when the ad cannot play at all, so the parent can skip it.
  final ValueChanged<String>? onFailed;

  const _FileAdView({
    super.key,
    required this.url,
    required this.muted,
    required this.onEnded,
    this.paused = false,
    this.onFailed,
  });

  @override
  State<_FileAdView> createState() => _FileAdViewState();
}

class _FileAdViewState extends State<_FileAdView> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _notifiedEnd = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialise();
  }

  Future<void> _initialise() async {
    final uri = Uri.tryParse(widget.url.trim());
    if (uri == null || !uri.hasScheme) {
      setState(() => _error = 'Not a valid video URL.');
      widget.onFailed?.call(_error!);
      return;
    }
    final controller = VideoPlayerController.networkUrl(uri);
    _controller = controller;
    controller.addListener(_onTick);
    try {
      await controller.initialize();
      await controller.setVolume(widget.muted ? 0 : 1);
      await controller.play();
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not play this video ($e).');
      widget.onFailed?.call(_error!);
    }
  }

  void _onTick() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final value = controller.value;
    // `video_player` has no completion callback, so detect the end by position.
    final atEnd =
        value.duration > Duration.zero && value.position >= value.duration;
    if (atEnd && !_notifiedEnd) {
      _notifiedEnd = true;
      widget.onEnded();
    }
  }

  @override
  void didUpdateWidget(covariant _FileAdView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.muted != widget.muted) {
      _controller?.setVolume(widget.muted ? 0 : 1);
    }
    if (oldWidget.paused != widget.paused && _ready) {
      widget.paused ? _controller?.pause() : _controller?.play();
    }
  }

  @override
  void dispose() {
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    if (_error != null) {
      return _VideoErrorView(url: widget.url, message: _error!);
    }
    final controller = _controller;
    if (!_ready || controller == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    return Stack(
      alignment: Alignment.bottomCenter,
      children: [
        AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        ),
        VideoProgressIndicator(
          controller,
          allowScrubbing: true,
          colors: const VideoProgressColors(playedColor: AppColors.accent),
        ),
      ],
    );
  }
}

class _VideoErrorView extends StatelessWidget {
  final String url;
  final String message;

  const _VideoErrorView({required this.url, required this.message});

  @override
  Widget build(BuildContext buildContext) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.error,
            size: 44,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondaryDark,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            url,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textMutedDark,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full-screen playback of a single video ad.
///
/// Both engines already handle their own sizing, so this simply gives them the
/// whole window. Available to every role — viewers included.
class FullscreenVideoPage extends StatefulWidget {
  final AdEntity ad;
  final bool muted;

  /// The ad's internal name is an admin label, not viewer-facing content.
  final bool showName;

  const FullscreenVideoPage({
    super.key,
    required this.ad,
    required this.muted,
    this.showName = false,
  });

  @override
  State<FullscreenVideoPage> createState() => _FullscreenVideoPageState();
}

class _FullscreenVideoPageState extends State<FullscreenVideoPage> {
  late bool _muted = widget.muted;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  void _close() {
    if (Navigator.of(context).canPop()) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext buildContext) {
    final ad = widget.ad;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: isYoutubeUrl(ad.url)
                  ? _YoutubeAdView(
                      url: ad.url,
                      muted: _muted,
                      // Ending returns to the dashboard rotation.
                      onEnded: _close,
                    )
                  : _FileAdView(url: ad.url, muted: _muted, onEnded: _close),
            ),
          ),

          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: Row(
                children: [
                  _overlayButton(
                    icon: _muted
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    tooltip: _muted ? 'Unmute' : 'Mute',
                    onPressed: () => setState(() => _muted = !_muted),
                  ),
                  const SizedBox(width: 8),
                  _overlayButton(
                    icon: Icons.fullscreen_exit_rounded,
                    tooltip: 'Exit fullscreen',
                    onPressed: _close,
                  ),
                ],
              ),
            ),
          ),

          if (widget.showName)
            Positioned(
              left: 16,
              bottom: 16,
              child: SafeArea(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: Text(
                    ad.displayName,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimaryDark,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _overlayButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onPressed,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.5),
      shape: const CircleBorder(side: BorderSide(color: AppColors.glassBorder)),
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        color: AppColors.textPrimaryDark,
        tooltip: tooltip,
      ),
    );
  }
}
