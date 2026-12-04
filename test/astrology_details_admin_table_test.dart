import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:astrocall/screens/admin/admin_dashboard_screen.dart';
import 'package:astrocall/services/astrology_details_service.dart';
import 'package:astrocall/services/auth_service.dart';
import 'package:astrocall/services/local_database_service.dart';
import 'package:astrocall/services/mock_data_service.dart';
import 'package:astrocall/widgets/admin/astrology_details_table_section.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('astrology_details_test_');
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
    AstrologyDetailsService.resetCacheForTest();
    // Clear existing test records
    final existing = await AstrologyDetailsService.fetchEntries();
    for (final e in existing) {
      await AstrologyDetailsService.deleteEntry(e.id);
    }
  });

  group('Astrology Details Service — Access Control, Validation & Persistence', () {
    test('1. Data layer blocks normal User and Astrologer roles from all operations', () async {
      AuthService.setActiveRole('Admin');
      final added = await AstrologyDetailsService.addEntry(
        astrologerName: 'Senthil Kumar',
        place: 'Chennai',
        storeName: 'Sri Murugan Jothidam',
        phoneNumber: '+91 9876543210',
      );

      for (final role in ['User', 'Astrologer']) {
        AuthService.setActiveRole(role);
        await expectLater(
          AstrologyDetailsService.fetchEntries(),
          throwsA(isA<AstrologyDetailsException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
        );
        await expectLater(
          AstrologyDetailsService.addEntry(
            astrologerName: 'Other',
            place: 'Madurai',
            storeName: 'Store B',
            phoneNumber: '9876500001',
          ),
          throwsA(isA<AstrologyDetailsException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
        );
        await expectLater(
          AstrologyDetailsService.updateEntry(
            id: added.id,
            astrologerName: 'Hacked',
            place: 'Madurai',
            storeName: 'Store B',
            phoneNumber: '9876500001',
          ),
          throwsA(isA<AstrologyDetailsException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
        );
        await expectLater(
          AstrologyDetailsService.deleteEntry(added.id),
          throwsA(isA<AstrologyDetailsException>().having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
        );
      }

      // Confirm record remained untouched
      AuthService.setActiveRole('Admin');
      final list = await AstrologyDetailsService.fetchEntries();
      expect(list.length, equals(1));
      expect(list.first.astrologerName, equals('Senthil Kumar'));
    });

    test('2. Validates required fields, phone format, and prevents duplicates', () async {
      await expectLater(
        AstrologyDetailsService.addEntry(
          astrologerName: ' ',
          place: 'Chennai',
          storeName: 'Store A',
          phoneNumber: '9876543210',
        ),
        throwsA(isA<AstrologyDetailsException>()),
      );

      await expectLater(
        AstrologyDetailsService.addEntry(
          astrologerName: 'Arun',
          place: 'Chennai',
          storeName: 'Store A',
          phoneNumber: '12345',
        ),
        throwsA(isA<AstrologyDetailsException>()),
      );

      await AstrologyDetailsService.addEntry(
        astrologerName: 'Arun',
        place: 'Chennai',
        storeName: 'Store A',
        phoneNumber: '+91 9876543210',
      );

      // Duplicate normalized phone rejected
      await expectLater(
        AstrologyDetailsService.addEntry(
          astrologerName: 'Different Name',
          place: 'Trichy',
          storeName: 'Store B',
          phoneNumber: '+9198765-43210',
        ),
        throwsA(isA<AstrologyDetailsException>()),
      );

      // Duplicate name + place + store rejected
      await expectLater(
        AstrologyDetailsService.addEntry(
          astrologerName: 'arun',
          place: 'chennai',
          storeName: 'store a',
          phoneNumber: '9123456789',
        ),
        throwsA(isA<AstrologyDetailsException>()),
      );
    });

    test('3. Persists across app restart and supports search, edit, delete', () async {
      final created = await AstrologyDetailsService.addEntry(
        astrologerName: 'Meenakshi Sundaram',
        place: 'Madurai',
        storeName: 'Meenakshi Astro Center',
        phoneNumber: '9443123456',
      );
      await AstrologyDetailsService.addEntry(
        astrologerName: 'Karthik Raj',
        place: 'Coimbatore',
        storeName: 'Kovai Jothida Nilayam',
        phoneNumber: '9842211223',
      );

      // Simulate app restart by clearing in-memory cache
      AstrologyDetailsService.resetCacheForTest();
      final reloaded = await AstrologyDetailsService.fetchEntries();
      expect(reloaded.length, equals(2));

      // Search by name, place, store, phone
      expect((await AstrologyDetailsService.fetchEntries(query: 'Madurai')).length, equals(1));
      expect((await AstrologyDetailsService.fetchEntries(query: 'Kovai')).length, equals(1));
      expect((await AstrologyDetailsService.fetchEntries(query: '944312')).length, equals(1));

      // Update
      final updated = await AstrologyDetailsService.updateEntry(
        id: created.id,
        astrologerName: 'Meenakshi Sundaram S',
        place: 'Madurai',
        storeName: 'Meenakshi Astro Hub',
        phoneNumber: '9443123456',
      );
      expect(updated.storeName, equals('Meenakshi Astro Hub'));

      // Delete
      await AstrologyDetailsService.deleteEntry(created.id);
      AstrologyDetailsService.resetCacheForTest();
      final afterDelete = await AstrologyDetailsService.fetchEntries();
      expect(afterDelete.length, equals(1));
      expect(afterDelete.first.astrologerName, equals('Karthik Raj'));
    });
  });

  group('Astrology Details Table UI — Admin Control', () {
    testWidgets('4. Non-admin sees access restriction without management buttons', (tester) async {
      AuthService.setActiveRole('User');
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AstrologyDetailsTableSection())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Admin access required'), findsOneWidget);
      expect(find.byKey(const Key('add_astrology_detail_btn')), findsNothing);
    });

    testWidgets('5. Admin can add, search, edit, and delete with confirmation in table', (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      AuthService.setActiveRole('Admin');
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: AstrologyDetailsTableSection())),
        ),
      );
      await tester.pumpAndSettle();

      // Add record
      await tester.tap(find.byKey(const Key('add_astrology_detail_btn')));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Ramesh Iyer');
      await tester.enterText(fields.at(1), 'Thanjavur');
      await tester.enterText(fields.at(2), 'Brihadeeswarar Jothidam');
      await tester.enterText(fields.at(3), '9876543211');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Verify table columns & row values
      expect(find.text('Astrologer Name'), findsOneWidget);
      expect(find.text('Place'), findsOneWidget);
      expect(find.text('Store Name'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('Ramesh Iyer'), findsOneWidget);
      expect(find.text('Thanjavur'), findsOneWidget);
      expect(find.text('Brihadeeswarar Jothidam'), findsOneWidget);
      expect(find.text('9876543211'), findsOneWidget);

      // Search
      await tester.enterText(find.byKey(const Key('astrology_details_search_field')), 'Thanjavur');
      await tester.pumpAndSettle();
      expect(find.text('Ramesh Iyer'), findsOneWidget);

      // Edit
      await tester.tap(find.byTooltip('Edit'));
      await tester.pumpAndSettle();
      final editFields = find.byType(TextFormField);
      await tester.enterText(editFields.at(1), 'Kumbakonam');
      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      // Clear search to verify updated Place
      await tester.enterText(find.byKey(const Key('astrology_details_search_field')), '');
      await tester.pumpAndSettle();
      expect(find.text('Kumbakonam'), findsOneWidget);

      // Delete with confirmation
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete Astrology Detail'), findsOneWidget);
      await tester.tap(find.widgetWithText(ElevatedButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Ramesh Iyer'), findsNothing);
    });

    testWidgets('6. AdminDashboardScreen hosts Astrology Details Management Table tile', (tester) async {
      tester.view.physicalSize = const Size(1200, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // Avoid blocked NetworkImage HTTP requests from mock avatars in test environment
      final savedMock = List.of(MockDataService.astrologers);
      MockDataService.astrologers.clear();
      addTearDown(() {
        MockDataService.astrologers
          ..clear()
          ..addAll(savedMock);
      });

      AuthService.setActiveRole('Admin');
      String? navigatedRoute;
      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboardScreen(onNavigate: (r) => navigatedRoute = r),
        ),
      );
      await tester.pump(const Duration(seconds: 4));

      expect(find.text('Astrology Details Management Table'), findsOneWidget);
      await tester.tap(find.text('Astrology Details Management Table'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(navigatedRoute, equals('/admin_astrologer_directory'));
    });
  });
}
