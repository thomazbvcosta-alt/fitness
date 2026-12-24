import 'dart:convert';

import 'package:fitness/account_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const savedLoginStorageKey = 'fitness_auto_login_v1';

/// Dados salvos no navegador para restaurar o login automaticamente.
class SavedLoginSession {
  const SavedLoginSession({
    required this.email,
    required this.gender,
    this.accountId,
    this.ageYears,
    this.heightCm,
  });

  final String email;
  final AccountGender gender;
  final String? accountId;
  final int? ageYears;
  final int? heightCm;

  Map<String, Object?> toJson() => <String, Object?>{
    'email': email,
    'accountId': accountId,
    'profile': <String, Object?>{
      'gender': gender.value,
      'ageYears': ageYears,
      'heightCm': heightCm,
    },
  };

  static SavedLoginSession? tryParse(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final email = decoded['email'];
      final profile = decoded['profile'];
      if (email is! String || email.isEmpty || profile is! Map) return null;
      final gender = AccountGender.fromValue(profile['gender']);
      if (gender == null) return null;
      final accountId = decoded['accountId'];
      final age = profile['ageYears'];
      final height = profile['heightCm'];
      return SavedLoginSession(
        email: email,
        gender: gender,
        accountId: accountId is String && accountId.isNotEmpty
            ? accountId
            : null,
        ageYears: age is int && age >= 1 && age <= 120 ? age : null,
        heightCm: height is int && height >= 50 && height <= 250
            ? height
            : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Implementação para Android, iOS, desktop e testes. Na web este arquivo é
/// substituído por `web_session_web.dart`, que usa o localStorage do navegador.
Future<SavedLoginSession?> loadSavedLoginSession() async {
  final preferences = await SharedPreferences.getInstance();
  return SavedLoginSession.tryParse(
    preferences.getString(savedLoginStorageKey),
  );
}

Future<void> saveSavedLoginSession(SavedLoginSession session) async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.setString(
    savedLoginStorageKey,
    jsonEncode(session.toJson()),
  );
}

Future<void> clearSavedLoginSession() async {
  final preferences = await SharedPreferences.getInstance();
  await preferences.remove(savedLoginStorageKey);
}
