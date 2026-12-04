import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/terms_model.dart';
import '../models/astrologer_model.dart';
import '../models/magazine_model.dart';
import '../models/horoscope_model.dart';
import '../services/mock_data_service.dart';
import '../services/api_service.dart';
import '../services/astrologer_storage.dart';
import '../services/auth_service.dart';
import '../services/local_database_service.dart';

class FirestoreService {
  // Terms & Conditions (Admin editable, saved in MongoDB)
  static Future<List<TermItemModel>> fetchTermsAndConditions() async {
    final list = await ApiService.fetchTermsAndConditions();
    if (list.isNotEmpty) {
      MockDataService.termsAndConditions.clear();
      MockDataService.termsAndConditions.addAll(list);
      return list;
    }
    return List.from(MockDataService.termsAndConditions);
  }

  static Future<bool> addTerm(String title, String description) async {
    final newTerm = TermItemModel(
      id: 'tc_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      description: description,
      orderIndex: MockDataService.termsAndConditions.length + 1,
    );
    MockDataService.termsAndConditions.add(newTerm);
    await ApiService.addTerm(newTerm);
    return true;
  }

  static Future<bool> editTerm(String id, String title, String description) async {
    final index = MockDataService.termsAndConditions.indexWhere((t) => t.id == id);
    final updated = TermItemModel(
      id: id,
      title: title,
      description: description,
      orderIndex: index != -1 ? MockDataService.termsAndConditions[index].orderIndex : 1,
    );
    if (index != -1) {
      MockDataService.termsAndConditions[index] = updated;
    }
    await ApiService.editTerm(updated);
    return true;
  }

  static Future<bool> deleteTerm(String id) async {
    MockDataService.termsAndConditions.removeWhere((t) => t.id == id);
    await ApiService.deleteTerm(id);
    return true;
  }

  static const String _astrologersStateKey = 'astrodashacare_astrologers_v1';
  static bool _astrologersLoadedFromStorage = false;

  static void _requireAdminForAstrologerMutation() {
    if (!AuthService.isAdmin) {
      throw StateError('Unauthorized: Only Admin users can modify astrologer profiles.');
    }
  }

  @visibleForTesting
  static void resetAstrologerStorageCacheForTest() {
    _astrologersLoadedFromStorage = false;
  }

  static Future<void> _hydrateAstrologersFromStorage() async {
    if (_astrologersLoadedFromStorage) return;
    _astrologersLoadedFromStorage = true;

    String? rawJson;
    if (kIsWeb) {
      rawJson = AstrologerStorage.loadData();
    } else if (LocalDatabaseService().isSupported) {
      try {
        rawJson = await LocalDatabaseService().getStateValue(_astrologersStateKey);
      } catch (_) {}
    }

    if (rawJson != null && rawJson.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson);
        if (decoded is List && decoded.isNotEmpty) {
          final parsed = decoded
              .map((item) => AstrologerModel.fromMap(Map<String, dynamic>.from(item)))
              .toList();
          MockDataService.astrologers
            ..clear()
            ..addAll(parsed);
        }
      } catch (_) {}
    }
  }

  static Future<void> _persistAstrologers() async {
    final jsonStr = jsonEncode(MockDataService.astrologers.map((e) => e.toMap()).toList());
    if (kIsWeb) {
      AstrologerStorage.saveData(jsonStr);
    } else if (LocalDatabaseService().isSupported) {
      await LocalDatabaseService().setStateValue(_astrologersStateKey, jsonStr);
    }
  }

  // Astrologers CRUD & Verification
  static Future<List<AstrologerModel>> fetchAstrologers({bool includeInactive = true}) async {
    final list = await ApiService.fetchAstrologers();
    if (list.isNotEmpty) {
      MockDataService.astrologers
        ..clear()
        ..addAll(list);
      _astrologersLoadedFromStorage = true;
      await _persistAstrologers();
    } else {
      await _hydrateAstrologersFromStorage();
    }

    final all = List<AstrologerModel>.from(MockDataService.astrologers);
    if (includeInactive) return all;
    return all.where((a) => a.isActive && a.verificationStatus != 'rejected').toList();
  }

  static Future<bool> addAstrologer(AstrologerModel ast) async {
    _requireAdminForAstrologerMutation();
    await _hydrateAstrologersFromStorage();

    final emailNorm = ast.email.trim().toLowerCase();
    if (MockDataService.astrologers.any((a) => a.email.trim().toLowerCase() == emailNorm)) {
      throw StateError("Email '$emailNorm' is already assigned to another astrologer.");
    }

    MockDataService.astrologers.insert(0, ast);
    await _persistAstrologers();
    await ApiService.addAstrologer(ast);
    return true;
  }

  static Future<bool> editAstrologer(AstrologerModel updatedAst) async {
    _requireAdminForAstrologerMutation();
    await _hydrateAstrologersFromStorage();

    final emailNorm = updatedAst.email.trim().toLowerCase();
    if (MockDataService.astrologers.any(
      (a) => a.id != updatedAst.id && a.email.trim().toLowerCase() == emailNorm,
    )) {
      throw StateError("Email '$emailNorm' is already assigned to another astrologer.");
    }

    final index = MockDataService.astrologers.indexWhere((a) => a.id == updatedAst.id);
    if (index == -1) {
      throw StateError('Astrologer record not found.');
    }
    MockDataService.astrologers[index] = updatedAst;
    await _persistAstrologers();
    await ApiService.editAstrologer(updatedAst);
    return true;
  }

  static Future<bool> deleteAstrologer(String id) async {
    _requireAdminForAstrologerMutation();
    await _hydrateAstrologersFromStorage();
    MockDataService.astrologers.removeWhere((a) => a.id == id);
    await _persistAstrologers();
    await ApiService.deleteAstrologer(id);
    return true;
  }

  static Future<bool> approveAstrologer(String id) async {
    _requireAdminForAstrologerMutation();
    await _hydrateAstrologersFromStorage();
    final index = MockDataService.astrologers.indexWhere((a) => a.id == id);
    if (index != -1) {
      final current = MockDataService.astrologers[index];
      MockDataService.astrologers[index] = AstrologerModel.fromMap({
        ...current.toMap(),
        'verificationStatus': 'approved',
      });
      await _persistAstrologers();
    }
    await ApiService.approveAstrologer(id);
    return true;
  }

  static Future<bool> rejectAstrologer(String id) async {
    _requireAdminForAstrologerMutation();
    await _hydrateAstrologersFromStorage();
    final index = MockDataService.astrologers.indexWhere((a) => a.id == id);
    if (index != -1) {
      final current = MockDataService.astrologers[index];
      MockDataService.astrologers[index] = AstrologerModel.fromMap({
        ...current.toMap(),
        'verificationStatus': 'rejected',
      });
    }
    await ApiService.rejectAstrologer(id);
    return true;
  }

  // Magazine CMS
  static Future<List<MagazineArticleModel>> fetchMagazineArticles() async {
    final list = await ApiService.fetchMagazineArticles();
    if (list.isNotEmpty) {
      MockDataService.magazineArticles.clear();
      MockDataService.magazineArticles.addAll(list);
      return list;
    }
    return List.from(MockDataService.magazineArticles);
  }

  static Future<bool> addMagazineArticle(MagazineArticleModel article) async {
    MockDataService.magazineArticles.insert(0, article);
    await ApiService.addMagazineArticle(article);
    return true;
  }

  static Future<bool> editMagazineArticle(MagazineArticleModel article) async {
    final index = MockDataService.magazineArticles.indexWhere((a) => a.id == article.id);
    if (index != -1) {
      MockDataService.magazineArticles[index] = article;
    }
    await ApiService.editMagazineArticle(article);
    return true;
  }

  static Future<bool> deleteMagazineArticle(String id) async {
    MockDataService.magazineArticles.removeWhere((a) => a.id == id);
    await ApiService.deleteMagazineArticle(id);
    return true;
  }

  // Horoscope CRUD
  static Future<HoroscopePredictionModel> getHoroscopePrediction(String sign) async {
    final remote = await ApiService.getHoroscopePrediction(sign);
    if (remote != null) {
      MockDataService.customPredictions[sign] = remote;
      return remote;
    }
    if (MockDataService.customPredictions.containsKey(sign)) {
      return MockDataService.customPredictions[sign]!;
    }
    return HoroscopePredictionModel.forSign(sign);
  }

  static Future<bool> saveHoroscopePrediction(HoroscopePredictionModel prediction) async {
    MockDataService.customPredictions[prediction.zodiacSign] = prediction;
    MockDataService.deletedPredictions.remove(prediction.zodiacSign);
    await ApiService.saveHoroscopePrediction(prediction);
    return true;
  }

  static Future<bool> deleteHoroscopePrediction(String sign) async {
    MockDataService.customPredictions.remove(sign);
    MockDataService.deletedPredictions.add(sign);
    await ApiService.deleteHoroscopePrediction(sign);
    return true;
  }
}
