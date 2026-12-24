import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AccountGender {
  male('male', 'Masculino'),
  female('female', 'Feminino'),
  other('other', 'Outro');

  const AccountGender(this.value, this.label);

  final String value;
  final String label;

  static AccountGender? fromValue(Object? value) {
    for (final gender in AccountGender.values) {
      if (gender.value == value) return gender;
    }
    return null;
  }
}

class LocalAccount {
  const LocalAccount({
    required this.id,
    required this.email,
    required this.gender,
  });

  final String id;
  final String email;
  final AccountGender gender;
}

class LocalAccountException implements Exception {
  const LocalAccountException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Contas salvas somente neste aparelho, usadas quando o Supabase não está
/// configurado. As senhas são guardadas como hash SHA-256 com sal.
class LocalAccountStore {
  LocalAccountStore(this._preferences);

  static const _accountsKey = 'fitness_accounts_v1';
  static const _sessionKey = 'fitness_session_account_v1';
  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  final SharedPreferences _preferences;

  Future<LocalAccount> createAccount({
    required String email,
    required String password,
    required AccountGender gender,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!isValidEmail(normalizedEmail)) {
      throw const LocalAccountException('Informe um e-mail válido.');
    }
    if (password.length < 6) {
      throw const LocalAccountException(
        'A senha deve ter pelo menos 6 caracteres.',
      );
    }

    final accounts = _loadAccounts();
    if (accounts.any((account) => account.email == normalizedEmail)) {
      throw const LocalAccountException(
        'Já existe uma conta com este e-mail neste aparelho.',
      );
    }

    final salt = _randomHex(16);
    final stored = _StoredAccount(
      id: _randomHex(16),
      email: normalizedEmail,
      salt: salt,
      passwordHash: _hashPassword(password, salt),
      gender: gender,
    );
    accounts.add(stored);
    await _saveAccounts(accounts);
    await _saveSession(stored.id);
    return stored.toAccount();
  }

  Future<LocalAccount> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final accounts = _loadAccounts();
    for (final account in accounts) {
      if (account.email == normalizedEmail) {
        if (account.passwordHash == _hashPassword(password, account.salt)) {
          await _saveSession(account.id);
          return account.toAccount();
        }
        break;
      }
    }
    throw const LocalAccountException('E-mail ou senha incorretos.');
  }

  LocalAccount? currentAccount() {
    final sessionId = _preferences.getString(_sessionKey);
    if (sessionId == null) return null;
    for (final account in _loadAccounts()) {
      if (account.id == sessionId) return account.toAccount();
    }
    return null;
  }

  /// Restaura a sessão salva a partir do id guardado no localStorage.
  Future<LocalAccount?> restoreAccountById(String id) async {
    for (final account in _loadAccounts()) {
      if (account.id == id) {
        await _saveSession(account.id);
        return account.toAccount();
      }
    }
    return null;
  }

  /// Restaura a sessão salva a partir do e-mail guardado no localStorage.
  Future<LocalAccount?> restoreAccountByEmail(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    for (final account in _loadAccounts()) {
      if (account.email == normalizedEmail) {
        await _saveSession(account.id);
        return account.toAccount();
      }
    }
    return null;
  }

  Future<void> signOut() async {
    await _preferences.remove(_sessionKey);
  }

  Future<LocalAccount> updateGender(
    String accountId,
    AccountGender gender,
  ) async {
    final accounts = _loadAccounts();
    final index = accounts.indexWhere((account) => account.id == accountId);
    if (index < 0) {
      throw const LocalAccountException('Conta não encontrada neste aparelho.');
    }
    final updated = accounts[index].copyWith(gender: gender);
    accounts[index] = updated;
    await _saveAccounts(accounts);
    return updated.toAccount();
  }

  static bool isValidEmail(String email) =>
      _emailPattern.hasMatch(email.trim().toLowerCase());

  List<_StoredAccount> _loadAccounts() {
    final raw = _preferences.getString(_accountsKey);
    if (raw == null) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Lista de contas inválida.');
      }
      final accounts = <_StoredAccount>[];
      for (final item in decoded) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Conta inválida.');
        }
        accounts.add(_StoredAccount.fromJson(item));
      }
      return accounts;
    } on FormatException {
      throw const LocalAccountException(
        'Não foi possível ler as contas salvas neste aparelho.',
      );
    }
  }

  Future<void> _saveAccounts(List<_StoredAccount> accounts) async {
    final saved = await _preferences.setString(
      _accountsKey,
      jsonEncode(accounts.map((account) => account.toJson()).toList()),
    );
    if (!saved) {
      throw const LocalAccountException(
        'Não foi possível salvar a conta neste aparelho.',
      );
    }
  }

  Future<void> _saveSession(String accountId) async {
    final saved = await _preferences.setString(_sessionKey, accountId);
    if (!saved) {
      throw const LocalAccountException(
        'Não foi possível iniciar a sessão neste aparelho.',
      );
    }
  }

  static String _hashPassword(String password, String salt) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  static String _randomHex(int bytes) {
    final random = Random.secure();
    return List.generate(
      bytes,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

class _StoredAccount {
  const _StoredAccount({
    required this.id,
    required this.email,
    required this.salt,
    required this.passwordHash,
    required this.gender,
  });

  final String id;
  final String email;
  final String salt;
  final String passwordHash;
  final AccountGender gender;

  factory _StoredAccount.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final email = json['email'];
    final salt = json['salt'];
    final passwordHash = json['passwordHash'];
    final gender = AccountGender.fromValue(json['gender']);
    if (id is! String ||
        email is! String ||
        salt is! String ||
        passwordHash is! String ||
        gender == null) {
      throw const FormatException('Conta inválida.');
    }
    return _StoredAccount(
      id: id,
      email: email,
      salt: salt,
      passwordHash: passwordHash,
      gender: gender,
    );
  }

  _StoredAccount copyWith({AccountGender? gender}) => _StoredAccount(
    id: id,
    email: email,
    salt: salt,
    passwordHash: passwordHash,
    gender: gender ?? this.gender,
  );

  LocalAccount toAccount() =>
      LocalAccount(id: id, email: email, gender: gender);

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'email': email,
    'salt': salt,
    'passwordHash': passwordHash,
    'gender': gender.value,
  };
}
