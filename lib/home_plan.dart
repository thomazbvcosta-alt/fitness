import 'package:fitness/account_store.dart';
import 'package:fitness/payment_config.dart';
import 'package:fitness/pix_brcode.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Chave de ativação do Plano 3 (Atividades em Casa). Pode ser trocada aqui ou
/// no build com `--dart-define=PLAN_ACTIVATION_KEY=SUA-CHAVE`.
const homePlanActivationKey = String.fromEnvironment(
  'PLAN_ACTIVATION_KEY',
  defaultValue: 'CASA-050',
);

enum _PaymentMethod { pix, debit, credit }

enum _PlanStep { confirm, method, payment, credentials }

/// Tela exibida ao clicar no Plano 3: confirma se o usuário realmente quer
/// pagar, oferece Pix, cartão de débito ou cartão de crédito, recebe o
/// pagamento na conta configurada em [PaymentConfig] e libera o plano com o
/// e-mail e a chave de ativação da pessoa específica.
class HomePlanActivationPage extends StatefulWidget {
  const HomePlanActivationPage({super.key});

  @override
  State<HomePlanActivationPage> createState() => _HomePlanActivationPageState();
}

class _HomePlanActivationPageState extends State<HomePlanActivationPage> {
  final _emailController = TextEditingController();
  final _keyController = TextEditingController();
  _PlanStep _step = _PlanStep.confirm;
  _PaymentMethod? _method;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _keyController.dispose();
    super.dispose();
  }

  void _goToStep(_PlanStep step) {
    setState(() {
      _step = step;
      _errorMessage = null;
    });
  }

  void _selectMethod(_PaymentMethod method) {
    setState(() {
      _method = method;
      _step = _PlanStep.payment;
      _errorMessage = null;
    });
  }

  void _goBack() {
    switch (_step) {
      case _PlanStep.confirm:
        Navigator.of(context).pop(false);
        break;
      case _PlanStep.method:
        _goToStep(_PlanStep.confirm);
        break;
      case _PlanStep.payment:
        _goToStep(_PlanStep.method);
        break;
      case _PlanStep.credentials:
        _goToStep(_PlanStep.payment);
        break;
    }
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

  Future<void> _copyToClipboard(String text, String confirmation) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(confirmation),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openCheckout(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      setState(() => _errorMessage = 'Link de pagamento inválido.');
      return;
    }
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        setState(
          () => _errorMessage =
              'Não foi possível abrir o link de pagamento. Tente novamente.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Não foi possível abrir o link de pagamento. Tente novamente.',
        );
      }
    }
  }

  String get _pixCode {
    try {
      return buildPixPayload(
        key: PaymentConfig.receiverPixKey,
        merchantName: PaymentConfig.receiverName,
        merchantCity: PaymentConfig.receiverCity,
        amount: PaymentConfig.price,
      );
    } catch (_) {
      return '';
    }
  }

  String _methodLabel(_PaymentMethod method) {
    switch (method) {
      case _PaymentMethod.pix:
        return 'Pix';
      case _PaymentMethod.debit:
        return 'Cartão de Débito';
      case _PaymentMethod.credit:
        return 'Cartão de Crédito';
    }
  }

  String _methodId(_PaymentMethod method) {
    switch (method) {
      case _PaymentMethod.pix:
        return 'pix';
      case _PaymentMethod.debit:
        return 'debit';
      case _PaymentMethod.credit:
        return 'credit';
    }
  }

  String _checkoutUrlFor(_PaymentMethod method) =>
      PaymentConfig.checkoutUrlFor(_methodId(method));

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
        child: switch (_step) {
          _PlanStep.confirm => _buildConfirmationCard(context),
          _PlanStep.method => _buildMethodSelectionCard(context),
          _PlanStep.payment => _buildPaymentCard(context),
          _PlanStep.credentials => _buildCredentialsCard(context),
        },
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
                    onPressed: () => _goToStep(_PlanStep.method),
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

  Widget _buildMethodSelectionCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanHeader(context),
            const SizedBox(height: 20),
            Text(
              'Escolha a forma de pagamento',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF19352B),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'O valor de R\$ 0,50 vai direto para a conta do recebedor. Depois '
              'de pagar, informe seu e-mail e a chave de ativação.',
              style: TextStyle(color: Color(0xFF52665C), height: 1.35),
            ),
            const SizedBox(height: 16),
            _PaymentMethodTile(
              key: const Key('payment-method-pix'),
              icon: Icons.pix_rounded,
              title: 'Pix',
              subtitle: 'Pague com a chave Pix ou copia e cola',
              onTap: () => _selectMethod(_PaymentMethod.pix),
            ),
            const SizedBox(height: 10),
            _PaymentMethodTile(
              key: const Key('payment-method-debit'),
              icon: Icons.credit_card_rounded,
              title: 'Cartão de Débito',
              subtitle: 'Pagamento à vista no cartão de débito',
              onTap: () => _selectMethod(_PaymentMethod.debit),
            ),
            const SizedBox(height: 10),
            _PaymentMethodTile(
              key: const Key('payment-method-credit'),
              icon: Icons.credit_score_rounded,
              title: 'Cartão de Crédito',
              subtitle: 'Pagamento no cartão de crédito',
              onTap: () => _selectMethod(_PaymentMethod.credit),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: const Key('plan-payment-back'),
              onPressed: _goBack,
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard(BuildContext context) {
    final method = _method ?? _PaymentMethod.pix;
    if (method == _PaymentMethod.pix) {
      return _buildPixCard(context);
    }
    return _buildCardPaymentCard(context, method);
  }

  Widget _buildPixCard(BuildContext context) {
    final pixCode = _pixCode;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanHeader(context),
            const SizedBox(height: 20),
            Text(
              'Pagar com Pix',
              key: const Key('pix-payment-title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF19352B),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pague R\$ 0,50 para a chave Pix abaixo. O dinheiro cai direto na '
              'conta do recebedor.',
              style: TextStyle(color: Color(0xFF52665C), height: 1.35),
            ),
            const SizedBox(height: 16),
            _InfoRow(label: 'Recebedor', value: PaymentConfig.receiverName),
            const SizedBox(height: 8),
            _InfoRow(
              label: 'Chave Pix',
              value: PaymentConfig.receiverPixKey,
              valueKey: const Key('pix-key-value'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('copy-pix-key'),
              onPressed: () => _copyToClipboard(
                PaymentConfig.receiverPixKey,
                'Chave Pix copiada.',
              ),
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copiar chave Pix'),
            ),
            if (pixCode.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Pix copia e cola',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7F4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDDE5DF)),
                ),
                child: SelectableText(
                  pixCode,
                  key: const Key('pix-code-value'),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('copy-pix-code'),
                onPressed: () =>
                    _copyToClipboard(pixCode, 'Pix copia e cola copiado.'),
                icon: const Icon(Icons.copy_all_rounded),
                label: const Text('Copiar Pix copia e cola'),
              ),
            ],
            if (PaymentConfig.pixCheckoutUrl.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('open-pix-checkout'),
                onPressed: () =>
                    _openCheckout(PaymentConfig.pixCheckoutUrl.trim()),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Abrir pagamento Pix'),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('payment-paid-button'),
              onPressed: () => _goToStep(_PlanStep.credentials),
              icon: const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Já paguei'),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('plan-payment-back'),
              onPressed: _goBack,
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCardPaymentCard(BuildContext context, _PaymentMethod method) {
    final title = _methodLabel(method);
    final checkoutUrl = _checkoutUrlFor(method);
    final hasCheckout = checkoutUrl.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanHeader(context),
            const SizedBox(height: 20),
            Text(
              'Pagar com $title',
              key: const Key('card-payment-title'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF19352B),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Total: R\$ 0,50. O pagamento vai direto para a conta do '
              'recebedor (${PaymentConfig.receiverName}).',
              style: const TextStyle(color: Color(0xFF52665C), height: 1.35),
            ),
            const SizedBox(height: 16),
            if (hasCheckout) ...[
              FilledButton.icon(
                key: const Key('open-card-checkout'),
                onPressed: () => _openCheckout(checkoutUrl),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text('Pagar com $title'),
              ),
              const SizedBox(height: 8),
              const Text(
                'Após concluir o pagamento, volte para o app e toque em '
                '"Já paguei" para informar a chave de ativação.',
                style: TextStyle(color: Color(0xFF52665C), height: 1.35),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF6E8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'O link de pagamento com cartão ainda não foi configurado '
                  'pelo recebedor. Use o Pix ou peça o link/chave de ativação '
                  'diretamente a ele.',
                  key: Key('card-checkout-unavailable'),
                  style: TextStyle(color: Color(0xFF7A5318), height: 1.35),
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            if (hasCheckout)
              FilledButton.icon(
                key: const Key('payment-paid-button'),
                onPressed: () => _goToStep(_PlanStep.credentials),
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('Já paguei'),
              )
            else
              OutlinedButton.icon(
                key: const Key('payment-paid-button'),
                onPressed: () => _goToStep(_PlanStep.credentials),
                icon: const Icon(Icons.key_rounded),
                label: const Text('Já tenho a chave de ativação'),
              ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('plan-payment-back'),
              onPressed: _goBack,
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCredentialsCard(BuildContext context) {
    final method = _method;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildPlanHeader(context),
            const SizedBox(height: 12),
            if (method != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F4EF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Forma de pagamento: ${_methodLabel(method)} • '
                  'R\$ 0,50',
                  key: const Key('selected-payment-method'),
                  style: const TextStyle(
                    color: Color(0xFF177A5B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(
              'Informe seu e-mail e a chave de acesso',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF19352B),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Digite o e-mail e a chave de ativação fornecida pelo recebedor '
              'para liberar o plano. Depois de confirmar, o quadrado '
              '"Atividades em casa" aparece na tela principal.',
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
              onPressed: _goBack,
              child: const Text('Voltar'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF7F8F4),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF177A5B)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF19352B),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF718078),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF718078)),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8F4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF718078),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 2),
          SelectableText(
            value,
            key: valueKey,
            style: const TextStyle(
              color: Color(0xFF19352B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
