import 'dart:convert';

/// JSON canônico: chaves ordenadas recursivamente, sem espaços.
///
/// Usado para o hash de integridade do evento. Qualquer mudança aqui altera
/// hashes já gravados, portanto exige nova `contractVersion`.
String canonicalJson(Object? value) => jsonEncode(_normalize(value));

Object? _normalize(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((k) => k as String).toList()..sort();
    return {for (final k in keys) k: _normalize(value[k])};
  }
  if (value is List) return value.map(_normalize).toList();
  if (value is double && (value.isNaN || value.isInfinite)) {
    throw ArgumentError('Número não representável em JSON: $value');
  }
  return value;
}
