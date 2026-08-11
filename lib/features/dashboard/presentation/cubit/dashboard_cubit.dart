import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/domain/usecases/get_ads_usecase.dart';
import 'dashboard_state.dart';

class DashboardCubit extends Cubit<DashboardState> {
  final GetAdsUseCase getAdsUseCase;
  final Random _random;

  DashboardCubit({required this.getAdsUseCase, Random? random})
    : _random = random ?? Random(),
      super(const DashboardInitial());

  /// [forceRefresh] bypasses the once-a-day rule — wired to the manual refresh
  /// button and used by the admin after editing the catalogue.
  Future<void> loadDashboard({bool forceRefresh = false}) async {
    emit(const DashboardLoading());
    try {
      final result = await getAdsUseCase.execute(forceRefresh: forceRefresh);

      // Expired ads never reach the screen, and the order is reshuffled on
      // every load so viewers do not see the same rotation twice.
      final playable = result.ads.where((ad) => ad.isPlayable).toList()
        ..shuffle(_random);

      if (playable.isEmpty && result.ads.isEmpty && result.syncError != null) {
        emit(DashboardError(result.syncError!));
        return;
      }

      emit(
        DashboardLoaded(
          ads: playable,
          locationText: await _resolveLocationText(playable),
          source: result.source,
          lastSyncedAt: result.lastSyncedAt,
          syncWarning: result.syncError,
        ),
      );
    } catch (e) {
      emit(DashboardError(e.toString()));
    }
  }

  /// Reshuffles what is already loaded without touching storage.
  void reshuffle() {
    final state = this.state;
    if (state is! DashboardLoaded) return;
    emit(
      DashboardLoaded(
        ads: List<AdEntity>.of(state.ads)..shuffle(_random),
        locationText: state.locationText,
        source: state.source,
        lastSyncedAt: state.lastSyncedAt,
        syncWarning: state.syncWarning,
      ),
    );
  }

  /// Live GPS reverse-geocode, falling back to the `location` field of the ads.
  Future<String> _resolveLocationText(List<AdEntity> ads) async {
    try {
      final position = await _determinePosition();
      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final city = place.locality ?? place.subAdministrativeArea ?? '';
        final state = place.administrativeArea ?? '';
        final country = place.country ?? '';
        if (city.isNotEmpty && state.isNotEmpty) return '$city, $state';
        if (city.isNotEmpty) return '$city, $country';
      }
      return '${position.latitude.toStringAsFixed(4)}°, '
          '${position.longitude.toStringAsFixed(4)}°';
    } catch (_) {
      // Location permission denied / unavailable — use the ad metadata.
      for (final ad in ads) {
        if (ad.location.trim().isNotEmpty) return ad.location.trim();
      }
      return 'Location unavailable';
    }
  }

  Future<Position> _determinePosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled.');
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location permissions are denied');
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Location permissions are permanently denied.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: Duration(seconds: 5),
      ),
    );
  }
}
