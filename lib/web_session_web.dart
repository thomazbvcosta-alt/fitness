import 'dart:convert';

import 'package:fitness/web_session.dart';
import 'package:web/web.dart' as web;

export 'package:fitness/web_session.dart';

Future<SavedLoginSession?> loadSavedLoginSession() async {
  try {
    final raw = web.window.localStorage.getItem(savedLoginStorageKey);
    return SavedLoginSession.tryParse(raw);
  } catch (_) {
    return null;
  }
}

Future<void> saveSavedLoginSession(SavedLoginSession session) async {
  try {
    web.window.localStorage.setItem(
      savedLoginStorageKey,
      jsonEncode(session.toJson()),
    );
  } catch (_) {
    // Sem acesso ao localStorage (ex.: navegação privada restrita): segue sem
    // auto-login, mantendo o funcionamento normal do app.
  }
}

Future<void> clearSavedLoginSession() async {
  try {
    web.window.localStorage.removeItem(savedLoginStorageKey);
  } catch (_) {
    // Nada para limpar se o localStorage não estiver disponível.
  }
}
