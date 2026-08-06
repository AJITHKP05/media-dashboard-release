import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

import '../utils/firebase_availability.dart';

/// Single entry point for Analytics and Crashlytics.
///
/// Every method is a no-op unless the backing service is genuinely usable, so
/// the app still runs on a build with no Firebase config, and on web — where
/// `firebase_crashlytics` has no implementation at all.
class Telemetry {
  Telemetry._();

  static final Telemetry instance = Telemetry._();

  bool _enabled = false;

  /// Crashlytics ships no web implementation; Analytics does.
  bool get isCrashlyticsSupported => _enabled && !kIsWeb;
  bool get isAnalyticsSupported => _enabled;

  FirebaseAnalytics? _analytics;

  /// Installs the global error handlers. Call once, after
  /// `Firebase.initializeApp()` and before `runApp`.
  Future<void> init() async {
    _enabled = isFirebaseAvailable;
    if (!_enabled) {
      debugPrint('Telemetry disabled: Firebase is not configured.');
      return;
    }

    try {
      _analytics = FirebaseAnalytics.instance;
    } catch (e) {
      debugPrint('Analytics unavailable: $e');
      _analytics = null;
    }

    if (isCrashlyticsSupported) {
      try {
        await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          true,
        );

        // Framework errors (build/layout/paint) — this is what surfaces the
        // RenderFlex overflows and similar in the console.
        final previousOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          previousOnError?.call(details);
          FirebaseCrashlytics.instance.recordFlutterError(details);
        };

        // Uncaught async errors that never reach a Dart zone handler.
        PlatformDispatcher.instance.onError = (error, stack) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
          return true;
        };
      } catch (e) {
        debugPrint('Crashlytics setup failed: $e');
      }
    }
  }

  /// Ties reports and events to the signed-in account. `username` is used
  /// rather than the password-bearing document so nothing sensitive is sent.
  Future<void> setUser({required String id, required String role}) async {
    if (!_enabled) return;
    try {
      if (isCrashlyticsSupported) {
        await FirebaseCrashlytics.instance.setUserIdentifier(id);
        await FirebaseCrashlytics.instance.setCustomKey('role', role);
      }
      await _analytics?.setUserId(id: id);
      await _analytics?.setUserProperty(name: 'role', value: role);
    } catch (e) {
      debugPrint('Telemetry.setUser failed: $e');
    }
  }

  Future<void> clearUser() async {
    if (!_enabled) return;
    try {
      if (isCrashlyticsSupported) {
        await FirebaseCrashlytics.instance.setUserIdentifier('');
      }
      await _analytics?.setUserId(id: null);
    } catch (_) {}
  }

  /// Breadcrumb attached to whatever crash or non-fatal comes next.
  void leaveBreadcrumb(String message) {
    if (!isCrashlyticsSupported) return;
    try {
      FirebaseCrashlytics.instance.log(message);
    } catch (_) {}
  }

  /// Reports a handled failure. Use for the errors the app recovers from —
  /// a failed Firestore sync, a rejected upload — which would otherwise be
  /// invisible because the UI swallows them into a banner.
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    required String reason,
    bool fatal = false,
  }) async {
    debugPrint('[$reason] $error');
    if (!isCrashlyticsSupported) return;
    try {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: reason,
        fatal: fatal,
      );
    } catch (e) {
      debugPrint('Crashlytics.recordError failed: $e');
    }
  }

  /// Analytics event. Names must be snake_case and <= 40 chars; parameter
  /// values must be String or num.
  Future<void> logEvent(String name, [Map<String, Object>? parameters]) async {
    if (!isAnalyticsSupported) return;
    try {
      await _analytics?.logEvent(name: name, parameters: parameters);
    } catch (e) {
      debugPrint('Analytics.logEvent($name) failed: $e');
    }
  }

  Future<void> logScreen(String screenName) async {
    if (!isAnalyticsSupported) return;
    try {
      await _analytics?.logScreenView(screenName: screenName);
    } catch (e) {
      debugPrint('Analytics.logScreenView($screenName) failed: $e');
    }
  }

  /// Forces a crash so you can confirm reports are arriving in the console.
  /// Debug builds only — Crashlytics uploads on the next launch.
  void testCrash() {
    if (!isCrashlyticsSupported) {
      debugPrint('Crashlytics is not available on this platform/build.');
      return;
    }
    FirebaseCrashlytics.instance.crash();
  }
}

/// Convenience accessor used across the app.
Telemetry get telemetry => Telemetry.instance;
