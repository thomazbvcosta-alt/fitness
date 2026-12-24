import 'package:fitness/account_store.dart';
import 'package:material_ui/material_ui.dart';

/// Chave provisória do Plano 3 (Atividades em Casa). Troque por aqui quando a
/// chave da pessoa específica for definida.
const homePlanActivationKey = 'CASA-050';

/// Tela exibida ao clicar no Plano 3: primeiro confirma se o usuário realmente
/// quer pagar e, ao escolher "Sim", pede o e-mail e a chave de acesso de uma
/// pessoa específica para liberar as atividades em casa.
class HomePlanActivationPage extends StatefulWidget {
  const HomePlanActivationPage({super.key});

  @override
  State<HomePlanActivationPage> createState() => _HomePlanActivationPageState();
}

class _HomePlanActivationPageState extends State<HomePlanActivationPage> {
  final _emailController = TextEditingController();
  final _keyController = TextEditingController();
  bool _confirmed = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  void _confirmPayment() {
    setState(() {
      _confirmed = true;
      _errorMessage = null;
    });
  }

  void _goBackToConfirmation() {
    setState(() {
      _confirmed = false;
      _errorMessage = null;
    });
  }

  void _activateWithEmailAndKey() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      setState(() => _errorMessage = 'Informe seu e-mail.');
      return;
    }
    if (!LocalAccountStore.isValidEmail(email)) {
      setState(() => _errorMessage = 'Informe um e-mail válido.');
      return;
    }
    final typedKey = _keyController.text.trim();
    if (typedKey.isEmpty) {
      setState(() => _errorMessage = 'Digite a chave de ativação.');
      return;
    }
    if (typedKey.toUpperCase() != homePlanActivationKey.toUpperCase()) {
      setState(
        () => _errorMessage =
            'Chave inválida. Confira a chave de ativação e tente novamente.',
      );
      return;
    }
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
        child: _confirmed
            ? _buildCredentialsCard(context)
            : _buildConfirmationCard(context),
      ),
    );
  }

  Widget _buildPlanHeader(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: const Color(0xFFFFF2E4),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.home_work_rounded, color: Color(0xFFB36C28)),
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
    );
  }

  Widget _buildConfirmationCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanHeader(context),
            const SizedBox(height: 20),
            Text(
              'Você realmente quer pagar?',
              key: const Key('plan-payment-question'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: const Color(0xFF19352B),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ao confirmar, você pagará R\$ 0,50 pelo Plano 3 — Atividades em '
              'Casa por 6 meses.',
              style: TextStyle(color: Color(0xFF52665C), height: 1.35),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    key: const Key('plan-payment-no'),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text('Não'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    key: const Key('plan-payment-yes'),
                    onPressed: _confirmPayment,
                    child: const Text('Sim'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCredentialsCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanHeader(context),
            const SizedBox(height: 20),
            Text(
              'Informe seu e-mail e a chave de acesso',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF19352B),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Digite o e-mail e a chave de uma pessoa específica para '
              'liberar o plano. Depois de confirmar, o quadrado "Atividades '
              'em casa" aparece na tela principal.',
              style: TextStyle(color: Color(0xFF52665C), height: 1.35),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('plan-email-field'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'E-mail',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('plan-key-field'),
              controller: _keyController,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _activateWithEmailAndKey(),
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
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('activate-plan-button'),
              onPressed: _activateWithEmailAndKey,
              icon: const Icon(Icons.lock_open_rounded),
              label: const Text('Confirmar e ativar'),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('plan-payment-back'),
              onPressed: _goBackToConfirmation,
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }
}
