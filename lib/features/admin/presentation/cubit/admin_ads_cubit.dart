import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/firebase_availability.dart';
import '../../../ads/domain/entities/ad_entity.dart';
import '../../../ads/domain/usecases/get_ads_usecase.dart';
import '../../../ads/domain/usecases/manage_ads_usecase.dart';
import 'admin_ads_state.dart';

class AdminAdsCubit extends Cubit<AdminAdsState> {
  final GetAdsUseCase getAdsUseCase;
  final ManageAdsUseCase manageAdsUseCase;

  AdminAdsCubit({required this.getAdsUseCase, required this.manageAdsUseCase})
    : super(const AdminAdsState());

  Future<void> load({bool forceRefresh = false}) async {
    emit(state.copyWith(isLoading: true, clearError: true, clearNotice: true));
    try {
      final result = await getAdsUseCase.execute(forceRefresh: forceRefresh);
      emit(
        state.copyWith(
          isLoading: false,
          ads: _sorted(result.ads),
          source: result.source,
          lastSyncedAt: result.lastSyncedAt,
          notice: result.syncError == null
              ? null
              : 'Showing the local copy — Firestore refresh failed.',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  Future<bool> saveAd(AdEntity ad) async {
    emit(state.copyWith(isSaving: true, clearError: true, clearNotice: true));
    try {
      await manageAdsUseCase.save(ad);
      await _reloadFromStorage();
      return true;
    } on LocalOnlyWriteException catch (e) {
      await _reloadFromStorage(notice: e.message);
      return true;
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: _message(e)));
      return false;
    }
  }

  Future<bool> deleteAd(String id) async {
    emit(state.copyWith(isSaving: true, clearError: true, clearNotice: true));
    try {
      await manageAdsUseCase.delete(id);
      await _reloadFromStorage();
      return true;
    } on LocalOnlyWriteException catch (e) {
      await _reloadFromStorage(notice: e.message);
      return true;
    } catch (e) {
      emit(state.copyWith(isSaving: false, error: _message(e)));
      return false;
    }
  }

  void setTypeFilter(AdType? type) => emit(
    type == null
        ? state.copyWith(clearTypeFilter: true)
        : state.copyWith(typeFilter: type),
  );

  void setStatusFilter(AdStatus? status) => emit(
    status == null
        ? state.copyWith(clearStatusFilter: true)
        : state.copyWith(statusFilter: status),
  );

  void setQuery(String query) => emit(state.copyWith(query: query));

  void clearFilters() => emit(
    state.copyWith(clearTypeFilter: true, clearStatusFilter: true, query: ''),
  );

  void dismissNotice() => emit(state.copyWith(clearNotice: true));

  /// Re-reads the cache after a write, without spending a Firestore read.
  Future<void> _reloadFromStorage({String? notice}) async {
    final result = await getAdsUseCase.execute();
    emit(
      state.copyWith(
        isSaving: false,
        ads: _sorted(result.ads),
        source: result.source,
        lastSyncedAt: result.lastSyncedAt,
        notice: notice,
        clearError: true,
      ),
    );
  }

  /// Soonest expiry first, never-expiring ads last.
  List<AdEntity> _sorted(List<AdEntity> ads) {
    final sorted = List<AdEntity>.of(ads);
    sorted.sort((a, b) {
      if (a.expiry == null && b.expiry == null) return 0;
      if (a.expiry == null) return 1;
      if (b.expiry == null) return -1;
      return a.expiry!.compareTo(b.expiry!);
    });
    return sorted;
  }

  String _message(Object error) =>
      error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
}
