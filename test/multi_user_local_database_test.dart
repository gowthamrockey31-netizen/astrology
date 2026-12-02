import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:astrocall/models/user_model.dart';
import 'package:astrocall/services/auth_service.dart';
import 'package:astrocall/services/encrypted_backup_service.dart';
import 'package:astrocall/services/local_database_service.dart';
import 'package:astrocall/services/profile_service.dart';
import 'package:astrocall/services/profile_storage.dart';

UserModel _buildHoroscope({
  required String id,
  required String name,
  required String dob,
  String tob = '06:30 AM',
  String place = 'Chennai, Tamil Nadu',
  double lat = 13.0827,
  double lon = 80.2707,
}) {
  return UserModel(
    id: id,
    name: name,
    mobile: '+919876543210',
    gender: 'Male',
    dob: dob,
    timeOfBirth: tob,
    placeOfBirth: place,
    city: 'Chennai',
    state: 'Tamil Nadu',
    country: 'India',
    zodiac: 'Leo',
    nakshatra: 'Magha',
    lagna: 'Leo',
    walletBalance: 500.0,
    role: 'User',
    profilePhoto: '',
    latitude: lat,
    longitude: lon,
    timezone: 5.5,
    relationship: 'Other',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfiNoIsolate;

  late Directory tempDir;
  late String dbPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('astro_multiuser_db_');
    dbPath = '${tempDir.path}/astrodashacare_test.db';
    LocalDatabaseService().setDatabasePathForTesting(dbPath);
    await LocalDatabaseService().closeForTesting();
    AuthService.logout();
    ProfileStorage.saveData('');
    ProfileService().resetForTesting();
    // Mark legacy_migrated so tests start with a clean DB unless testing migration
    await LocalDatabaseService().setStateValue('legacy_migrated', 'true');
  });

  tearDown(() async {
    await LocalDatabaseService().closeForTesting();
    LocalDatabaseService().setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Multi-User Local Database & Horoscope Persistence', () {
    test('Tests 1-6: User A (100 records) & User B (50 records) strict isolation across login/logout', () async {
      // 1. Register User A and save 100 horoscope records
      final regA = await AuthService.register('9000000001', 'passA123', name: 'User A');
      expect(regA.isSuccess, isTrue);
      final userAId = regA.user!.id;

      final recordsA = List<UserModel>.generate(
        100,
        (i) => _buildHoroscope(
          id: 'rec_a_$i',
          name: 'UserA Horoscope $i',
          dob: '1990-01-${(i % 28 + 1).toString().padLeft(2, '0')}',
          lat: 13.0 + (i * 0.001),
          lon: 80.0 + (i * 0.001),
        ),
      );
      await ProfileService().addProfilesBatch(recordsA);
      // 1 default Self + 100 added = 101
      expect(ProfileService().count, equals(101));

      // 2. Log out User A and register/login as User B
      AuthService.logout();
      expect(ProfileService().profiles, isEmpty);

      final regB = await AuthService.register('9000000002', 'passB123', name: 'User B');
      expect(regB.isSuccess, isTrue);
      final userBId = regB.user!.id;
      expect(userBId, isNot(equals(userAId)));

      // 3. Verify User B cannot access User A's records
      expect(ProfileService().count, equals(1)); // Only User B's own default Self profile
      expect(
        ProfileService().profiles.any((p) => p.id.startsWith('rec_a_')),
        isFalse,
      );
      final crossCheck = await LocalDatabaseService().getHoroscopeRecordById(userBId, 'rec_a_0');
      expect(crossCheck, isNull);

      // 4. Save 50 records for User B
      final recordsB = List<UserModel>.generate(
        50,
        (i) => _buildHoroscope(
          id: 'rec_b_$i',
          name: 'UserB Horoscope $i',
          dob: '1992-05-${(i % 28 + 1).toString().padLeft(2, '0')}',
        ),
      );
      await ProfileService().addProfilesBatch(recordsB);
      expect(ProfileService().count, equals(51));

      // 5. Log out User B and log back in as User A
      AuthService.logout();
      final loginA = await AuthService.login('9000000001', 'passA123');
      expect(loginA.isSuccess, isTrue);
      expect(loginA.user!.id, equals(userAId));

      // 6. Verify all 100 records (+ Self = 101) for User A are still available
      expect(ProfileService().count, equals(101));
      expect(
        ProfileService().profiles.any((p) => p.id == 'rec_a_99'),
        isTrue,
      );
      expect(
        ProfileService().profiles.any((p) => p.id.startsWith('rec_b_')),
        isFalse,
      );

      // Verify wrong password is rejected
      AuthService.logout();
      final badLogin = await AuthService.login('9000000001', 'wrong_pass');
      expect(badLogin.isSuccess, isFalse);
    });

    test('Tests 7-8: Persistence across force-stop / app restart / phone reboot', () async {
      final reg = await AuthService.register('9111111111', 'secret99', name: 'Reboot Tester');
      expect(reg.isSuccess, isTrue);

      final customRecord = _buildHoroscope(
        id: 'persist_1',
        name: 'Senthilkumar',
        dob: '1984-07-19',
        tob: '05:42 AM',
        place: 'Madurai, Tamil Nadu',
        lat: 9.9252,
        lon: 78.1198,
      );
      await ProfileService().addProfile(customRecord);

      // Simulate force-stop / phone reboot: close DB & wipe all in-memory state
      await LocalDatabaseService().closeForTesting();
      AuthService.updateCurrentUser(
        UserModel(
          id: '',
          name: '',
          mobile: '',
          gender: 'Male',
          dob: '2000-01-01',
          timeOfBirth: '12:00 PM',
          placeOfBirth: '',
          city: '',
          state: '',
          country: '',
          zodiac: '',
          nakshatra: '',
          lagna: '',
          walletBalance: 0,
          profilePhoto: '',
        ),
      );
      AuthService.logout();
      ProfileService().resetForTesting();

      // Reopen app cold: login again & initialize
      final loginAfterReboot = await AuthService.login('9111111111', 'secret99');
      expect(loginAfterReboot.isSuccess, isTrue);

      final loaded = ProfileService().profiles.firstWhere((p) => p.id == 'persist_1');
      expect(loaded.name, equals('Senthilkumar'));
      expect(loaded.dob, equals('1984-07-19'));
      expect(loaded.timeOfBirth, equals('05:42 AM'));
      expect(loaded.placeOfBirth, equals('Madurai, Tamil Nadu'));
      expect(loaded.latitude, closeTo(9.9252, 0.0001));
      expect(loaded.longitude, closeTo(78.1198, 0.0001));
    });

    test('Test 9: Performance & pagination with 1,000+ records for a single user', () async {
      final reg = await AuthService.register('9222222222', 'perf1000', name: 'Heavy User');
      expect(reg.isSuccess, isTrue);

      final bulk = List<UserModel>.generate(
        1000,
        (i) => _buildHoroscope(
          id: 'bulk_$i',
          name: 'Client Horoscope $i',
          dob: '1988-03-${(i % 28 + 1).toString().padLeft(2, '0')}',
        ),
      );
      await ProfileService().addProfilesBatch(bulk);

      // 1 default Self + 1,000 bulk = 1,001 total records
      expect(ProfileService().count, equals(1001));
      // Pagination keeps initial in-memory page bounded (defaultPageSize = 200)
      expect(ProfileService().profiles.length, equals(ProfileService.defaultPageSize));
      expect(ProfileService().hasMoreProfiles, isTrue);

      // Load next page on demand
      await ProfileService().loadMoreProfiles();
      expect(ProfileService().profiles.length, equals(ProfileService.defaultPageSize * 2));

      // Direct indexed SQLite search finds record #987 without loading all 1,001 into memory
      final found = await ProfileService().searchProfiles('Client Horoscope 987');
      expect(found.any((p) => p.id == 'bulk_987'), isTrue);
    });

    test('Tests 10-11: Encrypted backup export, integrity validation, cross-device restore & duplicate prevention', () async {
      final regA = await AuthService.register('9333333333', 'backupPass', name: 'Backup Owner');
      expect(regA.isSuccess, isTrue);
      final userAId = regA.user!.id;

      await ProfileService().addProfile(
        _buildHoroscope(
          id: 'bak_1',
          name: 'Meenakshi',
          dob: '1991-11-05',
          tob: '09:15 AM',
          place: 'Coimbatore, Tamil Nadu',
          lat: 11.0168,
          lon: 76.9558,
        ),
      );
      await ProfileService().addProfile(
        _buildHoroscope(
          id: 'bak_2',
          name: 'Karthik',
          dob: '1987-04-22',
          tob: '04:40 PM',
          place: 'Trichy, Tamil Nadu',
          lat: 10.7905,
          lon: 78.7047,
        ),
      );

      final backupSvc = EncryptedBackupService();
      final exportRes = await backupSvc.exportUserBackup(
        ownerUserId: userAId,
        passphrase: 'StrongBackupKey!2026',
        customDirectoryPath: tempDir.path,
      );
      expect(exportRes.isSuccess, isTrue);
      expect(exportRes.recordCount, equals(3)); // Self + bak_1 + bak_2
      expect(exportRes.filePath, isNotNull);
      expect(File(exportRes.filePath!).existsSync(), isTrue);

      final encryptedContent = await File(exportRes.filePath!).readAsString();

      // Wrong passphrase must fail integrity check
      final wrongPassPreview = await backupSvc.inspectBackup(
        encryptedContent: encryptedContent,
        passphrase: 'wrong-key',
        targetOwnerUserId: userAId,
      );
      expect(wrongPassPreview.isValid, isFalse);

      // Tampered ciphertext must fail HMAC check
      final tamperedMap = json.decode(encryptedContent) as Map<String, dynamic>;
      tamperedMap['recordCount'] = 999;
      final tamperedPreview = await backupSvc.inspectBackup(
        encryptedContent: json.encode(tamperedMap),
        passphrase: 'StrongBackupKey!2026',
        targetOwnerUserId: userAId,
      );
      expect(tamperedPreview.isValid, isFalse);

      // Simulate Device 2 (brand new SQLite database)
      await LocalDatabaseService().closeForTesting();
      final device2DbPath = '${tempDir.path}/device2.db';
      LocalDatabaseService().setDatabasePathForTesting(device2DbPath);
      await LocalDatabaseService().setStateValue('legacy_migrated', 'true');
      AuthService.logout();
      ProfileService().resetForTesting();

      final regDevice2 = await AuthService.register('9333333333', 'backupPass', name: 'Backup Owner');
      expect(regDevice2.isSuccess, isTrue);
      final device2UserId = regDevice2.user!.id;
      expect(device2UserId, equals(userAId));

      // Restore on Device 2
      final restore1 = await backupSvc.restoreBackup(
        encryptedContent: encryptedContent,
        passphrase: 'StrongBackupKey!2026',
        targetOwnerUserId: device2UserId,
        overwriteExisting: false,
      );
      expect(restore1.isSuccess, isTrue);
      expect(restore1.importedCount, equals(2)); // bak_1 & bak_2 (Self already exists)
      expect(ProfileService().count, equals(3));

      // Re-restore the exact same backup -> must skip ALL duplicates and create 0 new rows
      final restore2 = await backupSvc.restoreBackup(
        encryptedContent: encryptedContent,
        passphrase: 'StrongBackupKey!2026',
        targetOwnerUserId: device2UserId,
        overwriteExisting: false,
      );
      expect(restore2.isSuccess, isTrue);
      expect(restore2.importedCount, equals(0));
      expect(restore2.skippedDuplicates, equals(3));
      expect(ProfileService().count, equals(3));
    });

    test('Security: Password is stored as salted hash (never plain text)', () async {
      await AuthService.register('9444444444', 'MyPlainSecret99', name: 'Sec User');
      final account = await LocalDatabaseService().getUserByIdentifier('9444444444');
      expect(account, isNotNull);
      expect(account!.passwordHash, isNot(equals('MyPlainSecret99')));
      expect(account.passwordSalt.isNotEmpty, isTrue);
      expect(
        LocalDatabaseService.verifyPassword(
          'MyPlainSecret99',
          account.passwordSalt,
          account.passwordHash,
        ),
        isTrue,
      );
    });
  });
}
