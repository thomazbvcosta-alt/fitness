import 'dart:async';
import 'dart:convert';

import 'package:fitness/platform_alert.dart' as platform_alert;
import 'package:fitness/workout_alarm_service.dart';
import 'package:flutter/services.dart'
    show Clipboard, ClipboardData, MissingPluginException, PlatformException;
import 'package:http/http.dart' show ClientException;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final hasUrl = _supabaseUrl.isNotEmpty;
  final hasKey = _supabasePublishableKey.isNotEmpty;
  if (hasUrl != hasKey) {
    runApp(const MyApp(configurationError: true));
    return;
  }
  if (hasUrl) {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabasePublishableKey,
    );
  }
  runApp(MyApp(supabaseClient: hasUrl ? Supabase.instance.client : null));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.supabaseClient,
    this.configurationError = false,
  });

  final SupabaseClient? supabaseClient;
  final bool configurationError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meu progresso',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF177A5B),
          surface: const Color(0xFFF7F8F4),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8F4),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F8F4),
          foregroundColor: Color(0xFF19352B),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE8ECE7)),
          ),
        ),
      ),
      home: _OnlineGate(
        supabaseClient: supabaseClient,
        configurationError: configurationError,
      ),
    );
  }
}

class _OnlineGate extends StatelessWidget {
  const _OnlineGate({
    required this.supabaseClient,
    required this.configurationError,
  });

  final SupabaseClient? supabaseClient;
  final bool configurationError;

  @override
  Widget build(BuildContext context) {
    if (configurationError) {
      return const _SetupMessage(
        title: 'Configuração incompleta',
        message: 'Informe SUPABASE_URL e SUPABASE_PUBLISHABLE_KEY para ativar a sincronização.',
      );
    }
    if (supabaseClient == null) return const ProgressPage();

    return StreamBuilder<AuthState>(
      stream: supabaseClient!.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _SetupMessage(
            title: 'Erro de autenticação',
            message: snapshot.error.toString(),
          );
        }
        final user = supabaseClient!.auth.currentUser;
        if (user == null) return _AuthPage(supabaseClient: supabaseClient!);
        return ProgressPage(
          key: ValueKey(user.id),
          supabaseClient: supabaseClient,
          userId: user.id,
        );
      },
    );
  }
}

class _AuthPage extends StatefulWidget {
  const _AuthPage({required this.supabaseClient});

  final SupabaseClient supabaseClient;

  @override
  State<_AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<_AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _createAccount = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _infoMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Informe seu e-mail e sua senha.';
        _infoMessage = null;
      });
      return;
    }
    if (_createAccount && password.length < 6) {
      setState(() {
        _errorMessage = 'A senha deve ter pelo menos 6 caracteres.';
        _infoMessage = null;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _infoMessage = null;
    });
    try {
      if (_createAccount) {
        final response = await widget.supabaseClient.auth.signUp(
          email: email,
          password: password,
        );
        if (response.session == null && mounted) {
          setState(() {
            _infoMessage =
                'Conta criada. Confira seu e-mail para confirmar o cadastro.';
          });
        }
      } else {
        await widget.supabaseClient.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
    } on AuthException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on ClientException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _createAccount ? 'Criar conta' : 'Entrar';
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _IconBadge(
                      icon: Icons.cloud_sync_rounded,
                      color: Color(0xFF177A5B),
                      background: Color(0xFFE8F4EF),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Seu progresso, em todos os aparelhos.',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Entre ou crie uma conta para sincronizar seus dados '
                      'com segurança.',
                      style: TextStyle(color: Color(0xFF718078)),
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      key: const Key('auth-email-field'),
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('auth-password-field'),
                      controller: _passwordController,
                      obscureText: true,
                      autofillHints: [
                        _createAccount
                            ? AutofillHints.newPassword
                            : AutofillHints.password,
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Senha',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _submit(),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    if (_infoMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _infoMessage!,
                        style: const TextStyle(color: Color(0xFF177A5B)),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      key: const Key('auth-submit'),
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(title),
                    ),
                    TextButton(
                      onPressed: _isLoading
                          ? null
                          : () => setState(() {
                              _createAccount = !_createAccount;
                              _errorMessage = null;
                              _infoMessage = null;
                            }),
                      child: Text(
                        _createAccount
                            ? 'Já tem uma conta? Entrar'
                            : 'Ainda não tem conta? Criar conta',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SetupMessage extends StatelessWidget {
  const _SetupMessage({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 44),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(message, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, this.supabaseClient, this.userId});

  final SupabaseClient? supabaseClient;
  final String? userId;

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  static const _storageKey = 'fitness_progress_v1';

  late Future<void> _loadFuture;
  Future<void> _saveQueue = Future<void>.value();
  SharedPreferences? _preferences;
  int _defaultWaterGoalMl = 2000;
  int? _waterGoalOverrideMl;
  int? _ageYears;
  int? _heightCm;
  final Map<String, int> _waterByDay = {};
  final List<WeightEntry> _weights = [];
  final List<TrainingEntry> _trainings = [];
  Map<String, TrainingGoal> _trainingGoals = _defaultTrainingGoals();
  _HistoryPeriod _trainingPeriod = _HistoryPeriod.day;
  _HistoryPeriod _historyPeriod = _HistoryPeriod.day;

  String get _localStorageKey =>
      widget.userId == null ? _storageKey : '${_storageKey}_${widget.userId}';

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadData();
  }

  Future<void> _loadData() async {
    final preferences = await SharedPreferences.getInstance();
    String? savedData;
    final client = widget.supabaseClient;
    if (client == null) {
      savedData = preferences.getString(_storageKey);
    } else {
      final userId = widget.userId;
      if (userId == null) {
        throw StateError('A conta online não foi identificada.');
      }
      final remoteRow = await client
          .from('fitness_progress')
          .select('data')
          .eq('user_id', userId)
          .maybeSingle();

      if (remoteRow != null) {
        final remoteData = remoteRow['data'];
        if (remoteData is! Map<String, dynamic>) {
          throw const FormatException(
            'Os dados de progresso da nuvem estão inválidos.',
          );
        }
        savedData = jsonEncode(remoteData);
        final cached = await preferences.setString(_localStorageKey, savedData);
        if (!cached) {
          throw StateError('Não foi possível atualizar o cache local.');
        }
      } else {
        savedData = preferences.getString(_localStorageKey);
        if (savedData != null) {
          await _uploadProgressJson(savedData);
        } else {
          final legacyData = preferences.getString(_storageKey);
          if (legacyData != null && await _confirmLegacyImport()) {
            await _uploadProgressJson(legacyData);
            savedData = legacyData;
            final cached = await preferences.setString(
              _localStorageKey,
              legacyData,
            );
            if (!cached) {
              throw StateError('Não foi possível salvar a cópia local.');
            }
          }
        }
      }
    }
    var savedGoal = 2000;
    int? savedGoalOverride;
    int? savedAge;
    int? savedHeight;
    final savedWater = <String, int>{};
    final savedWeights = <WeightEntry>[];
    final savedTrainings = <TrainingEntry>[];
    final savedTrainingGoals = _defaultTrainingGoals();

    if (savedData != null) {
      final decoded = jsonDecode(savedData);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Os dados de progresso estão inválidos.');
      }

      final goal = decoded['dailyWaterGoalMl'];
      if (goal is! int || goal <= 0) {
        throw const FormatException('A meta diária de água está inválida.');
      }
      savedGoal = goal;

      final water = decoded['waterByDay'];
      if (water is! Map<String, dynamic>) {
        throw const FormatException('O histórico de água está inválido.');
      }
      for (final entry in water.entries) {
        if (entry.value is! int || (entry.value as int) < 0) {
          throw const FormatException('Um registro de água está inválido.');
        }
        savedWater[entry.key] = entry.value as int;
      }

      final weights = decoded['weights'];
      if (weights is! List<dynamic>) {
        throw const FormatException('O histórico de peso está inválido.');
      }
      for (final item in weights) {
        if (item is! Map<String, dynamic> ||
            item['date'] is! String ||
            item['kg'] is! num ||
            (item['kg'] as num) <= 0) {
          throw const FormatException('Um registro de peso está inválido.');
        }
        savedWeights.add(
          WeightEntry(
            date: DateTime.parse(item['date'] as String),
            kg: (item['kg'] as num).toDouble(),
          ),
        );
      }

      if (decoded.containsKey('waterGoalOverrideMl')) {
        final goalOverride = decoded['waterGoalOverrideMl'];
        if (goalOverride != null &&
            (goalOverride is! int || goalOverride <= 0)) {
          throw const FormatException(
            'A meta personalizada de água está inválida.',
          );
        }
        savedGoalOverride = goalOverride as int?;
      } else if (savedWeights.isEmpty) {
        savedGoalOverride = savedGoal;
      }

      final age = decoded['ageYears'];
      if (age != null && (age is! int || age < 1 || age > 120)) {
        throw const FormatException('A idade do perfil está inválida.');
      }
      savedAge = age as int?;

      final height = decoded['heightCm'];
      if (height != null && (height is! int || height < 50 || height > 250)) {
        throw const FormatException('A altura do perfil está inválida.');
      }
      savedHeight = height as int?;

      final trainings = decoded['trainings'];
      if (trainings != null) {
        if (trainings is! List<dynamic>) {
          throw const FormatException('O histórico de treinos está inválido.');
        }
        for (final item in trainings) {
          if (item is! Map<String, dynamic> ||
              item['date'] is! String ||
              item['minutes'] is! int ||
              (item['minutes'] as int) <= 0) {
            throw const FormatException('Um registro de treino está inválido.');
          }
          savedTrainings.add(
            TrainingEntry(
              date: DateTime.parse(item['date'] as String),
              minutes: item['minutes'] as int,
            ),
          );
        }
      }

      final goals = decoded['trainingGoals'];
      if (goals != null) {
        if (goals is! Map<String, dynamic>) {
          throw const FormatException('As metas de treino estão inválidas.');
        }
        for (final period in _HistoryPeriod.values) {
          final goal = goals[period.name];
          if (goal == null) continue;
          if (goal is! Map<String, dynamic> ||
              goal['sessions'] is! int ||
              (goal['sessions'] as int) <= 0 ||
              goal['minutes'] is! int ||
              (goal['minutes'] as int) <= 0) {
            throw const FormatException('Uma meta de treino está inválida.');
          }
          savedTrainingGoals[period.name] = TrainingGoal(
            sessions: goal['sessions'] as int,
            minutes: goal['minutes'] as int,
          );
        }
      }
    }

    savedWeights.sort((a, b) => a.date.compareTo(b.date));
    savedTrainings.sort((a, b) => a.date.compareTo(b.date));
    _preferences = preferences;
    _defaultWaterGoalMl = savedGoal;
    _waterGoalOverrideMl = savedGoalOverride;
    _ageYears = savedAge;
    _heightCm = savedHeight;
    _waterByDay
      ..clear()
      ..addAll(savedWater);
    _weights
      ..clear()
      ..addAll(savedWeights);
    _trainings
      ..clear()
      ..addAll(savedTrainings);
    _trainingGoals = savedTrainingGoals;
  }

  Future<void> _uploadProgressJson(String serializedData) async {
    final data = jsonDecode(serializedData);
    if (data is! Map<String, dynamic>) {
      throw const FormatException(
        'Os dados locais não podem ser importados para a nuvem.',
      );
    }
    await widget.supabaseClient!.from('fitness_progress').upsert({
      'user_id': widget.userId!,
      'data': data,
    });
  }

  Future<bool> _confirmLegacyImport() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Importar progresso deste aparelho?'),
            content: const Text(
              'Encontramos dados salvos localmente. Quer copiá-los para esta '
              'conta online? Eles só serão enviados se você confirmar.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Agora não'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Importar dados'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _saveData() {
    final data = <String, Object?>{
      'dailyWaterGoalMl': _dailyWaterGoalMl,
      'waterGoalOverrideMl': _waterGoalOverrideMl,
      'ageYears': _ageYears,
      'heightCm': _heightCm,
      'waterByDay': _waterByDay,
      'weights': _weights
          .map(
            (entry) => <String, Object>{
              'date': entry.date.toIso8601String(),
              'kg': entry.kg,
            },
          )
          .toList(),
      'trainings': _trainings
          .map(
            (entry) => <String, Object>{
              'date': entry.date.toIso8601String(),
              'minutes': entry.minutes,
            },
          )
          .toList(),
      'trainingGoals': _trainingGoals.map(
        (period, goal) => MapEntry(period, <String, int>{
          'sessions': goal.sessions,
          'minutes': goal.minutes,
        }),
      ),
    };
    final serializedData = jsonEncode(data);
    final save = _saveQueue.then((_) => _persistData(serializedData));
    _saveQueue = save.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Falha ao salvar o progresso: $error')),
        );
      },
    );
    return _saveQueue;
  }

  Future<void> _persistData(String serializedData) async {
    final saved = await _preferences!.setString(
      _localStorageKey,
      serializedData,
    );
    if (!saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar seus dados.')),
      );
      return;
    }
    final client = widget.supabaseClient;
    if (client != null) {
      final data = jsonDecode(serializedData) as Map<String, dynamic>;
      try {
        await client.from('fitness_progress').upsert({
          'user_id': widget.userId!,
          'data': data,
        });
      } on PostgrestException catch (error) {
        _showSyncError(error.message);
      } on AuthException catch (error) {
        _showSyncError(error.message);
      } on ClientException catch (error) {
        _showSyncError(error.message);
      }
    }
  }

  void _showSyncError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Salvo neste aparelho, mas não sincronizado: $message'),
      ),
    );
  }

  String get _todayKey => _dateKey(DateTime.now());

  int get _waterToday => _waterByDay[_todayKey] ?? 0;

  double? get _currentWeight => _weights.isEmpty ? null : _weights.last.kg;

  int get _dailyWaterGoalMl =>
      _waterGoalOverrideMl ??
      (_currentWeight == null
          ? _defaultWaterGoalMl
          : (_currentWeight! * 35).round());

  int? get _recommendedWaterGoalMl =>
      _currentWeight == null ? null : (_currentWeight! * 35).round();

  double? get _weightChange {
    if (_weights.length < 2) return null;
    return _weights.first.kg - _weights.last.kg;
  }

  void _addWater(int milliliters) {
    setState(() {
      _waterByDay[_todayKey] = _waterToday + milliliters;
    });
    _saveData();
  }

  void _recordWeight(double kilograms) {
    setState(() {
      _weights.add(WeightEntry(date: DateTime.now(), kg: kilograms));
      _weights.sort((a, b) => a.date.compareTo(b.date));
    });
    _saveData();
  }

  void _recordTraining(int minutes) {
    setState(() {
      _trainings.add(TrainingEntry(date: DateTime.now(), minutes: minutes));
    });
    _saveData();
  }

  Future<void> _editWaterGoal() async {
    final goal = await showDialog<int>(
      context: context,
      builder: (_) => _WaterGoalDialog(initialGoal: _dailyWaterGoalMl),
    );

    if (goal != null) {
      setState(() => _waterGoalOverrideMl = goal);
      _saveData();
    }
  }

  Future<void> _showWeightDialog() async {
    final weight = await showDialog<double>(
      context: context,
      builder: (_) => _WeightDialog(initialWeight: _currentWeight),
    );

    if (weight != null) _recordWeight(weight);
  }

  Future<void> _editProfile() async {
    final profile = await showDialog<ProfileDetails>(
      context: context,
      builder: (_) =>
          _ProfileDialog(initialAge: _ageYears, initialHeight: _heightCm),
    );
    if (profile == null) return;
    setState(() {
      _ageYears = profile.ageYears;
      _heightCm = profile.heightCm;
    });
    _saveData();
  }

  Future<void> _showTrainingDialog() async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => const _TrainingDialog(),
    );

    if (minutes != null) _recordTraining(minutes);
  }

  Future<void> _editTrainingGoal() async {
    final period = _trainingPeriod;
    final goal = await showDialog<TrainingGoal>(
      context: context,
      builder: (_) => _TrainingGoalDialog(
        period: period,
        initialGoal: _trainingGoals[period.name]!,
      ),
    );

    if (goal != null) {
      setState(() => _trainingGoals[period.name] = goal);
      _saveData();
    }
  }

  Future<void> _copyHistoryCsv() async {
    final rows = _buildHistoryRows(DateTime.now());
    final csv = StringBuffer(
      'Período;Água (ml);Treinos (sessões);Treino (min);Peso atual (kg);Variação do peso (kg)\n',
    );
    for (final row in rows) {
      csv
        ..write(_csvCell(row.label))
        ..write(';${row.waterMl};${row.sessions};${row.minutes};')
        ..write(row.weightKg == null ? '' : _formatWeight(row.weightKg!))
        ..write(';')
        ..writeln(
          row.weightChangeKg == null ? '' : _formatWeight(row.weightChangeKg!),
        );
    }
    await Clipboard.setData(ClipboardData(text: csv.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('CSV copiado. Cole em uma planilha para abrir os dados.'),
      ),
    );
  }

  _PeriodRange _rangeFor(_HistoryPeriod period, DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    switch (period) {
      case _HistoryPeriod.day:
        return _PeriodRange(day, day.add(const Duration(days: 1)));
      case _HistoryPeriod.week:
        final monday = day.subtract(Duration(days: day.weekday - 1));
        return _PeriodRange(monday, monday.add(const Duration(days: 7)));
      case _HistoryPeriod.month:
        final firstOfMonth = DateTime(date.year, date.month);
        return _PeriodRange(firstOfMonth, DateTime(date.year, date.month + 1));
    }
  }

  (int, int) _trainingTotals(_PeriodRange range) {
    final entries = _trainings
        .where(
          (entry) =>
              !entry.date.isBefore(range.start) &&
              entry.date.isBefore(range.end),
        )
        .toList();
    return (
      entries.length,
      entries.fold<int>(0, (total, entry) => total + entry.minutes),
    );
  }

  List<_HistoryRow> _buildHistoryRows(DateTime today) {
    final now = DateTime(today.year, today.month, today.day);
    return switch (_historyPeriod) {
      _HistoryPeriod.day => List<_HistoryRow>.generate(7, (index) {
        final date = now.subtract(Duration(days: index));
        final range = _PeriodRange(date, date.add(const Duration(days: 1)));
        return _buildHistoryRow(range, index == 0 ? 'Hoje' : _shortDate(date));
      }),
      _HistoryPeriod.week => List<_HistoryRow>.generate(8, (index) {
        final currentWeek = _rangeFor(_HistoryPeriod.week, now);
        final start = currentWeek.start.subtract(Duration(days: 7 * index));
        final range = _PeriodRange(start, start.add(const Duration(days: 7)));
        final label = index == 0
            ? 'Esta semana'
            : '${_shortDate(start)}–${_shortDate(range.end.subtract(const Duration(days: 1)))}';
        return _buildHistoryRow(range, label);
      }),
      _HistoryPeriod.month => List<_HistoryRow>.generate(6, (index) {
        final start = DateTime(now.year, now.month - index);
        final range = _PeriodRange(
          start,
          DateTime(start.year, start.month + 1),
        );
        final label = index == 0
            ? 'Este mês'
            : '${_monthName(start.month)} ${start.year}';
        return _buildHistoryRow(range, label);
      }),
    };
  }

  _HistoryRow _buildHistoryRow(_PeriodRange range, String label) {
    var waterMl = 0;
    for (
      var day = range.start;
      day.isBefore(range.end);
      day = day.add(const Duration(days: 1))
    ) {
      waterMl += _waterByDay[_dateKey(day)] ?? 0;
    }

    final weights = _weights
        .where(
          (entry) =>
              !entry.date.isBefore(range.start) &&
              entry.date.isBefore(range.end),
        )
        .toList();
    final (sessions, minutes) = _trainingTotals(range);
    return _HistoryRow(
      label: label,
      waterMl: waterMl,
      sessions: sessions,
      minutes: minutes,
      weightKg: weights.isEmpty ? null : weights.last.kg,
      weightChangeKg: weights.length < 2
          ? null
          : weights.first.kg - weights.last.kg,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Meu progresso',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            key: const Key('edit-water-goal'),
            tooltip: 'Editar meta diária de água',
            onPressed: _editWaterGoal,
            icon: const Icon(Icons.tune_rounded),
          ),
          IconButton(
            key: const Key('edit-profile'),
            tooltip: 'Editar idade e altura',
            onPressed: _editProfile,
            icon: const Icon(Icons.account_circle_outlined),
          ),
          if (widget.supabaseClient != null)
            IconButton(
              key: const Key('sign-out'),
              tooltip: 'Sair da conta',
              onPressed: () => widget.supabaseClient!.auth.signOut(),
              icon: const Icon(Icons.logout_rounded),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<void>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _LoadError(
              message: snapshot.error.toString(),
              onRetry: () => setState(() => _loadFuture = _loadData()),
            );
          }
          return _buildDashboard(context);
        },
      ),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    final today = DateTime.now();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'SEU DIA, SEU RITMO',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: const Color(0xFF608072),
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Um passo de cada vez.',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: const Color(0xFF19352B),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Hoje, ${today.day} de ${_monthName(today.month)}',
            style: const TextStyle(color: Color(0xFF718078)),
          ),
          const SizedBox(height: 12),
          if (widget.supabaseClient == null)
            const _ModeNotice(
              icon: Icons.phone_android_rounded,
              message:
                  'Modo local: configure uma conta Supabase para sincronizar '
                  'seu progresso entre aparelhos.',
            )
          else
            _ModeNotice(
              icon: Icons.cloud_done_outlined,
              message:
                  'Online: ${widget.supabaseClient!.auth.currentUser!.email}',
            ),
          const SizedBox(height: 12),
          _buildProfileCard(context),
          const SizedBox(height: 22),
          _buildWaterCard(context),
          const SizedBox(height: 16),
          _buildWeightCard(context),
          const SizedBox(height: 16),
          _buildTrainingCard(context),
          const SizedBox(height: 16),
          _WorkoutTimerCard(
            waterGoalMl: _dailyWaterGoalMl,
            waterConsumedMl: _waterToday,
            weightKg: _currentWeight,
            ageYears: _ageYears,
            heightCm: _heightCm,
          ),
          const SizedBox(height: 24),
          _buildHistorySection(context),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Seu perfil',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  onPressed: _editProfile,
                  child: const Text('Editar'),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: _ProfileMetric(
                    label: 'PESO',
                    value: _currentWeight == null
                        ? '—'
                        : '${_formatWeight(_currentWeight!)} kg',
                  ),
                ),
                Expanded(
                  child: _ProfileMetric(
                    key: const Key('profile-age'),
                    label: 'IDADE',
                    value: _ageYears == null ? '—' : '$_ageYears anos',
                  ),
                ),
                Expanded(
                  child: _ProfileMetric(
                    key: const Key('profile-height'),
                    label: 'ALTURA',
                    value: _heightCm == null ? '—' : '$_heightCm cm',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaterCard(BuildContext context) {
    final progress = (_waterToday / _dailyWaterGoalMl).clamp(0.0, 1.0);
    final remaining = (_dailyWaterGoalMl - _waterToday).clamp(
      0,
      _dailyWaterGoalMl,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconBadge(
                  icon: Icons.water_drop_rounded,
                  color: const Color(0xFF177A9B),
                  background: const Color(0xFFE7F5F8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Água de hoje',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Meta: $_dailyWaterGoalMl ml',
                        style: const TextStyle(color: Color(0xFF718078)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Editar meta',
                  onPressed: _editWaterGoal,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$_waterToday ml',
                  key: const Key('water-total'),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: const Color(0xFF19352B),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'consumidos',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: const Color(0xFF718078)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: const Color(0xFFEAF0EC),
                color: const Color(0xFF259B79),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              remaining == 0
                  ? 'Meta diária alcançada. Muito bem!'
                  : 'Faltam $remaining ml para sua meta',
              style: const TextStyle(color: Color(0xFF718078)),
            ),
            if (_recommendedWaterGoalMl != null) ...[
              const SizedBox(height: 6),
              Text(
                'Estimativa média pelo peso: $_recommendedWaterGoalMl ml/dia '
                '(35 ml/kg). É uma referência geral; suas necessidades podem variar.',
                style: const TextStyle(color: Color(0xFF718078), fontSize: 12),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('add-water-250'),
                    onPressed: () => _addWater(250),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('+250 ml'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('add-water-500'),
                    onPressed: () => _addWater(500),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('+500 ml'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeightCard(BuildContext context) {
    final change = _weightChange;
    final changeLabel = change == null
        ? 'Registre mais uma pesagem para comparar.'
        : change > 0
        ? 'Você perdeu'
        : change < 0
        ? 'Você ganhou'
        : 'Sem variação';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconBadge(
                  icon: Icons.monitor_weight_outlined,
                  color: const Color(0xFF8A5BA6),
                  background: const Color(0xFFF3ECF7),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Acompanhamento do peso',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PESO ATUAL',
                        style: TextStyle(
                          color: Color(0xFF718078),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currentWeight == null
                            ? '— kg'
                            : '${_formatWeight(_currentWeight!)} kg',
                        key: const Key('current-weight'),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF19352B),
                            ),
                      ),
                    ],
                  ),
                ),
                if (change != null)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        changeLabel.toUpperCase(),
                        style: const TextStyle(
                          color: Color(0xFF718078),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_formatWeight(change.abs())} kg',
                        key: const Key('weight-change'),
                        style: TextStyle(
                          color: change > 0
                              ? const Color(0xFF177A5B)
                              : change < 0
                              ? const Color(0xFFB25C40)
                              : const Color(0xFF19352B),
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            if (change == null) ...[
              const SizedBox(height: 4),
              Text(
                changeLabel,
                style: const TextStyle(color: Color(0xFF718078)),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('log-weight'),
                onPressed: _showWeightDialog,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar peso'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrainingCard(BuildContext context) {
    final range = _rangeFor(_trainingPeriod, DateTime.now());
    final (sessions, minutes) = _trainingTotals(range);
    final goal = _trainingGoals[_trainingPeriod.name]!;
    final sessionProgress = (sessions / goal.sessions).clamp(0.0, 1.0);
    final minuteProgress = (minutes / goal.minutes).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _IconBadge(
                  icon: Icons.fitness_center_rounded,
                  color: const Color(0xFFB36C28),
                  background: const Color(0xFFFFF2E4),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Metas de treino',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  key: const Key('edit-training-goal'),
                  tooltip: 'Editar metas de treino',
                  onPressed: _editTrainingGoal,
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<_HistoryPeriod>(
              key: const Key('training-period-selector'),
              segments: const [
                ButtonSegment(value: _HistoryPeriod.day, label: Text('Dia')),
                ButtonSegment(
                  value: _HistoryPeriod.week,
                  label: Text('Semana'),
                ),
                ButtonSegment(value: _HistoryPeriod.month, label: Text('Mês')),
              ],
              selected: {_trainingPeriod},
              onSelectionChanged: (periods) {
                setState(() => _trainingPeriod = periods.first);
              },
            ),
            const SizedBox(height: 18),
            _GoalProgress(
              label: 'Sessões',
              current: sessions,
              target: goal.sessions,
              unit: goal.sessions == 1 ? 'treino' : 'treinos',
              progress: sessionProgress,
            ),
            const SizedBox(height: 14),
            _GoalProgress(
              label: 'Minutos treinados',
              current: minutes,
              target: goal.minutes,
              unit: 'min',
              progress: minuteProgress,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('log-workout'),
                onPressed: _showTrainingDialog,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar treino'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorySection(BuildContext context) {
    final rows = _buildHistoryRows(DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sua planilha',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFF19352B),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(
                'Água, treinos e evolução do peso',
                style: TextStyle(color: Color(0xFF718078)),
              ),
            ),
            TextButton.icon(
              key: const Key('copy-history-csv'),
              onPressed: _copyHistoryCsv,
              icon: const Icon(Icons.content_copy_rounded, size: 18),
              label: const Text('Copiar CSV'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SegmentedButton<_HistoryPeriod>(
          key: const Key('history-period-selector'),
          segments: const [
            ButtonSegment(value: _HistoryPeriod.day, label: Text('Dias')),
            ButtonSegment(value: _HistoryPeriod.week, label: Text('Semanas')),
            ButtonSegment(value: _HistoryPeriod.month, label: Text('Meses')),
          ],
          selected: {_historyPeriod},
          onSelectionChanged: (periods) {
            setState(() => _historyPeriod = periods.first);
          },
        ),
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 44,
              dataRowMinHeight: 44,
              dataRowMaxHeight: 52,
              columns: const [
                DataColumn(
                  label: Text(
                    'PERÍODO',
                    style: TextStyle(fontSize: 11, letterSpacing: 0.6),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'ÁGUA',
                    style: TextStyle(fontSize: 11, letterSpacing: 0.6),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'TREINOS',
                    style: TextStyle(fontSize: 11, letterSpacing: 0.6),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'MIN',
                    style: TextStyle(fontSize: 11, letterSpacing: 0.6),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'PESO',
                    style: TextStyle(fontSize: 11, letterSpacing: 0.6),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'VARIAÇÃO',
                    style: TextStyle(fontSize: 11, letterSpacing: 0.6),
                  ),
                ),
              ],
              rows: rows
                  .map(
                    (row) => DataRow(
                      cells: [
                        DataCell(Text(row.label)),
                        DataCell(
                          Text(row.waterMl == 0 ? '—' : '${row.waterMl} ml'),
                        ),
                        DataCell(Text('${row.sessions}')),
                        DataCell(
                          Text(row.minutes == 0 ? '—' : '${row.minutes}'),
                        ),
                        DataCell(
                          Text(
                            row.weightKg == null
                                ? '—'
                                : '${_formatWeight(row.weightKg!)} kg',
                          ),
                        ),
                        DataCell(
                          Text(
                            row.weightChangeKg == null
                                ? '—'
                                : '${_formatWeight(row.weightChangeKg!)} kg',
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
      ],
    );
  }
}

class WeightEntry {
  const WeightEntry({required this.date, required this.kg});

  final DateTime date;
  final double kg;
}

class TrainingEntry {
  const TrainingEntry({required this.date, required this.minutes});

  final DateTime date;
  final int minutes;
}

class ProfileDetails {
  const ProfileDetails({required this.ageYears, required this.heightCm});

  final int? ageYears;
  final int? heightCm;
}

class TrainingGoal {
  const TrainingGoal({required this.sessions, required this.minutes});

  final int sessions;
  final int minutes;
}

enum _HistoryPeriod {
  day,
  week,
  month;

  String get label => switch (this) {
    _HistoryPeriod.day => 'dia',
    _HistoryPeriod.week => 'semana',
    _HistoryPeriod.month => 'mês',
  };
}

class _PeriodRange {
  const _PeriodRange(this.start, this.end);

  final DateTime start;
  final DateTime end;
}

class _HistoryRow {
  const _HistoryRow({
    required this.label,
    required this.waterMl,
    required this.sessions,
    required this.minutes,
    required this.weightKg,
    required this.weightChangeKg,
  });

  final String label;
  final int waterMl;
  final int sessions;
  final int minutes;
  final double? weightKg;
  final double? weightChangeKg;
}

Map<String, TrainingGoal> _defaultTrainingGoals() => {
  'day': const TrainingGoal(sessions: 1, minutes: 30),
  'week': const TrainingGoal(sessions: 3, minutes: 150),
  'month': const TrainingGoal(sessions: 12, minutes: 600),
};

String _csvCell(String value) => '"${value.replaceAll('"', '""')}"';

class _WorkoutTimerCard extends StatefulWidget {
  const _WorkoutTimerCard({
    required this.waterGoalMl,
    required this.waterConsumedMl,
    required this.weightKg,
    required this.ageYears,
    required this.heightCm,
  });

  final int waterGoalMl;
  final int waterConsumedMl;
  final double? weightKg;
  final int? ageYears;
  final int? heightCm;

  @override
  State<_WorkoutTimerCard> createState() => _WorkoutTimerCardState();
}

class _WorkoutTimerCardState extends State<_WorkoutTimerCard>
    with WidgetsBindingObserver {
  static const _timerEndStorageKey = 'workout_timer_end_time';
  static const _timerDurationStorageKey = 'workout_timer_duration_ms';

  final TextEditingController _minutesController = TextEditingController(
    text: '30',
  );
  Duration _configuredDuration = const Duration(minutes: 30);
  Duration _remaining = const Duration(minutes: 30);
  DateTime? _endTime;
  Timer? _ticker;
  String? _errorMessage;
  bool _isRestoring = true;
  bool _isStarting = false;
  bool _isAppForeground = true;

  bool get _isRunning => _endTime != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isAppForeground =
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.detached;
    unawaited(_restoreTimer());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _minutesController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppForeground = state == AppLifecycleState.resumed;
    if (_isAppForeground) _refreshRemaining();
  }

  void _setDuration([String? text]) {
    if (_isRunning) return;
    final duration = _parseWorkoutDuration(text ?? _minutesController.text);
    if (duration == null) {
      setState(() {
        _errorMessage = 'Informe minutos ou mm:ss, entre 1 segundo e 24 horas.';
      });
      return;
    }
    setState(() {
      _configuredDuration = duration;
      _remaining = duration;
      _errorMessage = null;
    });
  }

  void _start() {
    if (_isRestoring || _isStarting) return;
    final inputDuration = _parseWorkoutDuration(_minutesController.text);
    if (inputDuration == null) {
      _setDuration();
      return;
    }
    if (inputDuration != _configuredDuration || _remaining <= Duration.zero) {
      _setDuration();
    }
    if (_errorMessage != null) return;

    final endTime = DateTime.now().add(_remaining);
    setState(() {
      _endTime = endTime;
      _isStarting = true;
    });
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    unawaited(_prepareBackgroundAlarm(endTime, _configuredDuration));
    unawaited(platform_alert.prepareWorkoutAlert());
  }

  Future<void> _prepareBackgroundAlarm(
    DateTime endTime,
    Duration duration,
  ) async {
    String? warning;
    try {
      await _saveTimer(endTime, duration);
    } on PlatformException catch (error) {
      warning = 'Não foi possível salvar o cronômetro: ${error.message}';
    } on MissingPluginException catch (error) {
      warning = 'Não foi possível salvar o cronômetro: $error';
    } on StateError catch (error) {
      warning = error.message;
    }

    var notificationPermission = const AlarmPermissionStatus(
      notificationsGranted: false,
      exactAlarmsGranted: false,
    );
    if (workoutAlarmService.isSupportedPlatform) {
      try {
        await workoutAlarmService.initialize();
        notificationPermission = await workoutAlarmService.requestPermissions();
        if (!notificationPermission.notificationsGranted) {
          warning =
              'Permita notificações para receber o aviso com o app fechado.';
        }
      } on PlatformException catch (error) {
        warning = 'Não foi possível ativar as notificações: ${error.message}';
      } on MissingPluginException catch (error) {
        warning = 'Notificações indisponíveis nesta instalação: $error';
      } on StateError catch (error) {
        warning = error.message;
      }
    } else {
      warning ??=
          'No navegador, o aviso só funciona enquanto a página estiver aberta.';
    }

    if (_endTime == endTime &&
        endTime.isAfter(DateTime.now()) &&
        notificationPermission.notificationsGranted) {
      try {
        await workoutAlarmService.schedule(
          at: endTime,
          body: _notificationBody,
          exact: notificationPermission.exactAlarmsGranted,
        );
        if (!notificationPermission.exactAlarmsGranted) {
          warning =
              'Aviso programado, mas o Android pode entregá-lo com atraso.';
        }
      } on PlatformException catch (error) {
        warning = 'Não foi possível programar o aviso: ${error.message}';
      } on MissingPluginException catch (error) {
        warning = 'Não foi possível programar o aviso: $error';
      } on StateError catch (error) {
        warning = error.message;
      }
    }

    if (mounted && _endTime == endTime) {
      setState(() => _isStarting = false);
    }
    if (warning != null) _showTimerNotice(warning);
  }

  void _tick() {
    if (_endTime == null || !mounted || !_isAppForeground) return;
    final remaining = _remaining - const Duration(seconds: 1);
    if (remaining <= Duration.zero) {
      _finish();
      return;
    }
    setState(() => _remaining = remaining);
  }

  Future<void> _pause() async {
    final endTime = _endTime;
    if (endTime == null) return;
    final remaining = endTime.difference(DateTime.now());
    _ticker?.cancel();
    _ticker = null;
    if (remaining <= Duration.zero) {
      _finish();
      return;
    }
    setState(() {
      _remaining = remaining;
      _endTime = null;
    });
    await _cancelTimer();
  }

  Future<void> _reset() async {
    _ticker?.cancel();
    _ticker = null;
    setState(() {
      _endTime = null;
      _remaining = _configuredDuration;
      _errorMessage = null;
    });
    await _cancelTimer();
  }

  void _refreshRemaining() {
    final endTime = _endTime;
    if (endTime == null || !mounted) return;
    final remaining = endTime.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _finish();
      return;
    }
    setState(() => _remaining = remaining);
  }

  void _finish() {
    _ticker?.cancel();
    _ticker = null;
    setState(() {
      _endTime = null;
      _remaining = Duration.zero;
      _isStarting = false;
    });
    unawaited(_cancelTimer());
    unawaited(platform_alert.playWorkoutAlert());
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.notifications_active_outlined, size: 36),
          title: const Text('Hora de treinar!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Seu cronômetro chegou a zero. Bora treinar?'),
              const SizedBox(height: 12),
              Text('Tempo de treino: ${_formatDuration(_configuredDuration)}'),
              Text('Meta de água hoje: ${widget.waterGoalMl} ml'),
              Text('Já consumidos hoje: ${widget.waterConsumedMl} ml'),
              Text(
                'Peso: ${widget.weightKg == null ? 'não informado' : '${_formatWeight(widget.weightKg!)} kg'}',
              ),
              Text(
                'Idade: ${widget.ageYears == null ? 'não informada' : '${widget.ageYears} anos'}',
              ),
              Text(
                'Altura: ${widget.heightCm == null ? 'não informada' : '${widget.heightCm} cm'}',
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Vamos nessa'),
            ),
          ],
        ),
      ),
    );
  }

  String get _notificationBody {
    final weight = widget.weightKg == null
        ? 'não informado'
        : '${_formatWeight(widget.weightKg!)} kg';
    final age = widget.ageYears == null
        ? 'não informada'
        : '${widget.ageYears} anos';
    final height = widget.heightCm == null
        ? 'não informada'
        : '${widget.heightCm} cm';
    return 'Treino: ${_formatDuration(_configuredDuration)}. '
        'Água: meta ${widget.waterGoalMl} ml, consumidos '
        '${widget.waterConsumedMl} ml. Peso: $weight. '
        'Idade: $age. Altura: $height.';
  }

  Future<void> _restoreTimer() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedEndTime = preferences.getString(_timerEndStorageKey);
      if (savedEndTime == null) return;

      final endTime = DateTime.tryParse(savedEndTime);
      final durationMs = preferences.getInt(_timerDurationStorageKey);
      if (endTime == null || durationMs == null || durationMs <= 0) {
        throw const FormatException('Dados salvos do cronômetro inválidos.');
      }

      final duration = Duration(milliseconds: durationMs);
      final remaining = endTime.difference(DateTime.now());
      _configuredDuration = duration;
      _minutesController.text = _formatDuration(duration);
      _remaining = remaining.isNegative ? Duration.zero : remaining;
      if (remaining > Duration.zero) {
        _endTime = endTime;
        _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      } else {
        _finish();
      }
    } on FormatException catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on PlatformException catch (error) {
      if (mounted) {
        setState(
          () =>
              _errorMessage = 'Erro ao restaurar cronômetro: ${error.message}',
        );
      }
    } on MissingPluginException catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Erro ao restaurar cronômetro: $error');
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  Future<void> _saveTimer(DateTime endTime, Duration duration) async {
    final preferences = await SharedPreferences.getInstance();
    final savedEndTime = await preferences.setString(
      _timerEndStorageKey,
      endTime.toIso8601String(),
    );
    final savedDuration = await preferences.setInt(
      _timerDurationStorageKey,
      duration.inMilliseconds,
    );
    if (!savedEndTime || !savedDuration) {
      throw StateError('O aparelho não conseguiu salvar o cronômetro.');
    }
  }

  Future<void> _cancelTimer() async {
    String? warning;
    try {
      if (workoutAlarmService.isSupportedPlatform) {
        await workoutAlarmService.initialize();
      }
      await workoutAlarmService.cancel();
    } on PlatformException catch (error) {
      warning = 'Não foi possível cancelar o aviso: ${error.message}';
    } on MissingPluginException catch (error) {
      warning = 'Não foi possível cancelar o aviso: $error';
    } on StateError catch (error) {
      warning = error.message;
    }
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_timerEndStorageKey);
      await preferences.remove(_timerDurationStorageKey);
    } on PlatformException catch (error) {
      warning = 'Não foi possível limpar o cronômetro salvo: ${error.message}';
    } on MissingPluginException catch (error) {
      warning = 'Não foi possível limpar o cronômetro salvo: $error';
    }
    if (warning != null) _showTimerNotice(warning);
  }

  void _showTimerNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String get _displayTime {
    return _formatDuration(_remaining);
  }

  @override
  Widget build(BuildContext context) {
    final progress = _configuredDuration.inMilliseconds == 0
        ? 0.0
        : (1 - _remaining.inMilliseconds / _configuredDuration.inMilliseconds)
              .clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _IconBadge(
                  icon: Icons.timer_outlined,
                  color: Color(0xFF177A5B),
                  background: Color(0xFFE8F4EF),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Cronômetro de treino',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('timer-minutes-field'),
                    controller: _minutesController,
                    enabled: !_isRunning && !_isRestoring && !_isStarting,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Minutos ou mm:ss',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: _setDuration,
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  key: const Key('timer-set-duration'),
                  tooltip: 'Definir duração',
                  onPressed: _isRunning || _isRestoring || _isStarting
                      ? null
                      : _setDuration,
                  icon: const Icon(Icons.check_rounded),
                ),
              ],
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [15, 30, 45, 60]
                  .map(
                    (minutes) => ChoiceChip(
                      label: Text('$minutes min'),
                      selected: _configuredDuration.inMinutes == minutes,
                      onSelected: _isRunning || _isRestoring || _isStarting
                          ? null
                          : (_) {
                              _minutesController.text = '$minutes';
                              _setDuration('$minutes');
                            },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 18),
            Center(
              child: Text(
                _displayTime,
                key: const Key('timer-display'),
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: const Color(0xFF19352B),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: const Color(0xFFEAF0EC),
                color: const Color(0xFF259B79),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('timer-start-pause'),
                    onPressed: _isRestoring || (!_isRunning && _isStarting)
                        ? null
                        : _isRunning
                        ? _pause
                        : _start,
                    icon: Icon(
                      _isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(_isRunning ? 'Pausar' : 'Iniciar'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  key: const Key('timer-reset'),
                  onPressed: _isRestoring ? null : _reset,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Zerar'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'No app Android/iOS/macOS, permita notificações para receber '
              'o alarme mesmo após fechar o app. No navegador, ele só toca '
              'com a página aberta.',
              style: TextStyle(color: Color(0xFF718078), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalProgress extends StatelessWidget {
  const _GoalProgress({
    required this.label,
    required this.current,
    required this.target,
    required this.unit,
    required this.progress,
  });

  final String label;
  final int current;
  final int target;
  final String unit;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF52665C),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '$current / $target $unit',
              style: const TextStyle(
                color: Color(0xFF19352B),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: const Color(0xFFEAF0EC),
            color: const Color(0xFFB36C28),
          ),
        ),
      ],
    );
  }
}

class _TrainingDialog extends StatefulWidget {
  const _TrainingDialog();

  @override
  State<_TrainingDialog> createState() => _TrainingDialogState();
}

class _TrainingDialogState extends State<_TrainingDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Registrar treino'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('training-minutes-field'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Duração do treino',
              suffixText: 'min',
            ),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final value = int.tryParse(_controller.text.trim());
            if (value == null || value <= 0 || value > 1440) {
              setState(
                () => _errorMessage = 'Digite uma duração entre 1 e 1.440 min.',
              );
              return;
            }
            Navigator.pop(context, value);
          },
          child: const Text('Salvar treino'),
        ),
      ],
    );
  }
}

class _TrainingGoalDialog extends StatefulWidget {
  const _TrainingGoalDialog({required this.period, required this.initialGoal});

  final _HistoryPeriod period;
  final TrainingGoal initialGoal;

  @override
  State<_TrainingGoalDialog> createState() => _TrainingGoalDialogState();
}

class _TrainingGoalDialogState extends State<_TrainingGoalDialog> {
  late final TextEditingController _sessionsController;
  late final TextEditingController _minutesController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _sessionsController = TextEditingController(
      text: '${widget.initialGoal.sessions}',
    );
    _minutesController = TextEditingController(
      text: '${widget.initialGoal.minutes}',
    );
  }

  @override
  void dispose() {
    _sessionsController.dispose();
    _minutesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Metas de treino por ${widget.period.label}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('training-session-goal-field'),
            controller: _sessionsController,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Sessões de treino'),
          ),
          TextField(
            key: const Key('training-minute-goal-field'),
            controller: _minutesController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Minutos de treino'),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final sessions = int.tryParse(_sessionsController.text.trim());
            final minutes = int.tryParse(_minutesController.text.trim());
            if (sessions == null ||
                sessions <= 0 ||
                sessions > 1000 ||
                minutes == null ||
                minutes <= 0 ||
                minutes > 100000) {
              setState(() {
                _errorMessage = 'Informe metas válidas maiores que zero.';
              });
              return;
            }
            Navigator.pop(
              context,
              TrainingGoal(sessions: sessions, minutes: minutes),
            );
          },
          child: const Text('Salvar metas'),
        ),
      ],
    );
  }
}

class _WaterGoalDialog extends StatefulWidget {
  const _WaterGoalDialog({required this.initialGoal});

  final int initialGoal;

  @override
  State<_WaterGoalDialog> createState() => _WaterGoalDialogState();
}

class _WaterGoalDialogState extends State<_WaterGoalDialog> {
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialGoal}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Meta diária de água'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('water-goal-field'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Quantidade em ml',
              suffixText: 'ml',
            ),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final value = int.tryParse(_controller.text.trim());
            if (value == null || value <= 0 || value > 10000) {
              setState(
                () => _errorMessage = 'Digite um valor entre 1 e 10.000 ml.',
              );
              return;
            }
            Navigator.pop(context, value);
          },
          child: const Text('Salvar meta'),
        ),
      ],
    );
  }
}

class _WeightDialog extends StatefulWidget {
  const _WeightDialog({required this.initialWeight});

  final double? initialWeight;

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialWeight == null
          ? ''
          : _formatWeight(widget.initialWeight!),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Registrar peso'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('weight-field'),
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Seu peso',
              suffixText: 'kg',
            ),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final value = double.tryParse(
              _controller.text.trim().replaceAll(',', '.'),
            );
            if (value == null || value <= 0 || value > 500) {
              setState(() => _errorMessage = 'Digite um peso válido em kg.');
              return;
            }
            Navigator.pop(context, value);
          },
          child: const Text('Salvar peso'),
        ),
      ],
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.initialAge, required this.initialHeight});

  final int? initialAge;
  final int? initialHeight;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final TextEditingController _ageController;
  late final TextEditingController _heightController;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ageController = TextEditingController(
      text: widget.initialAge?.toString() ?? '',
    );
    _heightController = TextEditingController(
      text: widget.initialHeight?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Seu perfil'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('profile-age-field'),
            controller: _ageController,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Idade',
              suffixText: 'anos',
            ),
          ),
          TextField(
            key: const Key('profile-height-field'),
            controller: _heightController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Altura',
              suffixText: 'cm',
            ),
          ),
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () {
            final ageText = _ageController.text.trim();
            final heightText = _heightController.text.trim();
            final age = ageText.isEmpty ? null : int.tryParse(ageText);
            final height = heightText.isEmpty ? null : int.tryParse(heightText);
            if ((ageText.isNotEmpty && (age == null || age < 1 || age > 120)) ||
                (heightText.isNotEmpty &&
                    (height == null || height < 50 || height > 250))) {
              setState(() {
                _errorMessage = 'Informe uma idade de 1 a 120 anos e uma altura de 50 a 250 cm.';
              });
              return;
            }
            Navigator.pop(
              context,
              ProfileDetails(ageYears: age, heightCm: height),
            );
          },
          child: const Text('Salvar perfil'),
        ),
      ],
    );
  }
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF718078),
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF19352B),
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, color: color),
    );
  }
}

class _ModeNotice extends StatelessWidget {
  const _ModeNotice({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF4EF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(0xFF177A5B)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: Color(0xFF466458), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, size: 40),
            const SizedBox(height: 12),
            const Text(
              'Não foi possível carregar seu progresso.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}

String _dateKey(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

String _shortDate(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$day/$month';
}

String _formatWeight(double kilograms) =>
    kilograms.toStringAsFixed(1).replaceAll('.', ',');

String _formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
  return '${duration.inMinutes.toString().padLeft(2, '0')}:$ss';
}

Duration? _parseWorkoutDuration(String input) {
  final parts = input.trim().split(':');
  if (parts.length == 1) {
    final minutes = int.tryParse(parts.single);
    if (minutes == null || minutes <= 0 || minutes > 1440) return null;
    return Duration(minutes: minutes);
  }
  if (parts.length != 2) return null;
  final minutes = int.tryParse(parts[0]);
  final seconds = int.tryParse(parts[1]);
  if (minutes == null ||
      seconds == null ||
      minutes < 0 ||
      seconds < 0 ||
      seconds > 59 ||
      minutes * 60 + seconds <= 0 ||
      minutes * 60 + seconds > 86400) {
    return null;
  }
  return Duration(minutes: minutes, seconds: seconds);
}

String _monthName(int month) => const [
  'janeiro',
  'fevereiro',
  'março',
  'abril',
  'maio',
  'junho',
  'julho',
  'agosto',
  'setembro',
  'outubro',
  'novembro',
  'dezembro',
][month - 1];
