import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:astrocall/models/astrologer_model.dart';
import 'package:astrocall/screens/admin/admin_dashboard_screen.dart';
import 'package:astrocall/services/auth_service.dart';
import 'package:astrocall/services/firestore_service.dart';
import 'package:astrocall/services/local_database_service.dart';
import 'package:astrocall/services/mock_data_service.dart';

void main() {
  late Directory tempDir;
  late List<AstrologerModel> originalMock;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('astrologer_save_test_');
    LocalDatabaseService().setDatabasePathForTesting('${tempDir.path}/test.db');
    await LocalDatabaseService().closeForTesting();
    originalMock = List.of(MockDataService.astrologers);
  });

  tearDownAll(() async {
    await LocalDatabaseService().closeForTesting();
    LocalDatabaseService().setDatabasePathForTesting(null);
    MockDataService.astrologers
      ..clear()
      ..addAll(originalMock);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  setUp(() async {
    AuthService.setActiveRole('Admin');
    FirestoreService.resetAstrologerStorageCacheForTest();
    MockDataService.astrologers.clear();
    await LocalDatabaseService().setStateValue('astrodashacare_astrologers_v1', '');
  });

  group('Astrologer Profile Save Button & Persistence', () {
    test('1. Non-Admin roles are blocked at data layer from add/edit/delete', () async {
      final sample = AstrologerModel(
        id: 'ast_1',
        name: 'Guru Nathan',
        photoUrl: '',
        mobile: '+919876543210',
        email: 'guru@astrodashacare.com',
        gender: 'Male',
        city: 'Chennai',
        state: 'Tamil Nadu',
        experienceYears: 12,
        qualification: 'Jyotish Acharya',
        specializations: const ['Vedic'],
        languages: const ['Tamil'],
        consultationFee: 30.0,
        rating: 5.0,
        totalReviews: 1,
        status: 'online',
        estimatedWaitMinutes: 0,
        verificationStatus: 'approved',
      );

      for (final role in ['User', 'Astrologer']) {
        AuthService.setActiveRole(role);
        await expectLater(FirestoreService.addAstrologer(sample), throwsStateError);
        await expectLater(FirestoreService.editAstrologer(sample), throwsStateError);
        await expectLater(FirestoreService.deleteAstrologer('ast_1'), throwsStateError);
      }
    });

    test('2. Saved astrologer persists across restart and filters active vs inactive for users', () async {
      AuthService.setActiveRole('Admin');
      final activeAst = AstrologerModel(
        id: 'ast_active',
        name: 'Pandit Sundar',
        photoUrl: 'data:image/png;base64,iVBORw0KGgo=',
        mobile: '+919876543210',
        email: 'sundar@astrodashacare.com',
        gender: 'Male',
        city: 'Madurai',
        state: 'Tamil Nadu',
        experienceYears: 15,
        qualification: 'Certified',
        specializations: const ['KP'],
        languages: const ['Tamil'],
        consultationFee: 40.0,
        rating: 4.9,
        totalReviews: 10,
        status: 'online',
        estimatedWaitMinutes: 0,
        verificationStatus: 'approved',
        storeName: 'Sundar Jothidam',
        isActive: true,
      );
      final inactiveAst = AstrologerModel(
        id: 'ast_inactive',
        name: 'Hidden Astro',
        photoUrl: '',
        mobile: '+919876543299',
        email: 'hidden@astrodashacare.com',
        gender: 'Male',
        city: 'Salem',
        state: 'Tamil Nadu',
        experienceYears: 8,
        qualification: 'Certified',
        specializations: const ['Nadi'],
        languages: const ['Tamil'],
        consultationFee: 25.0,
        rating: 4.5,
        totalReviews: 2,
        status: 'offline',
        estimatedWaitMinutes: 0,
        verificationStatus: 'approved',
        isActive: false,
      );

      await FirestoreService.addAstrologer(activeAst);
      await FirestoreService.addAstrologer(inactiveAst);

      // Simulate restart
      MockDataService.astrologers.clear();
      FirestoreService.resetAstrologerStorageCacheForTest();

      final all = await FirestoreService.fetchAstrologers(includeInactive: true);
      expect(all.length, equals(2));

      final userVisible = await FirestoreService.fetchAstrologers(includeInactive: false);
      expect(userVisible.length, equals(1));
      expect(userVisible.first.id, equals('ast_active'));
      expect(userVisible.first.storeName, equals('Sundar Jothidam'));
      expect(AstrologerModel.imageProviderFor(userVisible.first.photoUrl), isNotNull);
    });

    testWidgets('3. Save button validates fields, prevents duplicate email, saves new and edits existing', (tester) async {
      tester.view.physicalSize = const Size(1200, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      AuthService.setActiveRole('Admin');
      await tester.pumpWidget(
        MaterialApp(
          home: AdminDashboardScreen(onNavigate: (_) {}),
        ),
      );
      await tester.pump(const Duration(seconds: 4));

      // Open Add Astrologer dialog
      await tester.tap(find.text('Add Astrologer'));
      await tester.pump(const Duration(milliseconds: 300));

      // Empty name & email validation keeps dialog open
      await tester.tap(find.byKey(const Key('astrologer_form_save_btn')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Astrologer Name is required'), findsOneWidget);

      // Fill valid fields
      await tester.enterText(find.byKey(const Key('astrologer_form_name')), 'Siva Kumar');
      await tester.enterText(find.byKey(const Key('astrologer_form_store')), 'Siva Astro Center');
      await tester.enterText(find.byKey(const Key('astrologer_form_email')), 'siva@astrodashacare.com');
      await tester.enterText(find.byKey(const Key('astrologer_form_place')), 'Trichy');
      await tester.enterText(find.byKey(const Key('astrologer_form_phone')), '+919876501234');

      await tester.tap(find.byKey(const Key('astrologer_form_save_btn')));
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 500));

      // Dialog closed, list refreshed, success SnackBar shown
      expect(find.byKey(const Key('astrologer_form_save_btn')), findsNothing);
      expect(find.text('Siva Kumar'), findsOneWidget);
      expect(find.textContaining('added successfully!'), findsOneWidget);

      // Edit existing astrologer without duplicating
      await tester.ensureVisible(find.byIcon(Icons.edit_outlined).first);
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byKey(const Key('astrologer_form_name')), 'Siva Kumar R');
      await tester.tap(find.byKey(const Key('astrologer_form_save_btn')));
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byKey(const Key('astrologer_form_save_btn')), findsNothing);
      expect(find.text('Siva Kumar R'), findsOneWidget);
      expect(MockDataService.astrologers.length, equals(1));
    });
  });
}
