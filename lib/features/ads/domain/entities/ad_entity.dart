/// The three content kinds stored in the `type` field of the `ads` collection.
enum AdType { video, image, text }

extension AdTypeX on AdType {
  String get value => name;

  String get label => switch (this) {
    AdType.video => 'Video',
    AdType.image => 'Image',
    AdType.text => 'Text',
  };

  static AdType fromValue(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'video':
        return AdType.video;
      case 'text':
        return AdType.text;
      case 'image':
      default:
        return AdType.image;
    }
  }
}

/// Lifecycle bucket derived from `expiry`, used by the admin validity views.
enum AdStatus { active, expiringSoon, expired }

extension AdStatusX on AdStatus {
  String get label => switch (this) {
    AdStatus.active => 'Active',
    AdStatus.expiringSoon => 'Expiring soon',
    AdStatus.expired => 'Expired',
  };
}

/// One document of the Firestore `ads` collection.
///
/// For [AdType.video] and [AdType.image], [url] points at the media. For
/// [AdType.text] the same field carries the message body that scrolls in the
/// dashboard ticker.
class AdEntity {
  /// Number of days before [expiry] at which an ad counts as expiring soon.
  static const int expiringSoonWindowDays = 7;

  final String id;

  /// Human label the admin manages the ad by. Documents created before this
  /// field existed have an empty name — use [displayName] for anything shown.
  final String name;
  final AdType type;
  final String url;
  final DateTime? expiry;
  final String location;

  const AdEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.url,
    required this.expiry,
    required this.location,
  });

  /// Never-empty label: falls back to a readable stand-in derived from the
  /// content so legacy documents are still identifiable in the admin lists.
  String get displayName {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed;

    final content = url.trim();
    if (content.isEmpty) return 'Untitled ad';

    if (type == AdType.text) {
      return content.length <= 40 ? content : '${content.substring(0, 40)}…';
    }
    // Media ads fall back to the file name at the end of the URL.
    final segments = Uri.tryParse(content)?.pathSegments ?? const <String>[];
    for (final segment in segments.reversed) {
      if (segment.trim().isNotEmpty) return segment;
    }
    return 'Untitled ad';
  }

  /// True when the admin has not given this ad a real name yet.
  bool get hasName => name.trim().isNotEmpty;

  /// Text ads keep their message in the `url` field of the document.
  String get textContent => url;

  bool isExpiredAt(DateTime now) => expiry != null && !expiry!.isAfter(now);

  bool get isExpired => isExpiredAt(DateTime.now());

  /// Whole days left before expiry. `null` when the ad never expires,
  /// negative once it has lapsed.
  int? daysUntilExpiryAt(DateTime now) {
    if (expiry == null) return null;
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(expiry!.year, expiry!.month, expiry!.day);
    return due.difference(today).inDays;
  }

  int? get daysUntilExpiry => daysUntilExpiryAt(DateTime.now());

  AdStatus statusAt(DateTime now) {
    if (isExpiredAt(now)) return AdStatus.expired;
    final days = daysUntilExpiryAt(now);
    if (days != null && days <= expiringSoonWindowDays) {
      return AdStatus.expiringSoon;
    }
    return AdStatus.active;
  }

  AdStatus get status => statusAt(DateTime.now());

  bool get isExpiringSoon => status == AdStatus.expiringSoon;

  /// True when the ad is still worth putting on screen.
  bool get isPlayable => !isExpired && url.trim().isNotEmpty;

  AdEntity copyWith({
    String? id,
    String? name,
    AdType? type,
    String? url,
    DateTime? expiry,
    bool clearExpiry = false,
    String? location,
  }) {
    return AdEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      url: url ?? this.url,
      expiry: clearExpiry ? null : (expiry ?? this.expiry),
      location: location ?? this.location,
    );
  }
}
