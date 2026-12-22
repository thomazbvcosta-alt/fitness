import 'package:fitness/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('registra água e mantém o total salvo ao reabrir', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    expect(find.text('0 ml'), findsOneWidget);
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
