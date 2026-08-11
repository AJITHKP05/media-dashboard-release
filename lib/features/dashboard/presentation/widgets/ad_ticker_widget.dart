import 'package:flutter/material.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/components/glass_container.dart';
import '../../../ads/domain/entities/ad_entity.dart';

/// Continuously scrolling marquee of the `text` ads.
class AdTickerWidget extends StatefulWidget {
  final List<AdEntity> ads;

  const AdTickerWidget({super.key, required this.ads});

  @override
  State<AdTickerWidget> createState() => _AdTickerWidgetState();
}

class _AdTickerWidgetState extends State<AdTickerWidget> {
  /// Marquee speed in logical pixels per second.
  static const double _pixelsPerSecond = 45.0;

  late ScrollController _scrollController;
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) => _animateScroll());
  }

  @override
  void didUpdateWidget(covariant AdTickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ads.length != widget.ads.length &&
        _scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _animateScroll() async {
    if (_isDisposed || !mounted || !_scrollController.hasClients) return;

    final maxScroll = _scrollController.position.maxScrollExtent;
    final distanceRemaining = maxScroll - _scrollController.offset;

    if (distanceRemaining <= 0) {
      _scrollController.jumpTo(0);
      await Future.delayed(const Duration(milliseconds: 400));
      return _animateScroll();
    }

    await _scrollController.animateTo(
      maxScroll,
      duration: Duration(
        milliseconds: (distanceRemaining / _pixelsPerSecond * 1000).toInt(),
      ),
      curve: Curves.linear,
    );

    if (_isDisposed || !mounted || !_scrollController.hasClients) return;
    _scrollController.jumpTo(0);
    return _animateScroll();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    final hasAds = widget.ads.isNotEmpty;
    final fullText = hasAds
        ? widget.ads.map((ad) => ad.textContent).join('     •     ')
        : 'No active text announcements';

    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      borderRadius: 12,
      borderColor: AppColors.glassBorder,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
              ),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              hasAds ? 'ANNOUNCEMENT · ${widget.ads.length}' : 'ANNOUNCEMENT',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1.0,
              ),
            ),
          ),
          const SizedBox(width: 16),

          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              // Scrolled only by the marquee animation.
              physics: const NeverScrollableScrollPhysics(),
              child: Row(
                children: [
                  Text(
                    fullText,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: hasAds
                          ? AppColors.textPrimaryDark
                          : AppColors.textMutedDark,
                    ),
                  ),
                  // Trailing gap so the loop restart is not abrupt.
                  if (hasAds)
                    SizedBox(width: MediaQuery.of(buildContext).size.width),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
