import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/user_model.dart';

/// Persistent local user account record stored in SQLite.
class LocalUserAccount {
  final String userId;
  final String identifier;
  final String name;
  final String mobile;
  final String? email;
  final String role;
  final String passwordSalt;
  final String passwordHash;
  final UserModel user;
  final int createdAt;
  final int updatedAt;

  const LocalUserAccount({
    required this.userId,
    required this.identifier,
    required this.name,
    required this.mobile,
    this.email,
    required this.role,
    required this.passwordSalt,
    required this.passwordHash,
    required this.user,
    required this.createdAt,
    required this.updatedAt,
  });
}

/// Multi-user SQLite local database service for AstroDashaCare.
///
/// Ensures:
/// - Strict user-ID (`owner_user_id`) isolation for all horoscope records.
/// - Safe schema migrations (`onUpgrade`) without dropping user data.
/// - Indexed queries and paginated reads (`limit` / `offset`) for 1,000+ records.
/// - Salted iterated HMAC-SHA256 password hashing (never plain text).
class LocalDatabaseService {
  static final LocalDatabaseService _instance = LocalDatabaseService._internal();
  factory LocalDatabaseService() => _instance;
  LocalDatabaseService._internal();

  static const String databaseName = 'astrodashacare_local.db';
  static const int databaseVersion = 1;

  Database? _db;
  Future<Database>? _openingFuture;
  String? _databasePathOverride;

  /// Whether SQLite is supported on the current platform.
  bool get isSupported => !kIsWeb;

  /// Whether the database handle is currently open.
  bool get isOpen => _db != null && _db!.isOpen;

  /// Override the database path for isolated unit/integration tests.
  @visibleForTesting
  void setDatabasePathForTesting(String? path) {
    _databasePathOverride = path;
  }

  /// Close and reset the database handle (for testing or clean shutdown).
  @visibleForTesting
  Future<void> closeForTesting() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
    _openingFuture = null;
  }

  /// Get or open the singleton SQLite database instance.
  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    if (_openingFuture != null) return _openingFuture!;

    _openingFuture = _openDatabase();
    try {
      _db = await _openingFuture!;
      return _db!;
    } finally {
      _openingFuture = null;
    }
  }

  Future<Database> _openDatabase() async {
    final String dbPath;
    if (_databasePathOverride != null) {
      dbPath = _databasePathOverride!;
    } else {
      final databasesDir = await getDatabasesPath();
      dbPath = p.join(databasesDir, databaseName);
    }

    return openDatabase(
      dbPath,
      version: databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _createSchema(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // Safe incremental migrations for Google Play updates:
        // Never drop existing tables or delete user records.
      },
    );
  }

  Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        user_id TEXT PRIMARY KEY,
        identifier TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        mobile TEXT NOT NULL,
        email TEXT,
        role TEXT NOT NULL DEFAULT 'User',
        password_salt TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        user_json TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_identifier ON users(identifier)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS horoscope_records (
        record_id TEXT NOT NULL,
        owner_user_id TEXT NOT NULL,
        name TEXT NOT NULL,
        dob TEXT NOT NULL,
        time_of_birth TEXT NOT NULL,
        place_of_birth TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        timezone REAL NOT NULL,
        relationship TEXT NOT NULL,
        record_json TEXT NOT NULL,
        dedupe_key TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        PRIMARY KEY (owner_user_id, record_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_horoscope_owner_updated ON horoscope_records(owner_user_id, updated_at DESC)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_horoscope_owner_name ON horoscope_records(owner_user_id, name)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_horoscope_owner_dedupe ON horoscope_records(owner_user_id, dedupe_key)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_state (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  // ---------------------------------------------------------------------------
  // Password & Identifier Security Helpers
  // ---------------------------------------------------------------------------

  static String normalizeIdentifier(String raw) {
    return raw.trim().toLowerCase();
  }

  /// Deterministic, collision-resistant user ID derived from normalized login identifier.
  static String deterministicUserId(String identifier) {
    final norm = normalizeIdentifier(identifier);
    final digest = sha256.convert(utf8.encode('astrodashacare:uid:$norm')).toString();
    return 'usr_${digest.substring(0, 20)}';
  }

  /// Generate a cryptographically random 16-byte hex salt.
  static String generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Compute an iterated salted HMAC-SHA256 password hash (PBKDF2-style stretching).
  static String hashPassword(String password, String salt) {
    final keyBytes = utf8.encode(password);
    List<int> block = utf8.encode('$salt:astrodashacare-auth-v1');
    for (int i = 0; i < 4096; i++) {
      block = Hmac(sha256, keyBytes).convert(block).bytes;
    }
    return base64Url.encode(block);
  }

  /// Constant-time string comparison for password hashes.
  static bool verifyPassword(String password, String salt, String expectedHash) {
    final actual = hashPassword(password, salt);
    if (actual.length != expectedHash.length) return false;
    int diff = 0;
    for (int i = 0; i < actual.length; i++) {
      diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// Canonical deduplication key for horoscope records.
  static String buildDedupeKey(UserModel record) {
    return [
      record.name.trim().toLowerCase(),
      record.dob.trim().toLowerCase(),
      record.timeOfBirth.trim().toLowerCase(),
      record.placeOfBirth.trim().toLowerCase(),
    ].join('|');
  }

  // ---------------------------------------------------------------------------
  // User Account Operations
  // ---------------------------------------------------------------------------

  Future<LocalUserAccount?> getUserByIdentifier(String identifier) async {
    if (!isSupported) return null;
    final db = await database;
    final norm = normalizeIdentifier(identifier);
    final rows = await db.query(
      'users',
      where: 'identifier = ?',
      whereArgs: [norm],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _rowToAccount(rows.first);
  }

  Future<LocalUserAccount?> getUserById(String userId) async {
    if (!isSupported) return null;
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _rowToAccount(rows.first);
  }

  Future<void> saveOrUpdateUserAccount({
    required String identifier,
    required UserModel user,
    String? plainPassword,
  }) async {
    if (!isSupported) return;
    final db = await database;
    final norm = normalizeIdentifier(identifier);
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await getUserByIdentifier(norm);

    final String salt;
    final String hash;
    if (plainPassword != null && plainPassword.isNotEmpty) {
      salt = generateSalt();
      hash = hashPassword(plainPassword, salt);
    } else if (existing != null) {
      salt = existing.passwordSalt;
      hash = existing.passwordHash;
    } else {
      salt = generateSalt();
      hash = hashPassword('oauth_local_${user.id}', salt);
    }

    await db.insert(
      'users',
      {
        'user_id': user.id,
        'identifier': norm,
        'name': user.name,
        'mobile': user.mobile,
        'email': user.email,
        'role': user.role,
        'password_salt': salt,
        'password_hash': hash,
        'user_json': json.encode(user.toMap()),
        'created_at': existing?.createdAt ?? now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  LocalUserAccount _rowToAccount(Map<String, Object?> row) {
    final userMap = json.decode(row['user_json'] as String) as Map<String, dynamic>;
    return LocalUserAccount(
      userId: row['user_id'] as String,
      identifier: row['identifier'] as String,
      name: row['name'] as String,
      mobile: row['mobile'] as String,
      email: row['email'] as String?,
      role: row['role'] as String,
      passwordSalt: row['password_salt'] as String,
      passwordHash: row['password_hash'] as String,
      user: UserModel.fromMap(userMap),
      createdAt: row['created_at'] as int,
      updatedAt: row['updated_at'] as int,
    );
  }

  // ---------------------------------------------------------------------------
  // Horoscope Record Operations (Strictly Isolated by owner_user_id)
  // ---------------------------------------------------------------------------

  Future<int> getHoroscopeRecordCount(String ownerUserId) async {
    if (!isSupported) return 0;
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM horoscope_records WHERE owner_user_id = ?',
      [ownerUserId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Paginated query for horoscope records belonging ONLY to [ownerUserId].
  Future<List<UserModel>> getHoroscopeRecords(
    String ownerUserId, {
    int limit = 200,
    int offset = 0,
    String? searchQuery,
  }) async {
    if (!isSupported) return [];
    final db = await database;

    String where = 'owner_user_id = ?';
    final List<Object?> args = [ownerUserId];

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      where += ' AND (LOWER(name) LIKE ? OR LOWER(place_of_birth) LIKE ?)';
      final q = '%${searchQuery.trim().toLowerCase()}%';
      args.addAll([q, q]);
    }

    final rows = await db.query(
      'horoscope_records',
      columns: ['record_json'],
      where: where,
      whereArgs: args,
      orderBy: 'created_at ASC, rowid ASC',
      limit: limit,
      offset: offset,
    );

    return rows.map((row) {
      final map = json.decode(row['record_json'] as String) as Map<String, dynamic>;
      return UserModel.fromMap(map);
    }).toList();
  }

  Future<UserModel?> getHoroscopeRecordById(String ownerUserId, String recordId) async {
    if (!isSupported) return null;
    final db = await database;
    final rows = await db.query(
      'horoscope_records',
      columns: ['record_json'],
      where: 'owner_user_id = ? AND record_id = ?',
      whereArgs: [ownerUserId, recordId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final map = json.decode(rows.first['record_json'] as String) as Map<String, dynamic>;
    return UserModel.fromMap(map);
  }

  Future<void> upsertHoroscopeRecord(String ownerUserId, UserModel record) async {
    if (!isSupported) return;
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await db.query(
      'horoscope_records',
      columns: ['created_at'],
      where: 'owner_user_id = ? AND record_id = ?',
      whereArgs: [ownerUserId, record.id],
      limit: 1,
    );
    final createdAt = existing.isNotEmpty ? (existing.first['created_at'] as int) : now;

    await db.insert(
      'horoscope_records',
      _recordToRow(ownerUserId, record, createdAt: createdAt, updatedAt: now),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// High-speed batch insert/update inside a single SQLite transaction.
  Future<void> upsertHoroscopeRecordsBatch(
    String ownerUserId,
    List<UserModel> records,
  ) async {
    if (!isSupported || records.isEmpty) return;
    final db = await database;
    final baseTime = DateTime.now().millisecondsSinceEpoch;

    await db.transaction((txn) async {
      final batch = txn.batch();
      for (int i = 0; i < records.length; i++) {
        final ts = baseTime + i;
        batch.insert(
          'horoscope_records',
          _recordToRow(ownerUserId, records[i], createdAt: ts, updatedAt: ts),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<bool> deleteHoroscopeRecord(String ownerUserId, String recordId) async {
    if (!isSupported) return false;
    final db = await database;
    final deleted = await db.delete(
      'horoscope_records',
      where: 'owner_user_id = ? AND record_id = ?',
      whereArgs: [ownerUserId, recordId],
    );
    return deleted > 0;
  }

  Future<Set<String>> getExistingDedupeKeys(String ownerUserId) async {
    if (!isSupported) return {};
    final db = await database;
    final rows = await db.query(
      'horoscope_records',
      columns: ['dedupe_key'],
      where: 'owner_user_id = ?',
      whereArgs: [ownerUserId],
    );
    return rows.map((r) => r['dedupe_key'] as String).toSet();
  }

  Future<Set<String>> getExistingRecordIds(String ownerUserId) async {
    if (!isSupported) return {};
    final db = await database;
    final rows = await db.query(
      'horoscope_records',
      columns: ['record_id'],
      where: 'owner_user_id = ?',
      whereArgs: [ownerUserId],
    );
    return rows.map((r) => r['record_id'] as String).toSet();
  }

  Map<String, Object?> _recordToRow(
    String ownerUserId,
    UserModel record, {
    required int createdAt,
    required int updatedAt,
  }) {
    return {
      'record_id': record.id,
      'owner_user_id': ownerUserId,
      'name': record.name,
      'dob': record.dob,
      'time_of_birth': record.timeOfBirth,
      'place_of_birth': record.placeOfBirth,
      'latitude': record.latitude,
      'longitude': record.longitude,
      'timezone': record.timezone,
      'relationship': record.relationship,
      'record_json': json.encode(record.toMap()),
      'dedupe_key': buildDedupeKey(record),
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  // ---------------------------------------------------------------------------
  // App State / Session Persistence
  // ---------------------------------------------------------------------------

  Future<void> setStateValue(String key, String value) async {
    if (!isSupported) return;
    final db = await database;
    await db.insert(
      'app_state',
      {
        'key': key,
        'value': value,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getStateValue(String key) async {
    if (!isSupported) return null;
    final db = await database;
    final rows = await db.query(
      'app_state',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> deleteStateValue(String key) async {
    if (!isSupported || !isOpen) return;
    try {
      final db = await database;
      await db.delete('app_state', where: 'key = ?', whereArgs: [key]);
    } catch (_) {
      // Ignore if database was closed concurrently during teardown
    }
  }
}
