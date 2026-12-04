import 'dart:convert';

/// Model representing an Astrologer Directory profile managed by Admin
/// and displayed read-only to registered AstroDashaCare users.
class AstrologerDirectoryEntry {
  final String id;
  final String name;
  final String place;
  final String storeName;
  final String phoneNumber;
  final String? imageUrl;
  final String? imageStorageRef;
  final bool isActive;
  final int createdAtMs;
  final int updatedAtMs;

  const AstrologerDirectoryEntry({
    required this.id,
    required this.name,
    required this.place,
    required this.storeName,
    required this.phoneNumber,
    this.imageUrl,
    this.imageStorageRef,
    this.isActive = true,
    required this.createdAtMs,
    required this.updatedAtMs,
  });

  bool get hasProfileImage =>
      (imageUrl != null && imageUrl!.trim().isNotEmpty);

  /// Case-insensitive search across name, place, store name, and phone number.
  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    final normalizedPhone = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '').toLowerCase();
    final normalizedQuery = q.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    return name.toLowerCase().contains(q) ||
        place.toLowerCase().contains(q) ||
        storeName.toLowerCase().contains(q) ||
        phoneNumber.toLowerCase().contains(q) ||
        (normalizedQuery.isNotEmpty && normalizedPhone.contains(normalizedQuery));
  }

  AstrologerDirectoryEntry copyWith({
    String? id,
    String? name,
    String? place,
    String? storeName,
    String? phoneNumber,
    String? imageUrl,
    bool clearImageUrl = false,
    String? imageStorageRef,
    bool clearImageStorageRef = false,
    bool? isActive,
    int? createdAtMs,
    int? updatedAtMs,
  }) {
    return AstrologerDirectoryEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      place: place ?? this.place,
      storeName: storeName ?? this.storeName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      imageUrl: clearImageUrl ? null : (imageUrl ?? this.imageUrl),
      imageStorageRef: clearImageStorageRef
          ? null
          : (imageStorageRef ?? this.imageStorageRef),
      isActive: isActive ?? this.isActive,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      updatedAtMs: updatedAtMs ?? this.updatedAtMs,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'place': place,
      'storeName': storeName,
      'phoneNumber': phoneNumber,
      'imageUrl': imageUrl,
      'imageStorageRef': imageStorageRef,
      'isActive': isActive,
      'createdAtMs': createdAtMs,
      'updatedAtMs': updatedAtMs,
    };
  }

  factory AstrologerDirectoryEntry.fromMap(Map<String, dynamic> map) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final rawImg = (map['imageUrl'] ?? map['photoUrl'])?.toString().trim();
    final rawRef = map['imageStorageRef']?.toString().trim();
    return AstrologerDirectoryEntry(
      id: (map['id'] ?? map['_id'] ?? 'dir_$now').toString(),
      name: (map['name'] ?? '').toString(),
      place: (map['place'] ?? '').toString(),
      storeName: (map['storeName'] ?? '').toString(),
      phoneNumber: (map['phoneNumber'] ?? '').toString(),
      imageUrl: (rawImg == null || rawImg.isEmpty) ? null : rawImg,
      imageStorageRef: (rawRef == null || rawRef.isEmpty) ? null : rawRef,
      isActive: map['isActive'] is bool
          ? map['isActive'] as bool
          : (map['isActive']?.toString().toLowerCase() != 'false'),
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? now,
      updatedAtMs: (map['updatedAtMs'] as num?)?.toInt() ?? now,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AstrologerDirectoryEntry.fromJson(String source) =>
      AstrologerDirectoryEntry.fromMap(
        Map<String, dynamic>.from(jsonDecode(source) as Map),
      );
}
