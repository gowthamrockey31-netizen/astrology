import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import 'auth_service.dart';
import 'local_database_service.dart';
import 'profile_storage.dart';

class ProfileOperationResult {
  final bool isSuccess;
  final String message;
  final UserModel? profile;

  const ProfileOperationResult({
    required this.isSuccess,
    required this.message,
    this.profile,
  });
}

/// Centralized service managing offline saved family & horoscope profiles,
/// backed by user-isolated SQLite storage (`LocalDatabaseService`) on mobile/desktop
/// and `ProfileStorage` on Web.
class ProfileService extends ChangeNotifier {
  static final ProfileService _instance = ProfileService._internal();
  factory ProfileService() => _instance;
  ProfileService._internal();

  /// Legacy constant preserved for backward compatibility with existing references.
  static const int maxProfiles = 5;

  static const int defaultPageSize = 200;

  static const String limitReachedMessageTa =
      'அதிகபட்ச வரம்பு: 5 குடும்ப ஜாதகங்கள் மட்டுமே சேமிக்க முடியும். புதிய ஜாதகம் சேர்க்க ஏதேனும் ஒன்றை நீக்கவும்.';
  static const String limitReachedMessageEn =
      'Maximum limit reached: Only up to 5 family profiles can be saved. Please delete an existing profile to add a new one.';

  final LocalDatabaseService _db = LocalDatabaseService();

  List<UserModel> _profiles = [];
  int _totalCount = 0;
  String? _activeProfileId;
  String _ownerUserId = 'guest_default';
  bool _isInitialized = false;

  List<UserModel> get profiles => List.unmodifiable(_profiles);
  int get count => _totalCount > 0 ? _totalCount : _profiles.length;
  bool get isFull => false;
  bool get canAddProfile => true;
  bool get hasMoreProfiles => _profiles.length < count;
  String? get activeProfileId => _activeProfileId;
  String get currentOwnerUserId => _ownerUserId;
  bool get isInitialized => _isInitialized;

  /// The currently active/selected profile
  UserModel? get activeProfile {
    if (_profiles.isEmpty) return AuthService.currentUser;
    if (_activeProfileId != null) {
      for (final p in _profiles) {
        if (p.id == _activeProfileId) return p;
      }
    }
    return _profiles.first;
  }

  String _activeProfileStateKey(String ownerId) => 'active_profile_$ownerId';

  /// Initialize persistent storage and restore saved profiles offline
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (_db.isSupported) {
      if (AuthService.authenticatedUserId == null) {
        await AuthService.restoreSession();
      }
      final authUserId = AuthService.authenticatedUserId;
      _ownerUserId = (authUserId != null && authUserId.isNotEmpty)
          ? authUserId
          : 'guest_default';

      await _migrateLegacyStorageIfNeeded(_ownerUserId);
      await _loadCurrentUserFromDb(
        seedIfEmpty: true,
        seedFromUser: authUserId != null ? AuthService.currentUser : null,
      );
    } else {
      _loadFromWebStorage();
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Switch active owner user on login/register without touching other users' records.
  Future<void> switchUser(UserModel user) async {
    _ownerUserId = user.id.isNotEmpty ? user.id : 'guest_default';
    _profiles = [];
    _totalCount = 0;
    _activeProfileId = null;

    if (_db.isSupported) {
      await _loadCurrentUserFromDb(seedIfEmpty: true, seedFromUser: user);
    } else {
      _loadFromWebStorage();
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Clear only in-memory state on logout; SQLite records remain untouched on disk.
  void onUserLoggedOut() {
    _profiles = [];
    _totalCount = 0;
    _activeProfileId = null;
    _ownerUserId = 'guest_default';
    _isInitialized = false;
    notifyListeners();
  }

  /// Load next page of horoscope records for large (1,000+) collections.
  Future<void> loadMoreProfiles({int pageSize = defaultPageSize}) async {
    if (!_db.isSupported || !hasMoreProfiles) return;
    final nextPage = await _db.getHoroscopeRecords(
      _ownerUserId,
      limit: pageSize,
      offset: _profiles.length,
    );
    if (nextPage.isNotEmpty) {
      final existingIds = _profiles.map((p) => p.id).toSet();
      for (final item in nextPage) {
        if (!existingIds.contains(item.id)) {
          _profiles.add(item);
        }
      }
      notifyListeners();
    }
  }

  /// Search persisted records for the current user directly in SQLite.
  Future<List<UserModel>> searchProfiles(
    String query, {
    int limit = 100,
    int offset = 0,
  }) async {
    if (_db.isSupported) {
      return _db.getHoroscopeRecords(
        _ownerUserId,
        limit: limit,
        offset: offset,
        searchQuery: query,
      );
    }
    final q = query.trim().toLowerCase();
    return _profiles
        .where((p) =>
            p.name.toLowerCase().contains(q) ||
            p.placeOfBirth.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _migrateLegacyStorageIfNeeded(String targetOwnerId) async {
    try {
      final migrated = await _db.getStateValue('legacy_migrated');
      if (migrated == 'true') return;

      final rawData = ProfileStorage.loadData();
      if (rawData != null && rawData.trim().isNotEmpty) {
        final decoded = json.decode(rawData);
        final List<UserModel> legacyProfiles = [];
        String? legacyActiveId;

        if (decoded is Map<String, dynamic>) {
          if (decoded['profiles'] is List) {
            for (final item in decoded['profiles'] as List) {
              legacyProfiles.add(UserModel.fromMap(Map<String, dynamic>.from(item)));
            }
          }
          if (decoded['activeProfileId'] != null) {
            legacyActiveId = decoded['activeProfileId'].toString();
          }
        } else if (decoded is List) {
          for (final item in decoded) {
            legacyProfiles.add(UserModel.fromMap(Map<String, dynamic>.from(item)));
          }
        }

        if (legacyProfiles.isNotEmpty) {
          await _db.upsertHoroscopeRecordsBatch(targetOwnerId, legacyProfiles);
          if (legacyActiveId != null) {
            await _db.setStateValue(
              _activeProfileStateKey(targetOwnerId),
              legacyActiveId,
            );
          }
        }
      }

      await _db.setStateValue('legacy_migrated', 'true');
    } catch (e) {
      debugPrint('[ProfileService] Legacy migration note: $e');
    }
  }

  Future<void> _loadCurrentUserFromDb({
    required bool seedIfEmpty,
    UserModel? seedFromUser,
  }) async {
    _totalCount = await _db.getHoroscopeRecordCount(_ownerUserId);
    _profiles = await _db.getHoroscopeRecords(
      _ownerUserId,
      limit: defaultPageSize,
      offset: 0,
    );

    if (_totalCount == 0 && seedIfEmpty) {
      final defaultProfile = _buildDefaultProfile(seedFromUser);
      await _db.upsertHoroscopeRecord(_ownerUserId, defaultProfile);
      _profiles = [defaultProfile];
      _totalCount = 1;
      _activeProfileId = defaultProfile.id;
      await _db.setStateValue(
        _activeProfileStateKey(_ownerUserId),
        defaultProfile.id,
      );
    } else {
      _activeProfileId = await _db.getStateValue(_activeProfileStateKey(_ownerUserId));
      if (_activeProfileId == null && _profiles.isNotEmpty) {
        _activeProfileId = _profiles.first.id;
      } else if (_activeProfileId != null &&
          !_profiles.any((p) => p.id == _activeProfileId)) {
        final activeFromDb =
            await _db.getHoroscopeRecordById(_ownerUserId, _activeProfileId!);
        if (activeFromDb != null) {
          _profiles.insert(0, activeFromDb);
        } else if (_profiles.isNotEmpty) {
          _activeProfileId = _profiles.first.id;
        }
      }
    }

    final current = activeProfile;
    if (current != null && AuthService.currentUser != null) {
      AuthService.updateCurrentUser(current);
    } else if (current != null && _ownerUserId == 'guest_default') {
      AuthService.updateCurrentUser(current);
    }
  }

  UserModel _buildDefaultProfile(UserModel? existingUser) {
    if (existingUser != null) {
      return existingUser.copyWith(
        id: existingUser.id.isNotEmpty ? existingUser.id : 'prof_self_$_ownerUserId',
        relationship: existingUser.relationship.isNotEmpty
            ? existingUser.relationship
            : 'Self',
      );
    }
    return UserModel(
      id: 'prof_self',
      name: 'முதன்மை ஜாதகர் (Self)',
      mobile: '+91 9876543210',
      gender: 'Male',
      dob: '1995-08-15',
      timeOfBirth: '08:30 AM',
      placeOfBirth: 'Chennai, Tamil Nadu',
      city: 'Chennai',
      state: 'Tamil Nadu',
      country: 'India',
      zodiac: 'Leo',
      nakshatra: 'Purva Phalguni',
      lagna: 'Leo',
      walletBalance: 1000.0,
      role: 'User',
      profilePhoto: '',
      latitude: 13.0827,
      longitude: 80.2707,
      timezone: 5.5,
      relationship: 'Self',
    );
  }

  void _loadFromWebStorage() {
    try {
      final rawData = ProfileStorage.loadData();
      if (rawData != null && rawData.trim().isNotEmpty) {
        final decoded = json.decode(rawData);
        if (decoded is Map<String, dynamic>) {
          if (decoded['profiles'] is List) {
            _profiles = (decoded['profiles'] as List)
                .map((item) => UserModel.fromMap(Map<String, dynamic>.from(item)))
                .toList();
          }
          if (decoded['activeProfileId'] != null) {
            _activeProfileId = decoded['activeProfileId'].toString();
          }
        } else if (decoded is List) {
          _profiles = decoded
              .map((item) => UserModel.fromMap(Map<String, dynamic>.from(item)))
              .toList();
        }
      }
    } catch (e) {
      debugPrint('[ProfileService] Error loading web profiles: $e');
    }

    if (_profiles.isEmpty) {
      final defaultProfile = _buildDefaultProfile(AuthService.currentUser);
      _profiles.add(defaultProfile);
      _activeProfileId = defaultProfile.id;
      _persistWeb();
    }

    _totalCount = _profiles.length;
    if (_activeProfileId == null || !_profiles.any((p) => p.id == _activeProfileId)) {
      _activeProfileId = _profiles.first.id;
    }

    final current = activeProfile;
    if (current != null) {
      AuthService.updateCurrentUser(current);
    }
  }

  /// Select and switch to a profile
  Future<void> selectProfile(String profileId) async {
    if (_activeProfileId == profileId) return;

    UserModel? selected;
    final targetIndex = _profiles.indexWhere((p) => p.id == profileId);
    if (targetIndex != -1) {
      selected = _profiles[targetIndex];
    } else if (_db.isSupported) {
      selected = await _db.getHoroscopeRecordById(_ownerUserId, profileId);
      if (selected != null) {
        _profiles.insert(0, selected);
      }
    }

    if (selected != null) {
      _activeProfileId = profileId;
      AuthService.updateCurrentUser(selected);
      if (_db.isSupported) {
        await _db.setStateValue(_activeProfileStateKey(_ownerUserId), profileId);
      } else {
        _persistWeb();
      }
      notifyListeners();
    }
  }

  /// Alias for selectProfile
  Future<void> setActiveProfile(String profileId) => selectProfile(profileId);

  /// Add a new family/horoscope profile (unlimited offline profiles, isolated per user)
  Future<ProfileOperationResult> addProfile(UserModel newProfile) async {
    final String generatedId = newProfile.id.isNotEmpty
        ? newProfile.id
        : 'prof_${DateTime.now().millisecondsSinceEpoch}_${count + 1}';

    final profileToAdd = newProfile.copyWith(id: generatedId);

    if (_db.isSupported) {
      await _db.upsertHoroscopeRecord(_ownerUserId, profileToAdd);
      _totalCount = await _db.getHoroscopeRecordCount(_ownerUserId);
      await _db.setStateValue(_activeProfileStateKey(_ownerUserId), profileToAdd.id);
    }

    final existingIdx = _profiles.indexWhere((p) => p.id == profileToAdd.id);
    if (existingIdx != -1) {
      _profiles[existingIdx] = profileToAdd;
    } else {
      _profiles.add(profileToAdd);
    }
    if (!_db.isSupported) {
      _totalCount = _profiles.length;
      _persistWeb();
    }

    _activeProfileId = profileToAdd.id;
    AuthService.updateCurrentUser(profileToAdd);
    notifyListeners();

    return ProfileOperationResult(
      isSuccess: true,
      message: 'குடும்ப ஜாதகம் வெற்றிகரமாகச் சேமிக்கப்பட்டது.',
      profile: profileToAdd,
    );
  }

  /// High-speed batch insert for bulk imports / backups.
  Future<void> addProfilesBatch(List<UserModel> records) async {
    if (records.isEmpty) return;
    if (_db.isSupported) {
      await _db.upsertHoroscopeRecordsBatch(_ownerUserId, records);
      _totalCount = await _db.getHoroscopeRecordCount(_ownerUserId);
      _profiles = await _db.getHoroscopeRecords(
        _ownerUserId,
        limit: defaultPageSize,
        offset: 0,
      );
    } else {
      _profiles.addAll(records);
      _totalCount = _profiles.length;
      _persistWeb();
    }
    notifyListeners();
  }

  /// Update an existing profile
  Future<ProfileOperationResult> updateProfile(UserModel updatedProfile) async {
    final index = _profiles.indexWhere((p) => p.id == updatedProfile.id);
    final existsInDb = _db.isSupported
        ? (await _db.getHoroscopeRecordById(_ownerUserId, updatedProfile.id)) != null
        : false;

    if (index == -1 && !existsInDb) {
      return const ProfileOperationResult(
        isSuccess: false,
        message: 'ஜாதகம் கண்டறியப்படவில்லை.',
      );
    }

    if (index != -1) {
      _profiles[index] = updatedProfile;
    }

    if (_db.isSupported) {
      await _db.upsertHoroscopeRecord(_ownerUserId, updatedProfile);
    } else {
      _persistWeb();
    }

    if (_activeProfileId == updatedProfile.id) {
      AuthService.updateCurrentUser(updatedProfile);
    }

    notifyListeners();

    return ProfileOperationResult(
      isSuccess: true,
      message: 'ஜாதக விபரங்கள் புதுப்பிக்கப்பட்டன.',
      profile: updatedProfile,
    );
  }

  /// Delete a saved profile (strictly scoped to current owner user)
  Future<bool> deleteProfile(String profileId) async {
    bool deleted = false;
    if (_db.isSupported) {
      deleted = await _db.deleteHoroscopeRecord(_ownerUserId, profileId);
      _totalCount = await _db.getHoroscopeRecordCount(_ownerUserId);
    }

    final index = _profiles.indexWhere((p) => p.id == profileId);
    if (index != -1) {
      _profiles.removeAt(index);
      deleted = true;
    }

    if (!deleted) return false;

    if (!_db.isSupported) {
      _totalCount = _profiles.length;
      _persistWeb();
    }

    if (_activeProfileId == profileId) {
      if (_profiles.isNotEmpty) {
        _activeProfileId = _profiles.first.id;
        AuthService.updateCurrentUser(_profiles.first);
        if (_db.isSupported) {
          await _db.setStateValue(
            _activeProfileStateKey(_ownerUserId),
            _activeProfileId!,
          );
        }
      } else {
        _activeProfileId = null;
      }
    }

    notifyListeners();
    return true;
  }

  void _persistWeb() {
    try {
      final payload = {
        'version': 1,
        'activeProfileId': _activeProfileId,
        'profiles': _profiles.map((p) => p.toMap()).toList(),
      };
      ProfileStorage.saveData(json.encode(payload));
    } catch (e) {
      debugPrint('[ProfileService] Error persisting web profiles: $e');
    }
  }

  /// Refresh in-memory view from SQLite (e.g., after backup restore).
  Future<void> reloadFromDatabase() async {
    if (_db.isSupported) {
      await _loadCurrentUserFromDb(seedIfEmpty: false);
      notifyListeners();
    }
  }

  /// For unit testing only: reset internal state
  @visibleForTesting
  void resetForTesting() {
    _profiles = [];
    _totalCount = 0;
    _activeProfileId = null;
    _ownerUserId = 'guest_default';
    _isInitialized = false;
  }
}
