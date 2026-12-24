import 'package:fitness/outdoor_activity.dart';
import 'package:fitness/outdoor_tracking.dart';
import 'package:material_ui/material_ui.dart';

const homeFruitOptions = <String>[
  'Banana',
  'Maçã',
  'Laranja',
  'Mamão',
  'Morango',
  'Uva',
  'Abacate',
  'Melancia',
];

/// Tela liberada pelo Plano 3 com abdominais, corrida/caminhada e a aba de
/// nutrição para escolher frutas do treino ou da dieta.
class HomeActivitiesPage extends StatefulWidget {
  const HomeActivitiesPage({
    super.key,
    required this.initialAbdominalMinutes,
    required this.initialFruits,
    required this.onAbdominalMinutesChanged,
    required this.onFruitsChanged,
    required this.onActivityAdded,
  });

  final int initialAbdominalMinutes;
  final List<String> initialFruits;
  final ValueChanged<int> onAbdominalMinutesChanged;
  final ValueChanged<List<String>> onFruitsChanged;
  final ValueChanged<OutdoorActivityEntry> onActivityAdded;

  @override
  State<HomeActivitiesPage> createState() => _HomeActivitiesPageState();
}

class _HomeActivitiesPageState extends State<HomeActivitiesPage> {
  late int _abdominalMinutes;
  late final Set<String> _selectedFruits;

  @override
  void initState() {
    super.initState();
    _abdominalMinutes = widget.initialAbdominalMinutes;
    _selectedFruits = <String>{
      ...widget.initialFruits.where(homeFruitOptions.contains),
    };
  }

  Future<void> _editAbdominalTime() async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _AbdominalTimeDialog(initialMinutes: _abdominalMinutes),
    );
    if (minutes == null || !mounted) return;
    setState(() => _abdominalMinutes = minutes);
    widget.onAbdominalMinutesChanged(minutes);
  }

  void _toggleFruit(String fruit, bool selected) {
    setState(() {
      if (selected) {
        _selectedFruits.add(fruit);
      } else {
        _selectedFruits.remove(fruit);
      }
    });
    final ordered = homeFruitOptions
        .where(_selectedFruits.contains)
        .toList(growable: false);
    widget.onFruitsChanged(ordered);
  }

  Future<void> _logActivity(OutdoorActivityType type) async {
    final entry = await Navigator.of(context).push<OutdoorActivityEntry>(
      MaterialPageRoute<OutdoorActivityEntry>(
        builder: (_) => GpsActivityPage(type: type),
      ),
    );
    if (entry == null || !mounted) return;
    widget.onActivityAdded(entry);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => ActivityMapPage(entry: entry)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Atividades em casa',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(
                key: Key('home-tab-workouts'),
                icon: Icon(Icons.fitness_center_rounded),
                text: 'Treinos',
              ),
              Tab(
                key: Key('home-tab-nutrition'),
                icon: Icon(Icons.restaurant_menu_rounded),
                text: 'Nutrição',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [_buildWorkoutsTab(context), _buildNutritionTab(context)],
        ),
      ),
    );
  }

  Widget _buildWorkoutsTab(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _HomeIconBadge(
                        icon: Icons.fitness_center_rounded,
                        color: Color(0xFF177A5B),
                        background: Color(0xFFE8F4EF),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Abdominais',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Text(
                              'Edite o tempo do seu treino de abdominais',
                              style: TextStyle(
                                color: Color(0xFF718078),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('edit-abdominal-time'),
                        onPressed: _editAbdominalTime,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Editar'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$_abdominalMinutes min',
                    key: const Key('abdominal-time'),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF19352B),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Tempo de treino de abdominais',
                    style: TextStyle(color: Color(0xFF718078)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const _HomeIconBadge(
                        icon: Icons.directions_run_rounded,
                        color: Color(0xFFB36C28),
                        background: Color(0xFFFFF2E4),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Corrida e caminhada',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const Text(
                              'Use o GPS e veja o mapa do percurso',
                              style: TextStyle(
                                color: Color(0xFF718078),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        key: const Key('home-log-run'),
                        onPressed: () => _logActivity(OutdoorActivityType.run),
                        icon: const Icon(Icons.directions_run_rounded),
                        label: const Text('Corrida'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('home-log-walk'),
                        onPressed: () => _logActivity(OutdoorActivityType.walk),
                        icon: const Icon(Icons.directions_walk_rounded),
                        label: const Text('Caminhada'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionTab(BuildContext context) {
    final orderedSelected = homeFruitOptions
        .where(_selectedFruits.contains)
        .toList(growable: false);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _HomeIconBadge(
                    icon: Icons.restaurant_menu_rounded,
                    color: Color(0xFF177A9B),
                    background: Color(0xFFE7F5F8),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Nutrição',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const Text(
                          'Escolha as frutas para começar o treino ou a dieta',
                          style: TextStyle(
                            color: Color(0xFF718078),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Toque nas frutas que você pode usar para começar o treino ou '
                'a dieta:',
                style: TextStyle(color: Color(0xFF52665C), height: 1.35),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final fruit in homeFruitOptions)
                    FilterChip(
                      key: Key('fruit-$fruit'),
                      label: Text(fruit),
                      selected: _selectedFruits.contains(fruit),
                      onSelected: (selected) => _toggleFruit(fruit, selected),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Frutas escolhidas',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                orderedSelected.isEmpty
                    ? 'Nenhuma fruta escolhida ainda.'
                    : orderedSelected.join(', '),
                key: const Key('selected-fruits-summary'),
                style: const TextStyle(color: Color(0xFF52665C)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeIconBadge extends StatelessWidget {
  const _HomeIconBadge({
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

class _AbdominalTimeDialog extends StatefulWidget {
  const _AbdominalTimeDialog({required this.initialMinutes});

  final int initialMinutes;

  @override
  State<_AbdominalTimeDialog> createState() => _AbdominalTimeDialogState();
}

class _AbdominalTimeDialogState extends State<_AbdominalTimeDialog> {
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.initialMinutes}');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tempo de abdominais'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const Key('abdominal-minutes-field'),
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Tempo de treino',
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
          key: const Key('save-abdominal-time'),
          onPressed: () {
            final minutes = int.tryParse(_controller.text.trim());
            if (minutes == null || minutes < 1 || minutes > 300) {
              setState(() {
                _errorMessage = 'Digite um tempo entre 1 e 300 minutos.';
              });
              return;
            }
            Navigator.pop(context, minutes);
          },
          child: const Text('Salvar tempo'),
        ),
      ],
    );
  }
}
