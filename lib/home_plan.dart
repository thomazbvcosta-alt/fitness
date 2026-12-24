import 'package:material_ui/material_ui.dart';

/// Chave provisória do Plano 3 (Atividades em Casa). Troque por aqui quando a
/// chave da pessoa específica for definida.
const homePlanActivationKey = 'CASA-050';

/// Tela exibida ao clicar no Plano 3, onde o usuário informa a chave de
/// ativação (ou simula o pagamento para testar a liberação).
class HomePlanActivationPage extends StatefulWidget {
  const HomePlanActivationPage({super.key});

  @override
  State<HomePlanActivationPage> createState() => _HomePlanActivationPageState();
}

class _HomePlanActivationPageState extends State<HomePlanActivationPage> {
  final _keyController = TextEditingController();
  String? _errorMessage;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  void _activateWithKey() {
    final typed = _keyController.text.trim();
    if (typed.isEmpty) {
      setState(() => _errorMessage = 'Digite a chave de ativação.');
      return;
    }
    if (typed.toUpperCase() != homePlanActivationKey.toUpperCase()) {
      setState(
        () => _errorMessage =
            'Chave inválida. Confira a chave de ativação e tente novamente.',
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  void _simulatePayment() {
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ativar Plano 3',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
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
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF2E4),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.home_work_rounded,
                            color: Color(0xFFB36C28),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Plano 3 — Atividades em Casa',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const Text(
                                'R\$ 0,50 por 6 meses',
                                style: TextStyle(color: Color(0xFF718078)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Digite a chave de ativação de acesso ao plano. Depois '
                      'de confirmar, o quadrado "Atividades em casa" aparece '
                      'na tela principal.',
                      style: TextStyle(color: Color(0xFF52665C), height: 1.35),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('plan-key-field'),
                      controller: _keyController,
                      textCapitalization: TextCapitalization.characters,
                      onSubmitted: (_) => _activateWithKey(),
                      decoration: const InputDecoration(
                        labelText: 'Chave de ativação',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        key: const Key('plan-key-error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const Key('activate-plan-button'),
                      onPressed: _activateWithKey,
                      icon: const Icon(Icons.lock_open_rounded),
                      label: const Text('Ativar plano'),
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
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ainda sem a chave?',
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Use o botão abaixo para simular o pagamento e testar a '
                      'liberação das atividades em casa na tela.',
                      style: TextStyle(color: Color(0xFF718078), height: 1.35),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      key: const Key('simulate-payment-button'),
                      onPressed: _simulatePayment,
                      icon: const Icon(Icons.credit_card_rounded),
                      label: const Text('Simular pagamento (teste)'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
