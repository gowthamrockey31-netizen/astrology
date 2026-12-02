import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../models/user_model.dart';
import 'local_database_service.dart';
import 'profile_service.dart';

class BackupExportResult {
  final bool isSuccess;
  final String message;
  final String? filePath;
  final String? encryptedContent;
  final int recordCount;

  const BackupExportResult({
    required this.isSuccess,
    required this.message,
    this.filePath,
    this.encryptedContent,
    this.recordCount = 0,
  });
}

class BackupPreview {
  final bool isValid;
  final String message;
  final String? sourceOwnerUserId;
  final DateTime? createdAt;
  final List<UserModel> records;
  final int totalInBackup;
  final int duplicateCount;
  final int newRecordCount;

  const BackupPreview({
    required this.isValid,
    required this.message,
    this.sourceOwnerUserId,
    this.createdAt,
    this.records = const [],
    this.totalInBackup = 0,
    this.duplicateCount = 0,
    this.newRecordCount = 0,
  });
}

class BackupRestoreResult {
  final bool isSuccess;
  final String message;
  final int importedCount;
  final int skippedDuplicates;
  final int updatedCount;

  const BackupRestoreResult({
    required this.isSuccess,
    required this.message,
    this.importedCount = 0,
    this.skippedDuplicates = 0,
    this.updatedCount = 0,
  });
}

/// Local-only encrypted Backup & Restore service for user-specific horoscope records.
/// Uses iterated HMAC-SHA256 key derivation + SHA-256 CTR stream cipher + Encrypt-then-MAC.
/// No cloud or AWS service is ever contacted.
class EncryptedBackupService {
  static const String _formatTag = 'ASTRODASHACARE_BACKUP_V1';
  static const int _formatVersion = 1;
  static const int _kdfIterations = 4096;

  final LocalDatabaseService _db = LocalDatabaseService();

  /// Export all horoscope records belonging to [ownerUserId] into an encrypted backup string
  /// and write it to a local `.adcbak` file (unless [writeToFile] is false).
  Future<BackupExportResult> exportUserBackup({
    required String ownerUserId,
    required String passphrase,
    bool writeToFile = true,
    String? customDirectoryPath,
  }) async {
    if (passphrase.trim().length < 4) {
      return const BackupExportResult(
        isSuccess: false,
        message: 'Backup passphrase must be at least 4 characters.',
      );
    }

    try {
      final List<UserModel> allRecords = [];
      if (_db.isSupported) {
        final total = await _db.getHoroscopeRecordCount(ownerUserId);
        const pageSize = 500;
        for (int offset = 0; offset < total; offset += pageSize) {
          final page = await _db.getHoroscopeRecords(
            ownerUserId,
            limit: pageSize,
            offset: offset,
          );
          allRecords.addAll(page);
        }
      } else {
        allRecords.addAll(ProfileService().profiles);
      }

      final payloadMap = {
        'format': _formatTag,
        'version': _formatVersion,
        'ownerUserId': ownerUserId,
        'exportedAt': DateTime.now().toUtc().toIso8601String(),
        'records': allRecords.map((r) => r.toMap()).toList(),
      };
      final plaintextBytes = utf8.encode(json.encode(payloadMap));
      final payloadSha256 = sha256.convert(plaintextBytes).toString();

      final salt = _randomBytes(16);
      final nonce = _randomBytes(16);
      final encKey = _deriveKey(passphrase, salt, 'enc');
      final macKey = _deriveKey(passphrase, salt, 'mac');

      final cipherBytes = _ctrTransform(plaintextBytes, encKey, nonce);
      final cipherB64 = base64.encode(cipherBytes);
      final saltB64 = base64.encode(salt);
      final nonceB64 = base64.encode(nonce);
      final createdAtIso = DateTime.now().toUtc().toIso8601String();

      final macInput = _canonicalMacInput(
        version: _formatVersion,
        createdAt: createdAtIso,
        ownerUserId: ownerUserId,
        recordCount: allRecords.length,
        saltB64: saltB64,
        nonceB64: nonceB64,
        payloadSha256: payloadSha256,
        cipherB64: cipherB64,
      );
      final hmacHex = Hmac(sha256, macKey).convert(utf8.encode(macInput)).toString();

      final envelope = {
        'format': _formatTag,
        'version': _formatVersion,
        'createdAt': createdAtIso,
        'ownerUserId': ownerUserId,
        'recordCount': allRecords.length,
        'salt': saltB64,
        'nonce': nonceB64,
        'payloadSha256': payloadSha256,
        'ciphertext': cipherB64,
        'hmac': hmacHex,
      };
      final encryptedContent = json.encode(envelope);

      String? savedPath;
      if (writeToFile && !kIsWeb) {
        final dirPath = customDirectoryPath ?? await _resolveBackupDirectoryPath();
        final dir = Directory(dirPath);
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final safeUser = ownerUserId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
        final stamp = DateTime.now().millisecondsSinceEpoch;
        savedPath = p.join(dir.path, 'astrodashacare_${safeUser}_$stamp.adcbak');
        await File(savedPath).writeAsString(encryptedContent, flush: true);
      }

      return BackupExportResult(
        isSuccess: true,
        message: 'Encrypted backup created with ${allRecords.length} records.',
        filePath: savedPath,
        encryptedContent: encryptedContent,
        recordCount: allRecords.length,
      );
    } catch (e) {
      return BackupExportResult(
        isSuccess: false,
        message: 'Failed to create encrypted backup: $e',
      );
    }
  }

  /// Validate and decrypt a backup file/content without modifying the database.
  Future<BackupPreview> inspectBackup({
    required String encryptedContent,
    required String passphrase,
    required String targetOwnerUserId,
  }) async {
    try {
      final decoded = json.decode(encryptedContent);
      if (decoded is! Map<String, dynamic>) {
        return const BackupPreview(
          isValid: false,
          message: 'Invalid backup file structure.',
        );
      }
      if (decoded['format'] != _formatTag || decoded['version'] != _formatVersion) {
        return const BackupPreview(
          isValid: false,
          message: 'Unsupported or corrupted backup format.',
        );
      }

      final createdAtStr = decoded['createdAt']?.toString() ?? '';
      final sourceOwner = decoded['ownerUserId']?.toString() ?? '';
      final recordCount = (decoded['recordCount'] as num?)?.toInt() ?? 0;
      final saltB64 = decoded['salt']?.toString() ?? '';
      final nonceB64 = decoded['nonce']?.toString() ?? '';
      final payloadSha256 = decoded['payloadSha256']?.toString() ?? '';
      final cipherB64 = decoded['ciphertext']?.toString() ?? '';
      final expectedHmac = decoded['hmac']?.toString() ?? '';

      if (saltB64.isEmpty || nonceB64.isEmpty || cipherB64.isEmpty || expectedHmac.isEmpty) {
        return const BackupPreview(
          isValid: false,
          message: 'Backup file is missing required integrity fields.',
        );
      }

      final salt = base64.decode(saltB64);
      final nonce = base64.decode(nonceB64);
      final cipherBytes = base64.decode(cipherB64);

      final macKey = _deriveKey(passphrase, salt, 'mac');
      final macInput = _canonicalMacInput(
        version: _formatVersion,
        createdAt: createdAtStr,
        ownerUserId: sourceOwner,
        recordCount: recordCount,
        saltB64: saltB64,
        nonceB64: nonceB64,
        payloadSha256: payloadSha256,
        cipherB64: cipherB64,
      );
      final actualHmac = Hmac(sha256, macKey).convert(utf8.encode(macInput)).toString();

      if (!_constantTimeEquals(actualHmac, expectedHmac)) {
        return const BackupPreview(
          isValid: false,
          message: 'Wrong passphrase or tampered backup file (HMAC mismatch).',
        );
      }

      final encKey = _deriveKey(passphrase, salt, 'enc');
      final plaintextBytes = _ctrTransform(cipherBytes, encKey, nonce);
      final actualSha = sha256.convert(plaintextBytes).toString();
      if (!_constantTimeEquals(actualSha, payloadSha256)) {
        return const BackupPreview(
          isValid: false,
          message: 'Backup payload checksum verification failed.',
        );
      }

      final payload = json.decode(utf8.decode(plaintextBytes)) as Map<String, dynamic>;
      final rawRecords = (payload['records'] as List?) ?? [];
      final records = rawRecords
          .map((item) => UserModel.fromMap(Map<String, dynamic>.from(item)))
          .toList();

      final Set<String> existingIds;
      final Set<String> existingDedupeKeys;
      if (_db.isSupported) {
        existingIds = await _db.getExistingRecordIds(targetOwnerUserId);
        existingDedupeKeys = await _db.getExistingDedupeKeys(targetOwnerUserId);
      } else {
        final current = ProfileService().profiles;
        existingIds = current.map((p) => p.id).toSet();
        existingDedupeKeys = current.map(LocalDatabaseService.buildDedupeKey).toSet();
      }

      int duplicates = 0;
      for (final r in records) {
        final dedupe = LocalDatabaseService.buildDedupeKey(r);
        if (existingIds.contains(r.id) || existingDedupeKeys.contains(dedupe)) {
          duplicates++;
        }
      }

      return BackupPreview(
        isValid: true,
        message: 'Backup verified (${records.length} records).',
        sourceOwnerUserId: sourceOwner,
        createdAt: DateTime.tryParse(createdAtStr),
        records: records,
        totalInBackup: records.length,
        duplicateCount: duplicates,
        newRecordCount: records.length - duplicates,
      );
    } catch (e) {
      return BackupPreview(
        isValid: false,
        message: 'Unable to validate backup: $e',
      );
    }
  }

  /// Restore verified backup records into [targetOwnerUserId]'s isolated local storage.
  /// By default ([overwriteExisting] = false), duplicate records are skipped so existing data
  /// is never overwritten without explicit user confirmation.
  Future<BackupRestoreResult> restoreBackup({
    required String encryptedContent,
    required String passphrase,
    required String targetOwnerUserId,
    bool overwriteExisting = false,
  }) async {
    final preview = await inspectBackup(
      encryptedContent: encryptedContent,
      passphrase: passphrase,
      targetOwnerUserId: targetOwnerUserId,
    );
    if (!preview.isValid) {
      return BackupRestoreResult(
        isSuccess: false,
        message: preview.message,
      );
    }

    final Set<String> existingIds;
    final Set<String> existingDedupeKeys;
    if (_db.isSupported) {
      existingIds = await _db.getExistingRecordIds(targetOwnerUserId);
      existingDedupeKeys = await _db.getExistingDedupeKeys(targetOwnerUserId);
    } else {
      final current = ProfileService().profiles;
      existingIds = current.map((p) => p.id).toSet();
      existingDedupeKeys = current.map(LocalDatabaseService.buildDedupeKey).toSet();
    }

    final List<UserModel> toWrite = [];
    int skipped = 0;
    int updated = 0;
    int inserted = 0;

    final seenInBatchIds = <String>{};
    final seenInBatchDedupe = <String>{};

    for (final record in preview.records) {
      final dedupe = LocalDatabaseService.buildDedupeKey(record);
      if (seenInBatchIds.contains(record.id) || seenInBatchDedupe.contains(dedupe)) {
        skipped++;
        continue;
      }
      seenInBatchIds.add(record.id);
      seenInBatchDedupe.add(dedupe);

      final isExisting =
          existingIds.contains(record.id) || existingDedupeKeys.contains(dedupe);

      if (isExisting) {
        if (overwriteExisting) {
          toWrite.add(record);
          updated++;
        } else {
          skipped++;
        }
      } else {
        toWrite.add(record);
        inserted++;
      }
    }

    if (toWrite.isNotEmpty) {
      if (_db.isSupported) {
        await _db.upsertHoroscopeRecordsBatch(targetOwnerUserId, toWrite);
        if (ProfileService().currentOwnerUserId == targetOwnerUserId) {
          await ProfileService().reloadFromDatabase();
        }
      } else {
        await ProfileService().addProfilesBatch(toWrite);
      }
    }

    return BackupRestoreResult(
      isSuccess: true,
      message:
          'Restored $inserted new record(s), updated $updated, skipped $skipped duplicate(s).',
      importedCount: inserted,
      skippedDuplicates: skipped,
      updatedCount: updated,
    );
  }

  /// List local `.adcbak` backup files stored in the app's documents backup folder.
  Future<List<File>> listLocalBackupFiles({String? customDirectoryPath}) async {
    if (kIsWeb) return [];
    final dirPath = customDirectoryPath ?? await _resolveBackupDirectoryPath();
    final dir = Directory(dirPath);
    if (!await dir.exists()) return [];
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.adcbak'))
        .toList();
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  Future<String> _resolveBackupDirectoryPath() async {
    final docs = await getApplicationDocumentsDirectory();
    return p.join(docs.path, 'AstroDashaCare_Backups');
  }

  List<int> _randomBytes(int length) {
    final rng = Random.secure();
    return List<int>.generate(length, (_) => rng.nextInt(256));
  }

  List<int> _deriveKey(String passphrase, List<int> salt, String purpose) {
    final key = utf8.encode(passphrase);
    List<int> block = [...salt, ...utf8.encode(':$purpose:astrodashacare-v1')];
    for (int i = 0; i < _kdfIterations; i++) {
      block = Hmac(sha256, key).convert(block).bytes;
    }
    return block;
  }

  List<int> _ctrTransform(List<int> input, List<int> key, List<int> nonce) {
    final output = List<int>.filled(input.length, 0);
    int counter = 0;
    int offset = 0;
    while (offset < input.length) {
      final counterBytes = [
        (counter >> 24) & 0xff,
        (counter >> 16) & 0xff,
        (counter >> 8) & 0xff,
        counter & 0xff,
      ];
      final keystream = sha256.convert([...key, ...nonce, ...counterBytes]).bytes;
      final blockLen = min(keystream.length, input.length - offset);
      for (int i = 0; i < blockLen; i++) {
        output[offset + i] = input[offset + i] ^ keystream[i];
      }
      offset += blockLen;
      counter++;
    }
    return output;
  }

  String _canonicalMacInput({
    required int version,
    required String createdAt,
    required String ownerUserId,
    required int recordCount,
    required String saltB64,
    required String nonceB64,
    required String payloadSha256,
    required String cipherB64,
  }) {
    return '$_formatTag|$version|$createdAt|$ownerUserId|$recordCount|$saltB64|$nonceB64|$payloadSha256|$cipherB64';
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
