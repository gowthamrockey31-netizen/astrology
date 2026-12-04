import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:astrocall/screens/admin/astrologer_directory_admin_screen.dart';
import 'package:astrocall/screens/directory/astrologer_directory_screen.dart';
import 'package:astrocall/services/astrologer_directory_service.dart';
import 'package:astrocall/services/auth_service.dart';
import 'package:astrocall/services/local_database_service.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('astrologer_dir_test_');
    LocalDatabaseService().setDatabasePathForTesting('${tempDir.path}/test.db');
    await LocalDatabaseService().closeForTesting();
  });

  tearDownAll(() async {
    await LocalDatabaseService().closeForTesting();
    LocalDatabaseService().setDatabasePathForTesting(null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    AuthService.setActiveRole('Admin');
    AstrologerDirectoryService.resetCacheForTest();
    await LocalDatabaseService().setStateValue('astrologer_directory_entries_v1', '');
  });

  group('Astrologer Directory (Admin + Public User Read-Only)', () {
    test('1. Data layer enforces Admin-only writes and exposes active entries publicly', () async {
      final active = await AstrologerDirectoryService.addEntry(
        name: 'Guru Senthil',
        place: 'Chennai',
        storeName: 'Sri Murugan Jothidam',
        phoneNumber: '9876543210',
        isActive: true,
      );
      await AstrologerDirectoryService.addEntry(
        name: 'Hidden Astro',
        place: 'Salem',
        storeName: 'Hidden Store',
        phoneNumber: '9876543219',
        isActive: false,
      );

      // Normal User can read active only, and cannot write/delete
      AuthService.setActiveRole('User');
      final pub = await AstrologerDirectoryService.fetchPublicActiveEntries();
      expect(pub.length, equals(1));
      expect(pub.first.name, equals('Guru Senthil'));

      await expectLater(
        AstrologerDirectoryService.fetchAllAdminEntries(),
        throwsA(isA<AstrologerDirectoryException>().having((e) => e.isUnauthorized, 'unauth', isTrue)),
      );
      await expectLater(
        AstrologerDirectoryService.addEntry(
          name: 'Hack',
          place: 'X',
          storeName: 'Y',
          phoneNumber: '9123456780',
        ),
        throwsA(isA<AstrologerDirectoryException>().having((e) => e.isUnauthorized, 'unauth', isTrue)),
      );
      await expectLater(
        AstrologerDirectoryService.deleteEntry(active.id),
        throwsA(isA<AstrologerDirectoryException>().having((e) => e.isUnauthorized, 'unauth', isTrue)),
      );
    });

    testWidgets('2. Admin screen adds, searches, and shows record; Public screen is read-only', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      AuthService.setActiveRole('Admin');
      await tester.pumpWidget(const MaterialApp(home: AstrologerDirectoryAdminScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byKey(const Key('dir_add_record_btn')));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.enterText(find.byKey(const Key('dir_form_name')), 'Pandit Kumar');
      await tester.enterText(find.byKey(const Key('dir_form_place')), 'Madurai');
      await tester.enterText(find.byKey(const Key('dir_form_store')), 'Meenakshi Astro');
      await tester.enterText(find.byKey(const Key('dir_form_phone')), '9443123456');

      await tester.tap(find.byKey(const Key('dir_form_save_btn')));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Pandit Kumar'), findsOneWidget);
      expect(find.text('Madurai'), findsOneWidget);
      expect(find.text('Meenakshi Astro'), findsOneWidget);
      expect(find.text('9443123456'), findsOneWidget);

      // Verify Public User screen displays it read-only
      AuthService.setActiveRole('User');
      await tester.pumpWidget(const MaterialApp(home: AstrologerDirectoryScreen()));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Pandit Kumar'), findsOneWidget);
      expect(find.text('Meenakshi Astro'), findsOneWidget);
      expect(find.text('Madurai'), findsOneWidget);
      expect(find.text('9443123456'), findsOneWidget);
      expect(find.byKey(const Key('dir_add_record_btn')), findsNothing);
    });
  });
}
