import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/astrology_details_model.dart';
import 'astrology_details_storage.dart';
import 'auth_service.dart';
import 'local_database_service.dart';

/// Exception thrown when Astrology Details validation, duplicate checks,
/// or Admin authorization fails.
class AstrologyDetailsException implements Exception {
  final String message;
  final bool isUnauthorized;

  const AstrologyDetailsException(this.message, {this.isUnauthorized = false});

  @override
  String toString() => message;
}

/// Persistent service for Admin-only Astrology Details Management Table.
///
/// Enforces Admin authorization at the data layer on all read/write/delete
/// operations and persists records via the existing LocalDatabaseService
/// (`app_state` SQLite table on mobile/desktop) and localStorage on Web.
class AstrologyDetailsService {
  static const String _stateKey = 'astrology_details_table_v1';

  static List<AstrologyDetailsEntry>? _cache;

  static void _requireAdmin() {
    if (!AuthService.isAdmin) {
      throw const AstrologyDetailsException(
        'Unauthorized: Only Admin users can manage Astrology Details.',
        isUnauthorized: true,
      );
    }
  }

  /// Clears the in-memory cache so the next fetch reloads from persistent storage.
  @visibleForTesting
  static void resetCacheForTest() {
    _cache = null;
  }

  static Future<List<AstrologyDetailsEntry>> _ensureLoaded() async {
    if (_cache != null) return _cache!;

    String? rawJson;
    if (kIsWeb) {
      rawJson = AstrologyDetailsStorage.loadWebData();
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
              .map((item) => AstrologyDetailsEntry.fromMap(Map<String, dynamic>.from(item)))
              .toList();
          return _cache!;
        }
      } catch (_) {}
    }

    _cache = [];
    return _cache!;
  }

  static Future<void> _persist(List<AstrologyDetailsEntry> list) async {
    final jsonStr = jsonEncode(list.map((e) => e.toMap()).toList());
    if (kIsWeb) {
      AstrologyDetailsStorage.saveWebData(jsonStr);
    } else if (LocalDatabaseService().isSupported) {
      try {
        await LocalDatabaseService().setStateValue(_stateKey, jsonStr);
      } catch (_) {}
    }
  }

  static void _validateFields({
    required String astrologerName,
    required String place,
    required String storeName,
    required String phoneNumber,
  }) {
    if (astrologerName.trim().isEmpty) {
      throw const AstrologyDetailsException('Astrologer Name is required.');
    }
    if (place.trim().isEmpty) {
      throw const AstrologyDetailsException('Place is required.');
    }
    if (storeName.trim().isEmpty) {
      throw const AstrologyDetailsException('Store Name is required.');
    }
    if (phoneNumber.trim().isEmpty) {
      throw const AstrologyDetailsException('Phone Number is required.');
    }
    if (!AstrologyDetailsEntry.isValidPhoneNumber(phoneNumber)) {
      throw const AstrologyDetailsException(
        'Enter a valid Phone Number (10 to 15 digits).',
      );
    }
  }

  static void _checkDuplicate({
    required List<AstrologyDetailsEntry> existing,
    required String astrologerName,
    required String place,
    required String storeName,
    required String phoneNumber,
    String? excludeId,
  }) {
    final normPhone = AstrologyDetailsEntry.normalizePhone(phoneNumber);
    final normName = astrologerName.trim().toLowerCase();
    final normPlace = place.trim().toLowerCase();
    final normStore = storeName.trim().toLowerCase();

    for (final item in existing) {
      if (excludeId != null && item.id == excludeId) continue;
      if (AstrologyDetailsEntry.normalizePhone(item.phoneNumber) == normPhone) {
        throw const AstrologyDetailsException(
          'A record with this Phone Number already exists.',
        );
      }
      if (item.astrologerName.trim().toLowerCase() == normName &&
          item.place.trim().toLowerCase() == normPlace &&
          item.storeName.trim().toLowerCase() == normStore) {
        throw const AstrologyDetailsException(
          'A duplicate record with the same Name, Place, and Store Name already exists.',
        );
      }
    }
  }

  /// Fetches all saved Astrology Details records (Admin only), optionally filtered by [query].
  static Future<List<AstrologyDetailsEntry>> fetchEntries({String query = ''}) async {
    _requireAdmin();
    final list = await _ensureLoaded();
    final sorted = List<AstrologyDetailsEntry>.from(list)
      ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    if (query.trim().isEmpty) return sorted;
    return sorted.where((e) => e.matchesQuery(query)).toList();
  }

  /// Adds a new Astrology Details record (Admin only).
  static Future<AstrologyDetailsEntry> addEntry({
    required String astrologerName,
    required String place,
    required String storeName,
    required String phoneNumber,
  }) async {
    _requireAdmin();
    _validateFields(
      astrologerName: astrologerName,
      place: place,
      storeName: storeName,
      phoneNumber: phoneNumber,
    );

    final list = await _ensureLoaded();
    _checkDuplicate(
      existing: list,
      astrologerName: astrologerName,
      place: place,
      storeName: storeName,
      phoneNumber: phoneNumber,
    );

    final now = DateTime.now().millisecondsSinceEpoch;
    final entry = AstrologyDetailsEntry(
      id: 'ad_${now}_${list.length}',
      astrologerName: astrologerName.trim(),
      place: place.trim(),
      storeName: storeName.trim(),
      phoneNumber: phoneNumber.trim(),
      createdAtMs: now,
      updatedAtMs: now,
    );

    list.insert(0, entry);
    await _persist(list);
    return entry;
  }

  /// Updates an existing Astrology Details record (Admin only).
  static Future<AstrologyDetailsEntry> updateEntry({
    required String id,
    required String astrologerName,
    required String place,
    required String storeName,
    required String phoneNumber,
  }) async {
    _requireAdmin();
    _validateFields(
      astrologerName: astrologerName,
      place: place,
      storeName: storeName,
      phoneNumber: phoneNumber,
    );

    final list = await _ensureLoaded();
    final index = list.indexWhere((e) => e.id == id);
    if (index == -1) {
      throw const AstrologyDetailsException('Astrology Details record not found.');
    }

    _checkDuplicate(
      existing: list,
      astrologerName: astrologerName,
      place: place,
      storeName: storeName,
      phoneNumber: phoneNumber,
      excludeId: id,
    );

    final updated = list[index].copyWith(
      astrologerName: astrologerName.trim(),
      place: place.trim(),
      storeName: storeName.trim(),
      phoneNumber: phoneNumber.trim(),
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
    );

    list[index] = updated;
    await _persist(list);
    return updated;
  }

  /// Deletes an Astrology Details record by [id] (Admin only).
  static Future<void> deleteEntry(String id) async {
    _requireAdmin();
    final list = await _ensureLoaded();
    final beforeCount = list.length;
    list.removeWhere((e) => e.id == id);
    if (list.length == beforeCount) {
      throw const AstrologyDetailsException('Astrology Details record not found.');
    }
    await _persist(list);
  }
}
