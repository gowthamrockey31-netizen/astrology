import 'dart:convert';

/// Model representing an Astrology Details entry managed exclusively
/// in the Admin Control Panel.
class AstrologyDetailsEntry {
  final String id;
  final String astrologerName;
  final String place;
  final String storeName;
  final String phoneNumber;
  final int createdAtMs;
  final int updatedAtMs;

  const AstrologyDetailsEntry({
    required this.id,
    required this.astrologerName,
    required this.place,
    required this.storeName,
    required this.phoneNumber,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  /// Normalizes a phone number to digits (preserving optional leading '+')
  /// for duplicate detection and search matching.
  static String normalizePhone(String raw) {
    final trimmed = raw.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return hasPlus ? '+$digits' : digits;
  }

  /// Validates phone number format: 10 to 15 digits, optional leading '+',
  /// allowing spaces, hyphens, or parentheses.
  static bool isValidPhoneNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    if (!RegExp(r'^\+?[\d\s\-\(\)]+$').hasMatch(trimmed)) return false;
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return digitsOnly.length >= 10 && digitsOnly.length <= 15;
  }

  /// Case-insensitive search across Astrologer Name, Place, Store Name, and Phone Number.
  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    final normalizedQuery = q.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    final normalizedPhone = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '').toLowerCase();
    return astrologerName.toLowerCase().contains(q) ||
        place.toLowerCase().contains(q) ||
        storeName.toLowerCase().contains(q) ||
        phoneNumber.toLowerCase().contains(q) ||
        (normalizedQuery.isNotEmpty && normalizedPhone.contains(normalizedQuery));
  }

  AstrologyDetailsEntry copyWith({
    String? id,
    String? astrologerName,
    String? place,
    String? storeName,
    String? phoneNumber,
    int? createdAtMs,
    int? updatedAtMs,
  }) {
    return AstrologyDetailsEntry(
      id: id ?? this.id,
      astrologerName: astrologerName ?? this.astrologerName,
      place: place ?? this.place,
      storeName: storeName ?? this.storeName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'astrologerName': astrologerName,
        'place': place,
        'storeName': storeName,
        'phoneNumber': phoneNumber,
        'createdAtMs': createdAtMs,
        'updatedAtMs': updatedAtMs,
      };

  factory AstrologyDetailsEntry.fromMap(Map<String, dynamic> map) {
    return AstrologyDetailsEntry(
      id: (map['id'] ?? '').toString(),
      astrologerName: (map['astrologerName'] ?? '').toString(),
      place: (map['place'] ?? '').toString(),
      storeName: (map['storeName'] ?? '').toString(),
      phoneNumber: (map['phoneNumber'] ?? '').toString(),
      createdAtMs: (map['createdAtMs'] is int)
          ? map['createdAtMs'] as int
          : int.tryParse((map['createdAtMs'] ?? '0').toString()) ?? 0,
      updatedAtMs: (map['updatedAtMs'] is int)
          ? map['updatedAtMs'] as int
          : int.tryParse((map['updatedAtMs'] ?? '0').toString()) ?? 0,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AstrologyDetailsEntry.fromJson(String source) =>
      AstrologyDetailsEntry.fromMap(Map<String, dynamic>.from(jsonDecode(source)));
}
