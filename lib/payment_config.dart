/// Configuração de recebimento do Plano 3 (Atividades em Casa).
///
/// Os valores padrão podem ser trocados diretamente aqui ou na hora do build
/// usando `--dart-define`, por exemplo:
///
/// ```
/// flutter build web --release --base-href /fitness/ \
///   --dart-define=PAYMENT_PIX_KEY=sua-chave-pix \
///   --dart-define=PAYMENT_CARD_CHECKOUT_URL=https://link.mercadopago.com.br/...
/// ```
class PaymentConfig {
  PaymentConfig._();

  /// Nome que aparece na cobrança Pix.
  static const receiverName = String.fromEnvironment(
    'PAYMENT_RECEIVER_NAME',
    defaultValue: 'Thomaz Bevilaqua',
  );

  /// Cidade do recebedor usada no Pix copia e cola.
  static const receiverCity = String.fromEnvironment(
    'PAYMENT_RECEIVER_CITY',
    defaultValue: 'SAO PAULO',
  );

  /// Chave Pix da pessoa que recebe o dinheiro. O valor digitado pelo cliente
  /// cai direto na conta cadastrada dessa chave.
  static const receiverPixKey = String.fromEnvironment(
    'PAYMENT_PIX_KEY',
    defaultValue: 'thomazbvcosta@gmail.com',
  );

  /// Link de pagamento (ex.: Mercado Pago) com opções de cartão de débito e
  /// crédito. Crie o link na conta do recebedor e configure aqui para o
  /// dinheiro cair direto nessa conta.
  static const cardCheckoutUrl = String.fromEnvironment(
    'PAYMENT_CARD_CHECKOUT_URL',
    defaultValue: '',
  );

  /// Link opcional de checkout Pix (ex.: Mercado Pago). Se ficar vazio, o app
  /// mostra a chave Pix e o Pix copia e cola gerados localmente.
  static const pixCheckoutUrl = String.fromEnvironment(
    'PAYMENT_PIX_CHECKOUT_URL',
    defaultValue: '',
  );

  /// Link específico para cartão de débito (opcional; usa [cardCheckoutUrl] se
  /// não for informado).
  static const debitCheckoutUrl = String.fromEnvironment(
    'PAYMENT_DEBIT_CHECKOUT_URL',
    defaultValue: cardCheckoutUrl,
  );

  /// Link específico para cartão de crédito (opcional; usa [cardCheckoutUrl]
  /// se não for informado).
  static const creditCheckoutUrl = String.fromEnvironment(
    'PAYMENT_CREDIT_CHECKOUT_URL',
    defaultValue: cardCheckoutUrl,
  );

  static const price = '0.50';
  static const priceLabel = 'R\$ 0,50';
  static const periodLabel = 'por 6 meses';

  static String checkoutUrlFor(String methodId) {
    switch (methodId) {
      case 'pix':
        return pixCheckoutUrl.trim();
      case 'debit':
        return debitCheckoutUrl.trim();
      case 'credit':
        return creditCheckoutUrl.trim();
      default:
        return '';
    }
  }
}
