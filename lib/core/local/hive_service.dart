import 'package:hive_ce_flutter/hive_flutter.dart';

/// Central owner of every Hive box the app uses.
///
/// Boxes are opened once at startup so that the rest of the app can read/write
/// synchronously without awaiting `Hive.openBox` on every access.
class HiveService {
  static const String adsBoxName = 'ads_box';
  static const String usersBoxName = 'users_box';
  static const String metaBoxName = 'meta_box';

  late final Box<Map> adsBox;
  late final Box<Map> usersBox;
  late final Box metaBox;

  Future<void> init() async {
    await Hive.initFlutter();
    adsBox = await Hive.openBox<Map>(adsBoxName);
    usersBox = await Hive.openBox<Map>(usersBoxName);
    metaBox = await Hive.openBox(metaBoxName);
  }

  // ==========================================
  // Sync bookkeeping (drives the once-a-day Firestore read)
  // ==========================================
  static const String _adsSyncKey = 'ads_last_sync_at';
  static const String _usersSyncKey = 'users_last_sync_at';
  static const String _sessionKey = 'current_session_user';

  DateTime? get adsLastSyncAt => _readDate(_adsSyncKey);
  Future<void> setAdsLastSyncAt(DateTime value) =>
      metaBox.put(_adsSyncKey, value.toIso8601String());

  DateTime? get usersLastSyncAt => _readDate(_usersSyncKey);
  Future<void> setUsersLastSyncAt(DateTime value) =>
      metaBox.put(_usersSyncKey, value.toIso8601String());

  /// Clears the sync stamps so the next read hits Firestore again.
  Future<void> invalidateAdsSync() => metaBox.delete(_adsSyncKey);
  Future<void> invalidateUsersSync() => metaBox.delete(_usersSyncKey);

  // ==========================================
  // Persisted login session
  // ==========================================
  Map<String, dynamic>? get sessionUser {
    final raw = metaBox.get(_sessionKey);
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  Future<void> saveSessionUser(Map<String, dynamic> user) =>
      metaBox.put(_sessionKey, user);

  Future<void> clearSessionUser() => metaBox.delete(_sessionKey);

  DateTime? _readDate(String key) {
    final raw = metaBox.get(key);
    if (raw is String) return DateTime.tryParse(raw);
    if (raw is DateTime) return raw;
    return null;
  }
}
