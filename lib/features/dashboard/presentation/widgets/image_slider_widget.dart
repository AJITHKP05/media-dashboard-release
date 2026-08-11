import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../common/app_colors.dart';
import '../../../../core/components/glass_container.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/presentation/widgets/ad_network_image.dart';
import '../../../ads/presentation/widgets/ad_visuals.dart';

/// Auto-advancing carousel of the `image` ads, with a thumbnail strip.
class ImageSliderWidget extends StatefulWidget {
  final List<AdEntity> ads;

  /// Location and expiry are operator information, shown to admins only.
  final bool isAdmin;

  const ImageSliderWidget({super.key, required this.ads, this.isAdmin = false});

  @override
  State<ImageSliderWidget> createState() => _ImageSliderWidgetState();
}

class _ImageSliderWidgetState extends State<ImageSliderWidget> {
  static const Duration _slideInterval = Duration(seconds: 6);

  late PageController _pageController;
  int _currentPage = 0;
  Timer? _sliderTimer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _startAutoSlide();
  }

  @override
  void didUpdateWidget(covariant ImageSliderWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ads.length != widget.ads.length) {
      _currentPage = 0;
      if (_pageController.hasClients) _pageController.jumpToPage(0);
      _restartAutoSlide();
    }
  }

  void _startAutoSlide() {
    if (widget.ads.length < 2) return;
    _sliderTimer = Timer.periodic(_slideInterval, (_) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % widget.ads.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  void _restartAutoSlide() {
    _sliderTimer?.cancel();
    _startAutoSlide();
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext buildContext) {
    if (widget.ads.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.hide_image_outlined,
              size: 44,
              color: AppColors.textMutedDark,
            ),
            SizedBox(height: 10),
            Text(
              'No active image ads',
              style: TextStyle(
                color: AppColors.textSecondaryDark,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        // On a short panel the thumbnail strip would crush the carousel, so it
        // is dropped rather than squeezing the main image to a sliver.
        final showThumbnails = constraints.maxHeight >= 230;
        return _layout(showThumbnails: showThumbnails);
      },
    );
  }

  Widget _layout({required bool showThumbnails}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Spacer(),
            Text(
              '${_currentPage + 1} of ${widget.ads.length}',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondaryDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Main carousel takes every pixel the strip does not need
        Expanded(
          child: Stack(
            children: [
              PageView.builder(
                allowImplicitScrolling: true,
                controller: _pageController,
                onPageChanged: (pageIndex) =>
                    setState(() => _currentPage = pageIndex),
                itemCount: widget.ads.length,
                itemBuilder: (context, index) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AdNetworkImage(
                    url: widget.ads[index].url,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
              ),

              // Metadata overlay for the visible slide
              // Admin-only metadata overlay for the visible slide.
              if (widget.isAdmin)
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AdLocationChip(
                        location: widget.ads[_currentPage].location,
                        compact: true,
                      ),
                      AdStatusChip(
                        status: widget.ads[_currentPage].status,
                        label: AdVisuals.expiryLabel(widget.ads[_currentPage]),
                        compact: true,
                      ),
                    ],
                  ),
                ),

              // Slide indicator dots
              Positioned(
                top: 10,
                right: 10,
                child: GlassContainer(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  borderRadius: 20,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      widget.ads.length,
                      (index) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _currentPage == index
                              ? AppColors.accentLight
                              : Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showThumbnails) const SizedBox(height: 12),

        // Thumbnail strip for direct selection
        if (showThumbnails)
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: widget.ads.length,
              physics: const BouncingScrollPhysics(),
              itemBuilder: (context, index) {
                final isSelected = _currentPage == index;
                return GestureDetector(
                  onTap: () {
                    _pageController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOutCubic,
                    );
                    _restartAutoSlide();
                  },
                  child: Container(
                    width: 90,
                    margin: const EdgeInsets.only(right: 10, bottom: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.accentLight
                            : Colors.transparent,
                        width: 2.0,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.3),
                                blurRadius: 6,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: AdNetworkImage(
                        url: widget.ads[index].url,
                        compact: true,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
