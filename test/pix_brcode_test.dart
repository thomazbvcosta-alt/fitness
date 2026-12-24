import 'package:fitness/pix_brcode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gera Pix copia e cola com CRC16 válido e valor configurado', () {
    final payload = buildPixPayload(
      key: 'thomazbvcosta@gmail.com',
      merchantName: 'Thomaz Bevilaqua',
      merchantCity: 'SAO PAULO',
      amount: '0.50',
    );

    expect(payload.startsWith('000201'), isTrue);
    expect(payload, contains('br.gov.bcb.pix'));
    expect(payload, contains('54040.50'));
    expect(payload, contains('5802BR'));
    expect(payload, contains('THOMAZ BEVILAQUA'));
    expect(payload, contains('SAO PAULO'));
    expect(payload.substring(payload.length - 8, payload.length - 4), '6304');

    final withoutCrc = payload.substring(0, payload.length - 4);
    final expectedCrc = pixCrc16(withoutCrc);
    expect(payload.substring(payload.length - 4), expectedCrc);
  });

  test('remove acentos e limita nome e cidade do recebedor', () {
    final payload = buildPixPayload(
      key: 'chave@example.com',
      merchantName: 'João da Conceição',
      merchantCity: 'São José dos Campos',
      amount: '0.50',
    );

    expect(payload, contains('JOAO DA CONCEICAO'));
    expect(payload, contains('SAO JOSE DOS CA'));
    expect(payload, isNot(contains('Ç')));
    expect(payload, isNot(contains('Ã')));
  });
}
