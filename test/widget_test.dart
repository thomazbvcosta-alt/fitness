import 'dart:async';

import 'package:fitness/account_store.dart';
import 'package:fitness/home_plan.dart';
import 'package:fitness/main.dart';
import 'package:fitness/web_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeGeolocator extends GeolocatorPlatform
    with MockPlatformInterfaceMixin {
  final StreamController<Position> positionController =
      StreamController<Position>.broadcast();
  LocationPermission permission = LocationPermission.whileInUse;
  bool locationServiceEnabled = true;

  @override
  Future<bool> isLocationServiceEnabled() async => locationServiceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Stream<Position> getPositionStream({LocationSettings? locationSettings}) =>
      positionController.stream;

  Future<void> dispose() => positionController.close();
}

Position _testPosition(double latitude, double longitude) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: DateTime.now(),
  accuracy: 5,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

Future<void> _seedSignedInAccount() async {
  final preferences = await SharedPreferences.getInstance();
  final store = LocalAccountStore(preferences);
  await store.createAccount(
    email: 'teste@example.com',
    password: '123456',
    gender: AccountGender.female,
  );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await _seedSignedInAccount();
  });

  testWidgets('exige gênero para criar conta e mostra o gênero no perfil', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Entrar'), findsOneWidget);
    await tester.tap(find.text('Ainda não tem conta? Criar conta'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'nova@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Selecione seu gênero.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('auth-gender-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masculino').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Um passo de cada vez.'), findsOneWidget);
    expect(find.textContaining('nova@example.com'), findsOneWidget);
    expect(find.text('Masculino'), findsOneWidget);
  });

  testWidgets(
    'mantém o login automático ao reabrir depois de criar uma conta',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ainda não tem conta? Criar conta'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('auth-email-field')),
        'reabrir@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('auth-password-field')),
        '123456',
      );
      await tester.tap(find.byKey(const Key('auth-gender-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Feminino').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('auth-submit')));
      await tester.pumpAndSettle();
      expect(find.textContaining('reabrir@example.com'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Entrar'), findsNothing);
      expect(find.textContaining('reabrir@example.com'), findsOneWidget);
    },
  );

  testWidgets('faz login com e-mail e senha e permite sair da conta', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'teste@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'senha-errada',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Um passo de cada vez.'), findsOneWidget);
    expect(find.text('Feminino'), findsOneWidget);
  });

  testWidgets(
    'salva e-mail e perfil no armazenamento local, restaura o login e limpa ao sair',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      final preferences = await SharedPreferences.getInstance();

      final savedRaw = preferences.getString(savedLoginStorageKey);
      expect(savedRaw, isNotNull);
      expect(savedRaw, contains('teste@example.com'));
      expect(savedRaw, contains('"gender":"female"'));

      await tester.tap(find.byKey(const Key('edit-profile')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-age-field')), '31');
      await tester.enterText(
        find.byKey(const Key('profile-height-field')),
        '172',
      );
      await tester.tap(find.text('Salvar perfil'));
      await tester.pumpAndSettle();

      final updatedRaw = preferences.getString(savedLoginStorageKey);
      expect(updatedRaw, contains('"ageYears":31'));
      expect(updatedRaw, contains('"heightCm":172'));

      // Simula abrir o app de novo só com o login salvo no localStorage.
      await preferences.remove('fitness_session_account_v1');
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.text('Um passo de cada vez.'), findsOneWidget);
      expect(find.textContaining('teste@example.com'), findsOneWidget);

      await tester.tap(find.byKey(const Key('sign-out')));
      await tester.pumpAndSettle();
      expect(find.text('Entrar'), findsOneWidget);
      expect(preferences.getString(savedLoginStorageKey), isNull);
    },
  );

  testWidgets(
    'confirma o pagamento do Plano 3 com Sim/Não e valida e-mail e chave de acesso',
    (tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('outdoor-activities-button')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('plan-home-card')));
      await tester.pumpAndSettle();
      expect(find.text('Planos'), findsOneWidget);
      expect(find.text('Plano 3 — Atividades em Casa'), findsOneWidget);
      expect(find.text('R\$ 0,50'), findsOneWidget);
      expect(find.text('por 6 meses'), findsOneWidget);
      expect(find.text('Atividades em casa bloqueadas'), findsOneWidget);
      expect(find.textContaining('Bicicleta Pro'), findsNothing);
      expect(find.text('Plano 4'), findsNothing);

      await tester.tap(find.byKey(const Key('plan-home-action')));
      await tester.pumpAndSettle();
      expect(find.text('Ativar Plano 3'), findsOneWidget);
      expect(find.text('Você realmente quer pagar?'), findsOneWidget);
      expect(find.text('Sim'), findsOneWidget);
      expect(find.text('Não'), findsOneWidget);

      await tester.tap(find.byKey(const Key('plan-payment-no')));
      await tester.pumpAndSettle();
      expect(find.text('Atividades em casa bloqueadas'), findsOneWidget);

      await tester.tap(find.byKey(const Key('plan-home-action')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-payment-yes')));
      await tester.pumpAndSettle();
      expect(find.text('Escolha a forma de pagamento'), findsOneWidget);
      expect(find.byKey(const Key('payment-method-pix')), findsOneWidget);
      expect(find.byKey(const Key('payment-method-debit')), findsOneWidget);
      expect(find.byKey(const Key('payment-method-credit')), findsOneWidget);
      expect(find.text('Pix'), findsOneWidget);
      expect(find.text('Cartão de Débito'), findsOneWidget);
      expect(find.text('Cartão de Crédito'), findsOneWidget);

      await tester.tap(find.byKey(const Key('payment-method-credit')));
      await tester.pumpAndSettle();
      expect(find.text('Pagar com Cartão de Crédito'), findsOneWidget);
      await tester.tap(find.byKey(const Key('plan-payment-back')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('payment-method-debit')));
      await tester.pumpAndSettle();
      expect(find.text('Pagar com Cartão de Débito'), findsOneWidget);
      await tester.tap(find.byKey(const Key('plan-payment-back')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('payment-method-pix')));
      await tester.pumpAndSettle();
      expect(find.text('Pagar com Pix'), findsOneWidget);
      expect(find.byKey(const Key('pix-key-value')), findsOneWidget);
      expect(find.byKey(const Key('pix-code-value')), findsOneWidget);
      expect(find.byKey(const Key('copy-pix-key')), findsOneWidget);
      expect(find.byKey(const Key('copy-pix-code')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('payment-paid-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payment-paid-button')));
      await tester.pumpAndSettle();
      expect(
        find.text('Informe seu e-mail e a chave de acesso'),
        findsOneWidget,
      );
      expect(find.textContaining('Forma de pagamento: Pix'), findsOneWidget);
      expect(find.byKey(const Key('plan-email-field')), findsOneWidget);
      expect(find.byKey(const Key('plan-key-field')), findsOneWidget);

      await tester.tap(find.byKey(const Key('activate-plan-button')));
      await tester.pumpAndSettle();
      expect(find.text('Informe seu e-mail.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('plan-email-field')),
        'email-invalido',
      );
      await tester.tap(find.byKey(const Key('activate-plan-button')));
      await tester.pumpAndSettle();
      expect(find.text('Informe um e-mail válido.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('plan-email-field')),
        'cliente@example.com',
      );
      await tester.tap(find.byKey(const Key('activate-plan-button')));
      await tester.pumpAndSettle();
      expect(find.text('Digite a chave de ativação.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('plan-key-field')), 'ERRADA');
      await tester.tap(find.byKey(const Key('activate-plan-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Chave inválida'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('plan-key-field')),
        homePlanActivationKey,
      );
      await tester.tap(find.byKey(const Key('activate-plan-button')));
      await tester.pumpAndSettle();
      expect(find.text('Atividades em casa liberadas'), findsOneWidget);
      expect(find.text('Desativar plano (teste)'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-activities-button')), findsOneWidget);
      expect(find.byKey(const Key('home-plan-alert-badge')), findsOneWidget);
      expect(
        find.text('Clique aqui para fazer atividades em casa'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('outdoor-activities-button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('plan-home-card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-home-action')));
      await tester.pumpAndSettle();
      expect(find.text('Atividades em casa bloqueadas'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-activities-button')), findsNothing);
      expect(
        find.text('Clique aqui para fazer atividades em casa'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'atividades em casa tem abdominais editáveis, corrida/caminhada e frutas na nutrição',
    (tester) async {
      final fakeGeolocator = _FakeGeolocator();
      final previousGeolocator = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = fakeGeolocator;
      addTearDown(() async {
        GeolocatorPlatform.instance = previousGeolocator;
        await fakeGeolocator.dispose();
      });

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('outdoor-activities-button')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('plan-home-card')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-home-action')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('plan-payment-yes')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payment-method-pix')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('payment-paid-button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('payment-paid-button')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('plan-email-field')),
        'cliente@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('plan-key-field')),
        homePlanActivationKey,
      );
      await tester.tap(find.byKey(const Key('activate-plan-button')));
      await tester.pumpAndSettle();
      expect(find.text('Atividades em casa liberadas'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-activities-button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('home-activities-button')));
      await tester.pumpAndSettle();
      expect(find.text('Atividades em casa'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('abdominal-time'))).data,
        '10 min',
      );

      await tester.tap(find.byKey(const Key('edit-abdominal-time')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('abdominal-minutes-field')),
        '15',
      );
      await tester.tap(find.byKey(const Key('save-abdominal-time')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('abdominal-time'))).data,
        '15 min',
      );

      await tester.ensureVisible(find.byKey(const Key('home-log-walk')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-log-walk')));
      await tester.pumpAndSettle();
      expect(find.text('Caminhada com GPS'), findsOneWidget);
      await tester.tap(find.byKey(const Key('gps-start')));
      await tester.pumpAndSettle();
      for (final lng in [0.0, 0.00225, 0.0045]) {
        fakeGeolocator.positionController.add(_testPosition(0.0, lng));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gps-finish')));
      await tester.pumpAndSettle();
      expect(find.text('Mapa do percurso'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('activity-map-distance')))
            .data,
        '0,50 km',
      );
      await tester.tap(find.byKey(const Key('close-activity-map')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home-tab-nutrition')));
      await tester.pumpAndSettle();
      expect(
        find.text('Escolha as frutas para começar o treino ou a dieta'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('selected-fruits-summary')))
            .data,
        'Nenhuma fruta escolhida ainda.',
      );
      await tester.tap(find.byKey(const Key('fruit-Banana')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('fruit-Morango')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('selected-fruits-summary')))
            .data,
        'Banana, Morango',
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('home-activities-button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home-activities-button')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('abdominal-time'))).data,
        '15 min',
      );
      await tester.tap(find.byKey(const Key('home-tab-nutrition')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('selected-fruits-summary')))
            .data,
        'Banana, Morango',
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('outdoor-activities-button')));
      await tester.pumpAndSettle();
      expect(find.text('Caminhada: 0,5 km • 1 min'), findsOneWidget);
    },
  );

  testWidgets('separa o progresso por conta local e salva o gênero editado', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('add-water-250')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-water-250')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('water-total'))).data,
      '250 ml',
    );

    await tester.tap(find.byKey(const Key('edit-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-gender-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Outro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Outro'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ainda não tem conta? Criar conta'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'outra@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      'abcdef',
    );
    await tester.tap(find.byKey(const Key('auth-gender-field')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Feminino').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('0 ml'), findsOneWidget);
    expect(find.text('Feminino'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('auth-email-field')),
      'teste@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password-field')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('water-total'))).data,
      '250 ml',
    );
    expect(find.text('Outro'), findsOneWidget);
  });

  testWidgets('mostra guia inicial e lembra quando foi dispensado', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding-guide')), findsOneWidget);
    expect(find.text('Comece por aqui'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('dismiss-guide')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dismiss-guide')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding-guide')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding-guide')), findsNothing);
  });

  testWidgets('registra água e mantém o total salvo ao reabrir', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('0 ml'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('add-water-250')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-water-250')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('water-total'))).data,
      '250 ml',
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('water-total'))).data,
      '250 ml',
    );
  });

  testWidgets('define metas diárias de 3 treinos e 500 ml e acompanha o hoje', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('0 de 3 metas concluídas hoje'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('edit-daily-goals')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('edit-daily-goals')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('daily-water-goal-field')),
      '500',
    );
    await tester.enterText(
      find.byKey(const Key('daily-workout-goal-field')),
      '3',
    );
    await tester.enterText(
      find.byKey(const Key('daily-minute-goal-field')),
      '90',
    );
    await tester.tap(find.text('Salvar metas diárias'));
    await tester.pumpAndSettle();

    expect(find.text('0 de 500 ml'), findsOneWidget);
    expect(find.text('0 de 3 treinos'), findsOneWidget);
    expect(find.text('0 de 90 min'), findsOneWidget);
    expect(find.text('Meta: 500 ml'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('add-water-500')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-water-500')));
    await tester.pumpAndSettle();
    expect(find.text('500 de 500 ml'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('log-workout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('log-workout')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('training-minutes-field')),
      '90',
    );
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 3 treinos'), findsOneWidget);
    expect(find.text('90 de 90 min'), findsOneWidget);
    expect(find.text('2 de 3 metas concluídas hoje'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('500 de 500 ml'), findsOneWidget);
    expect(find.text('1 de 3 treinos'), findsOneWidget);
    expect(find.text('90 de 90 min'), findsOneWidget);
  });

  testWidgets(
    'abre atividades ao ar livre, usa GPS, mostra mapa e mantém os dados',
    (tester) async {
      final fakeGeolocator = _FakeGeolocator();
      final previousGeolocator = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = fakeGeolocator;
      addTearDown(() async {
        GeolocatorPlatform.instance = previousGeolocator;
        await fakeGeolocator.dispose();
      });

      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('outdoor-activities-button')));
      await tester.pumpAndSettle();
      expect(find.text('Atividades ao ar livre'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('outdoor-running-capacity')))
            .data,
        '— km',
      );
      expect(
        find.text('Nenhuma atividade ao ar livre registrada ainda.'),
        findsOneWidget,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('outdoor-bike-total'))).data,
        'Bicicleta: 0,0 km • 0 min',
      );

      await tester.tap(find.byKey(const Key('edit-running-capacity')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('running-capacity-field')),
        '5',
      );
      await tester.tap(find.text('Salvar capacidade'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('outdoor-running-capacity')))
            .data,
        '5,0 km',
      );

      await tester.ensureVisible(
        find.byKey(const Key('edit-outdoor-daily-goal')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('edit-outdoor-daily-goal')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('outdoor-daily-goal-field')),
        '3',
      );
      await tester.tap(find.text('Salvar meta'));
      await tester.pumpAndSettle();
      expect(find.text('Hoje: 0,0 de 3,0 km'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('log-run')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('log-run')));
      await tester.pumpAndSettle();
      expect(find.text('Corrida com GPS'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-distance'))).data,
        '0,00',
      );
      await tester.tap(find.byKey(const Key('gps-start')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-status'))).data,
        'Aguardando sinal do GPS...',
      );

      for (final (lat, lng) in [
        (0.0, 0.0),
        (0.0075, 0.0),
        (0.015, 0.0),
        (0.015, 0.0075),
      ]) {
        fakeGeolocator.positionController.add(_testPosition(lat, lng));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-distance'))).data,
        '2,50',
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-accuracy'))).data,
        'Precisão do GPS: ±5 m',
      );

      await tester.tap(find.byKey(const Key('gps-pause')));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-status'))).data,
        'Atividade pausada. Retome ou finalize para salvar.',
      );
      await tester.tap(find.byKey(const Key('gps-resume')));
      await tester.pump();
      fakeGeolocator.positionController.add(_testPosition(0.016, 0.0075));
      await tester.pumpAndSettle();
      // O primeiro ponto após a pausa não soma a distância da pausa.
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-distance'))).data,
        '2,50',
      );
      fakeGeolocator.positionController.add(_testPosition(0.017, 0.0075));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('gps-distance'))).data,
        '2,61',
      );

      await tester.tap(find.byKey(const Key('gps-finish')));
      await tester.pumpAndSettle();
      expect(find.text('Mapa do percurso'), findsOneWidget);
      expect(find.byKey(const Key('activity-route-map')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('activity-map-distance')))
            .data,
        '2,61 km',
      );
      await tester.tap(find.byKey(const Key('close-activity-map')));
      await tester.pumpAndSettle();
      expect(find.text('Hoje: 2,6 de 3,0 km'), findsOneWidget);
      expect(find.text('Corrida: 2,6 km • 1 min'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('log-walk')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('log-walk')));
      await tester.pumpAndSettle();
      expect(find.text('Caminhada com GPS'), findsOneWidget);
      await tester.tap(find.byKey(const Key('gps-start')));
      await tester.pumpAndSettle();
      for (final lng in [0.0, 0.00225, 0.0045]) {
        fakeGeolocator.positionController.add(_testPosition(0.0, lng));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gps-finish')));
      await tester.pumpAndSettle();
      expect(find.text('Mapa do percurso'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('activity-map-distance')))
            .data,
        '0,50 km',
      );
      await tester.tap(find.byKey(const Key('close-activity-map')));
      await tester.pumpAndSettle();
      expect(find.text('Hoje: 3,1 de 3,0 km'), findsOneWidget);
      expect(find.text('Caminhada: 0,5 km • 1 min'), findsOneWidget);
      expect(find.text('Meta diária alcançada. Muito bem!'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('log-bike')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('log-bike')));
      await tester.pumpAndSettle();
      expect(find.text('Bicicleta com GPS'), findsOneWidget);
      await tester.tap(find.byKey(const Key('gps-start')));
      await tester.pumpAndSettle();
      for (final (lat, lng) in [(0.0, 0.0), (0.0, 0.005), (0.005, 0.005)]) {
        fakeGeolocator.positionController.add(_testPosition(lat, lng));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gps-finish')));
      await tester.pumpAndSettle();
      expect(find.text('Mapa do percurso'), findsOneWidget);
      expect(find.text('Bicicleta'), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('activity-map-distance')))
            .data,
        '1,11 km',
      );
      await tester.tap(find.byKey(const Key('close-activity-map')));
      await tester.pumpAndSettle();
      expect(find.text('Hoje: 4,2 de 3,0 km'), findsOneWidget);
      expect(find.text('Bicicleta: 1,1 km • 1 min'), findsOneWidget);
      expect(find.text('Bicicleta • 1,1 km'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('outdoor-activities-button')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const Key('outdoor-running-capacity')))
            .data,
        '5,0 km',
      );
      expect(find.text('Hoje: 4,2 de 3,0 km'), findsOneWidget);
      expect(find.text('Corrida: 2,6 km • 1 min'), findsOneWidget);
      expect(find.text('Caminhada: 0,5 km • 1 min'), findsOneWidget);
      expect(find.text('Bicicleta: 1,1 km • 1 min'), findsOneWidget);

      await tester.ensureVisible(find.text('Corrida • 2,6 km'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Corrida • 2,6 km'));
      await tester.pumpAndSettle();
      expect(find.text('Mapa do percurso'), findsOneWidget);
      expect(find.byKey(const Key('activity-route-map')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('activity-map-distance')))
            .data,
        '2,61 km',
      );
      await tester.tap(find.byKey(const Key('close-activity-map')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Bicicleta • 1,1 km'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bicicleta • 1,1 km'));
      await tester.pumpAndSettle();
      expect(find.text('Mapa do percurso'), findsOneWidget);
      expect(find.text('Bicicleta'), findsOneWidget);
      expect(find.byKey(const Key('activity-route-map')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('activity-map-distance')))
            .data,
        '1,11 km',
      );
    },
  );

  testWidgets('mostra quantos kg foram perdidos em atividades ao ar livre', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    for (final weight in ['82', '80']) {
      await tester.ensureVisible(find.byKey(const Key('log-weight')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('log-weight')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('weight-field')), weight);
      await tester.tap(find.text('Salvar peso'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('outdoor-activities-button')));
    await tester.pumpAndSettle();
    expect(find.text('Você perdeu'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('outdoor-weight-lost'))).data,
      '2,0 kg',
    );
  });

  testWidgets('permite alterar a meta diária de água', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('edit-water-goal')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('water-goal-field')), '2500');
    await tester.tap(find.text('Salvar meta'));
    await tester.pumpAndSettle();

    expect(find.text('Meta: 2500 ml'), findsOneWidget);
  });

  testWidgets('mostra o peso atual e a diferença desde a primeira pesagem', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('log-weight')));
    await tester.tap(find.byKey(const Key('log-weight')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weight-field')), '82');
    await tester.tap(find.text('Salvar peso'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('log-weight')));
    await tester.tap(find.byKey(const Key('log-weight')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weight-field')), '80');
    await tester.tap(find.text('Salvar peso'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const Key('current-weight'))).data,
      '80,0 kg',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('weight-change'))).data,
      '2,0 kg',
    );
    expect(
      find.textContaining('Estimativa média pelo peso: 2800 ml/dia'),
      findsOneWidget,
    );
  });

  testWidgets('salva idade e altura do perfil entre aberturas', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('edit-profile')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-age-field')), '29');
    await tester.enterText(
      find.byKey(const Key('profile-height-field')),
      '175',
    );
    await tester.tap(find.text('Salvar perfil'));
    await tester.pumpAndSettle();

    expect(find.text('29 anos'), findsOneWidget);
    expect(find.text('175 cm'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('29 anos'), findsOneWidget);
    expect(find.text('175 cm'), findsOneWidget);
  });

  testWidgets('registra treinos e permite consultar as metas da semana', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('log-workout')));
    await tester.tap(find.byKey(const Key('log-workout')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('training-minutes-field')),
      '45',
    );
    await tester.tap(find.text('Salvar treino'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 1 treino'), findsOneWidget);
    expect(find.text('45 / 30 min'), findsOneWidget);

    final trainingWeekOption = find.descendant(
      of: find.byKey(const Key('training-period-selector')),
      matching: find.text('Semana'),
    );
    await tester.ensureVisible(trainingWeekOption);
    await tester.tap(trainingWeekOption);
    await tester.pumpAndSettle();
    expect(find.text('1 / 3 treinos'), findsOneWidget);
    expect(find.text('45 / 150 min'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('edit-training-goal')));
    await tester.tap(find.byKey(const Key('edit-training-goal')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('training-session-goal-field')),
      '4',
    );
    await tester.enterText(
      find.byKey(const Key('training-minute-goal-field')),
      '200',
    );
    await tester.tap(find.text('Salvar metas'));
    await tester.pumpAndSettle();

    expect(find.text('1 / 4 treinos'), findsOneWidget);
    expect(find.text('45 / 200 min'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    final savedTrainingWeekOption = find.descendant(
      of: find.byKey(const Key('training-period-selector')),
      matching: find.text('Semana'),
    );
    await tester.ensureVisible(savedTrainingWeekOption);
    await tester.tap(savedTrainingWeekOption);
    await tester.pumpAndSettle();
    expect(find.text('1 / 4 treinos'), findsOneWidget);
    expect(find.text('45 / 200 min'), findsOneWidget);
  });

  testWidgets('alterna a planilha entre dias, semanas e meses', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const Key('history-period-selector')),
    );

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('history-period-selector')),
        matching: find.text('Semanas'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Esta semana'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('history-period-selector')),
        matching: find.text('Meses'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Este mês'), findsOneWidget);
  });

  testWidgets('configura, inicia, pausa e zera o cronômetro', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('timer-minutes-field')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('timer-minutes-field')), '5');
    await tester.ensureVisible(find.byKey(const Key('timer-start-pause')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('timer-start-pause')));
    await tester.pump();

    expect(
      tester.widget<Text>(find.byKey(const Key('timer-display'))).data,
      '05:00',
    );
    expect(find.text('Pausar'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('timer-start-pause')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('timer-start-pause')));
    await tester.pump();
    expect(find.text('Iniciar'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('timer-reset')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('timer-reset')));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('timer-display'))).data,
      '05:00',
    );
  });

  testWidgets('restaura o cronômetro ativo ao abrir o app novamente', (
    tester,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      'workout_timer_end_time',
      DateTime.now().add(const Duration(minutes: 2)).toIso8601String(),
    );
    await preferences.setInt('workout_timer_duration_ms', 120000);

    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('Pausar'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('timer-display'))).data,
      isNot('30:00'),
    );
  });

  testWidgets('ao zerar, avisa com os dados de treino e do perfil', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('edit-profile')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-age-field')), '29');
    await tester.enterText(
      find.byKey(const Key('profile-height-field')),
      '175',
    );
    await tester.tap(find.text('Salvar perfil'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('log-weight')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('log-weight')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('weight-field')), '80');
    await tester.tap(find.text('Salvar peso'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('add-water-250')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-water-250')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('timer-minutes-field')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('timer-minutes-field')),
      '00:01',
    );
    await tester.ensureVisible(find.byKey(const Key('timer-start-pause')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('timer-start-pause')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Hora de treinar!'), findsOneWidget);
    expect(find.text('Tempo de treino: 00:01'), findsOneWidget);
    expect(find.text('Meta de água hoje: 2800 ml'), findsOneWidget);
    expect(find.text('Já consumidos hoje: 250 ml'), findsOneWidget);
    expect(find.text('Peso: 80,0 kg'), findsOneWidget);
    expect(find.text('Idade: 29 anos'), findsOneWidget);
    expect(find.text('Altura: 175 cm'), findsOneWidget);
  });
}
