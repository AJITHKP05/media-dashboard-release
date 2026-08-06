import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/ad_entity.dart';

class AdModel extends AdEntity {
  const AdModel({
    required super.id,
    required super.name,
    required super.type,
    required super.url,
    required super.expiry,
    required super.location,
  });

  factory AdModel.fromEntity(AdEntity ad) => AdModel(
    id: ad.id,
    name: ad.name,
    type: ad.type,
    url: ad.url,
    expiry: ad.expiry,
    location: ad.location,
  );

  factory AdModel.fromFirestore(String id, Map<String, dynamic> data) {
    return AdModel(
      id: id,
      name: (data['name'] ?? '').toString(),
      type: AdTypeX.fromValue(data['type'] as String?),
      url: (data['url'] ?? '').toString(),
      expiry: parseExpiry(data['expiry']),
      location: (data['location'] ?? '').toString(),
    );
  }

  /// Reads back a record written by [toMap] into the Hive box.
  factory AdModel.fromMap(Map<dynamic, dynamic> map) {
    return AdModel(
      id: (map['id'] ?? '').toString(),
      type: AdTypeX.fromValue(map['type'] as String?),
      url: (map['url'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      expiry: parseExpiry(map['expiry']),
      location: (map['location'] ?? '').toString(),
    );
  }

  /// Hive-friendly representation (primitives only).
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'type': type.value,
    'url': url,
    'expiry': expiry?.toIso8601String(),
    'location': location,
  };

  /// Firestore representation — `expiry` goes back as a native Timestamp so the
  /// console and any other client sees a real date.
  Map<String, dynamic> toFirestore() => {
    'type': type.value,
    'url': url,
    'name': name,
    'expiry': expiry == null ? null : Timestamp.fromDate(expiry!),
    'location': location,
  };

  /// `expiry` arrives in whatever shape whoever populated the collection used:
  /// a Firestore Timestamp, epoch millis, or an ISO / `yyyy-MM-dd` string.
  static DateTime? parseExpiry(Object? raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      final parsed = DateTime.tryParse(trimmed);
      if (parsed != null) return parsed;
      // Tolerate dd-MM-yyyy / dd/MM/yyyy entered by hand.
      final parts = trimmed.split(RegExp(r'[/\-.]'));
      if (parts.length == 3) {
        final day = int.tryParse(parts[0]);
        final month = int.tryParse(parts[1]);
        final year = int.tryParse(parts[2]);
        if (day != null && month != null && year != null && year > 1000) {
          return DateTime(year, month, day);
        }
      }
    }
    return null;
  }
}
