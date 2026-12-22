import 'package:fitness/account_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('cria conta, restaura sessão e não guarda a senha em texto puro', () async {
    final preferences = await SharedPreferences.getInstance();
    final store = LocalAccountStore(preferences);

    final account = await store.createAccount(
      email: 'Pessoa@Example.com',
      password: 'segredo123',
      gender: AccountGender.other,
    );

    expect(account.email, 'pessoa@example.com');
    expect(account.gender, AccountGender.other);
    expect(store.currentAccount()?.id, account.id);
    for (final key in preferences.getKeys()) {
      final value = preferences.get(key);
      expect(value.toString(), isNot(contains('segredo123')));
    }

    await store.signOut();
    expect(store.currentAccount(), isNull);
  });

  test('rejeita e-mail repetido e senha incorreta', () async {
    final preferences = await SharedPreferences.getInstance();
    final store = LocalAccountStore(preferences);

    await store.createAccount(
      email: 'pessoa@example.com',
      password: 'segredo123',
      gender: AccountGender.female,
    );
    await store.signOut();

    await expectLater(
      store.createAccount(
        email: 'PESSOA@example.com',
        password: 'outra123',
        gender: AccountGender.male,
      ),
      throwsA(isA<LocalAccountException>()),
    );
    await expectLater(
      store.signIn(email: 'pessoa@example.com', password: 'errada'),
      throwsA(isA<LocalAccountException>()),
    );

    final signedIn = await store.signIn(
      email: 'pessoa@example.com',
      password: 'segredo123',
    );
    expect(signedIn.gender, AccountGender.female);
  });

  test('atualiza o gênero da conta', () async {
    final preferences = await SharedPreferences.getInstance();
    final store = LocalAccountStore(preferences);

    final account = await store.createAccount(
      email: 'pessoa@example.com',
      password: 'segredo123',
      gender: AccountGender.male,
    );
    final updated = await store.updateGender(account.id, AccountGender.female);

    expect(updated.gender, AccountGender.female);
    expect(store.currentAccount()?.gender, AccountGender.female);
  });

  test('avisa quando os dados de contas estão corrompidos', () async {
    SharedPreferences.setMockInitialValues({
      'fitness_accounts_v1': '{invalido',
      'fitness_session_account_v1': 'sessao',
    });
    final preferences = await SharedPreferences.getInstance();
    final store = LocalAccountStore(preferences);

    expect(
      () => store.currentAccount(),
      throwsA(isA<LocalAccountException>()),
    );
    await expectLater(
      store.signIn(email: 'pessoa@example.com', password: 'segredo123'),
      throwsA(isA<LocalAccountException>()),
    );
  });
}
