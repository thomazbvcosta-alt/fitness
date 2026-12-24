/// Gera o payload EMV "Pix copia e cola" (BR Code) de uma cobrança estática.
///
/// O pagamento feito com esse código vai diretamente para a chave Pix
/// informada, sem precisar de servidor ou gateway.
String buildPixPayload({
  required String key,
  required String merchantName,
  required String merchantCity,
  required String amount,
  String txid = '***',
}) {
  final normalizedKey = key.trim();
  if (normalizedKey.isEmpty) {
    throw ArgumentError('A chave Pix não pode ficar vazia.');
  }
  final name = _asciiUpper(merchantName, maxLength: 25);
  final city = _asciiUpper(merchantCity, maxLength: 15);
  final txidValue = _sanitizeTxid(txid);
  final normalizedAmount = amount.trim().isEmpty ? '' : amount.trim();
  final amountValue = double.tryParse(normalizedAmount);
  final amountField = amountValue == null
      ? ''
      : _emv('54', amountValue.toStringAsFixed(2));

  final merchantAccount =
      '${_emv('00', 'br.gov.bcb.pix')}${_emv('01', normalizedKey)}';
  final additionalData = _emv('05', txidValue);

  final payload =
      '${_emv('00', '01')}'
      '${_emv('26', merchantAccount)}'
      '${_emv('52', '0000')}'
      '${_emv('53', '986')}'
      '$amountField'
      '${_emv('58', 'BR')}'
      '${_emv('59', name)}'
      '${_emv('60', city)}'
      '${_emv('62', additionalData)}'
      '6304';

  return '$payload${pixCrc16(payload)}';
}

String _emv(String id, String value) {
  final length = value.length.toString().padLeft(2, '0');
  return '$id$length$value';
}

String _sanitizeTxid(String value) {
  final cleaned = _asciiUpper(
    value,
    maxLength: 25,
  ).replaceAll(RegExp(r'[^A-Z0-9]'), '');
  return cleaned.isEmpty ? '***' : cleaned;
}

String _asciiUpper(String value, {required int maxLength}) {
  const replacements = {
    'Á': 'A',
    'À': 'A',
    'Â': 'A',
    'Ã': 'A',
    'Ä': 'A',
    'É': 'E',
    'È': 'E',
    'Ê': 'E',
    'Ë': 'E',
    'Í': 'I',
    'Ì': 'I',
    'Î': 'I',
    'Ï': 'I',
    'Ó': 'O',
    'Ò': 'O',
    'Ô': 'O',
    'Õ': 'O',
    'Ö': 'O',
    'Ú': 'U',
    'Ù': 'U',
    'Û': 'U',
    'Ü': 'U',
    'Ç': 'C',
  };
  final buffer = StringBuffer();
  for (final rune in value.toUpperCase().runes) {
    var char = String.fromCharCode(rune);
    char = replacements[char] ?? char;
    if (RegExp(r'[A-Z0-9 ]').hasMatch(char)) {
      buffer.write(char);
    }
  }
  final result = buffer.toString().trim();
  if (result.length <= maxLength) return result;
  return result.substring(0, maxLength).trim();
}

/// CRC16-CCITT (0xFFFF, polinômio 0x1021), exigido pelo padrão Pix.
String pixCrc16(String value) {
  var crc = 0xFFFF;
  for (final codeUnit in value.codeUnits) {
    crc ^= (codeUnit & 0xFF) << 8;
    for (var bit = 0; bit < 8; bit++) {
      if ((crc & 0x8000) != 0) {
        crc = ((crc << 1) ^ 0x1021) & 0xFFFF;
      } else {
        crc = (crc << 1) & 0xFFFF;
      }
    }
  }
  return crc.toRadixString(16).toUpperCase().padLeft(4, '0');
}
