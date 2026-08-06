import 'package:firebase_core/firebase_core.dart';

/// Firebase is optional in this project: when no `google-services.json` /
/// `firebase_options.dart` is wired up, `Firebase.initializeApp()` fails and the
/// app must keep running purely off Hive + seeded demo data.
bool get isFirebaseAvailable {
  try {
    final app = Firebase.app();
    final key = app.options.apiKey;
    return key.isNotEmpty && key != 'mock-api-key';
  } catch (_) {
    return false;
  }
}

/// Thrown when a write could not reach Firestore and was only persisted to the
/// local Hive cache. Callers surface this as a warning rather than a failure.
class LocalOnlyWriteException implements Exception {
  final String message;
  const LocalOnlyWriteException(this.message);

  @override
  String toString() => message;
}
