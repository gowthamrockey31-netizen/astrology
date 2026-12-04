import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/astrologer_directory_model.dart';
import 'astrologer_directory_storage.dart';
import 'auth_service.dart';
import 'local_database_service.dart';

class AstrologerDirectoryException implements Exception {
  final String message;
  final bool isUnauthorized;

  const AstrologerDirectoryException(this.message, {this.isUnauthorized = false});

  @override
  String toString() => message;
}

/// Service managing the Astrologer Directory (Name, Place, Store Name, Phone, Profile Image).
/// Enforces Admin-only write/delete/visibility mutations at the data layer while
/// allowing registered users read-only access to active entries.
class AstrologerDirectoryService {
  static const String _stateKey = 'astrologer_directory_entries_v1';
  static List<AstrologerDirectoryEntry>? _cache;

  static void _requireAdmin() {
    if (!AuthService.isAdmin) {
      throw const AstrologerDirectoryException(
        'Unauthorized: Only Admin users can manage the Astrologer Directory.',
        isUnauthorized: true,
      );
    }
  }

  @visibleForTesting
  static void resetCacheForTest() {
    _cache = null;
  }

  static Future<List<AstrologerDirectoryEntry>> _ensureLoaded() async {
    if (_cache != null) return _cache!;

    String? rawJson;
    if (kIsWeb) {
      rawJson = AstrologerDirectoryStorage.loadData();
    } else if (LocalDatabaseService().isSupported) {
      try {
        rawJson = await LocalDatabaseService().getStateValue(_stateKey);
      } catch (_) {}
    }

    if (rawJson != null && rawJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          _cache = decoded
              .map((item) => AstrologerDirectoryEntry.fromMap(Map<String, dynamic>.from(item)))
              .toList();
          return _cache!;
        }
      } catch (_) {}
    }

    _cache = [];
    return _cache!;
  }

  static Future<void> _persist(List<AstrologerDirectoryEntry> list) async {
    final jsonStr = jsonEncode(list.map((e) => e.toMap()).toList());
    if (kIsWeb) {
      AstrologerDirectoryStorage.saveData(jsonStr);
    } else if (LocalDatabaseService().isSupported) {
      try {
        await LocalDatabaseService().setStateValue(_stateKey, jsonStr);
      } catch (_) {}
    }
  }

  static bool isValidPhoneNumber(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    if (!RegExp(r'^\+?[\d\s\-\(\)]+$').hasMatch(trimmed)) return false;
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return digitsOnly.length >= 10 && digitsOnly.length <= 15;
  }

  static String _normalizePhone(String raw) {
    final trimmed = raw.trim();
    final hasPlus = trimmed.startsWith('+');
    final digits = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    return hasPlus ? '+$digits' : digits;
  }

  static void _validate({
    required String name,
    required String place,
    required String storeName,
    required String phoneNumber,
  }) {
    if (name.trim().isEmpty) {
      throw const AstrologerDirectoryException('Astrologer Name is required.');
    }
    if (place.trim().isEmpty) {
      throw const AstrologerDirectoryException('Place (City / Town) is required.');
    }
    if (storeName.trim().isEmpty) {
      throw const AstrologerDirectoryException('Store Name is required.');
    }
    if (!isValidPhoneNumber(phoneNumber)) {
      throw const AstrologerDirectoryException('Enter a valid 10–15 digit Phone Number.');
    }
  }

  /// Read-only list of active entries for all registered users.
  static Future<List<AstrologerDirectoryEntry>> fetchPublicActiveEntries({
    String query = '',
  }) async {
    final list = await _ensureLoaded();
    final active = list.where((e) => e.isActive).toList()
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    if (query.trim().isEmpty) return active;
    return active.where((e) => e.matchesQuery(query)).toList();
  }

  /// Admin-only list of all entries (active and inactive).
  static Future<List<AstrologerDirectoryEntry>> fetchAllAdminEntries({
    String query = '',
  }) async {
    _requireAdmin();
    final list = await _ensureLoaded();
    final sorted = List<AstrologerDirectoryEntry>.from(list)
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    if (query.trim().isEmpty) return sorted;
    return sorted.where((e) => e.matchesQuery(query)).toList();
  }

  static Future<AstrologerDirectoryEntry> addEntry({
    required String name,
    required String place,
    required String storeName,
    required String phoneNumber,
    String? imageUrl,
    bool isActive = true,
  }) async {
    _requireAdmin();
    _validate(name: name, place: place, storeName: storeName, phoneNumber: phoneNumber);

    final list = await _ensureLoaded();
    final normPhone = _normalizePhone(phoneNumber);
    if (list.any((e) => _normalizePhone(e.phoneNumber) == normPhone)) {
      throw const AstrologerDirectoryException('An astrologer with this Phone Number already exists.');
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final entry = AstrologerDirectoryEntry(
      id: 'dir_${now}_${list.length}',
      name: name.trim(),
      place: place.trim(),
      storeName: storeName.trim(),
      phoneNumber: phoneNumber.trim(),
      imageUrl: (imageUrl != null && imageUrl.trim().isNotEmpty) ? imageUrl.trim() : null,
      isActive: isActive,
      createdAtMs: now,
      updatedAtMs: now,
    );

    list.insert(0, entry);
    await _persist(list);
    return entry;
  }

  static Future<AstrologerDirectoryEntry> updateEntry({
    required String id,
    required String name,
    required String place,
    required String storeName,
    required String phoneNumber,
    String? imageUrl,
    required bool isActive,
  }) async {
    _requireAdmin();
    _validate(name: name, place: place, storeName: storeName, phoneNumber: phoneNumber);

    final list = await _ensureLoaded();
    final idx = list.indexWhere((e) => e.id == id);
    if (idx == -1) {
      throw const AstrologerDirectoryException('Astrologer Directory record not found.');
    }

    final normPhone = _normalizePhone(phoneNumber);
    if (list.any((e) => e.id != id && _normalizePhone(e.phoneNumber) == normPhone)) {
      throw const AstrologerDirectoryException('Another astrologer already uses this Phone Number.');
    }

    final updated = list[idx].copyWith(
      name: name.trim(),
      place: place.trim(),
      storeName: storeName.trim(),
      phoneNumber: phoneNumber.trim(),
      imageUrl: imageUrl ?? list[idx].imageUrl,
      isActive: isActive,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );

    list[idx] = updated;
    await _persist(list);
    return updated;
  }

  static Future<void> toggleActive(String id, bool isActive) async {
    _requireAdmin();
    final list = await _ensureLoaded();
    final idx = list.indexWhere((e) => e.id == id);
    if (idx == -1) {
      throw const AstrologerDirectoryException('Astrologer Directory record not found.');
    }
    list[idx] = list[idx].copyWith(
      isActive: isActive,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    await _persist(list);
  }

  static Future<void> deleteEntry(String id) async {
    _requireAdmin();
    final list = await _ensureLoaded();
    final before = list.length;
    list.removeWhere((e) => e.id == id);
    if (list.length == before) {
      throw const AstrologerDirectoryException('Astrologer Directory record not found.');
    }
    await _persist(list);
  }
}
