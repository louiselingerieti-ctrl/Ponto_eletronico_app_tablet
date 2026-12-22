/// Nome curto do navegador para a tela Terminais do portal ("Chrome 131",
/// "Safari 17.4"). A ordem importa: Edge, Opera e Samsung também dizem "Chrome",
/// e quase todos dizem "Safari". Desconhecido: o userAgent, cortado em 120.
String? browserLabel(String userAgent) {
  final ua = userAgent.trim();
  if (ua.isEmpty) return null;
  const rules = [
    ('Edge', r'Edg(?:e|A|iOS)?/(\d+)'),
    ('Opera', r'OPR/(\d+)'),
    ('Samsung Internet', r'SamsungBrowser/(\d+)'),
    ('Firefox', r'(?:Firefox|FxiOS)/(\d+)'),
    ('Chrome', r'(?:Chrome|CriOS)/(\d+)'),
    ('Safari', r'Version/(\d+(?:\.\d+)?).*Safari/'),
  ];
  for (final (name, pattern) in rules) {
    final m = RegExp(pattern).firstMatch(ua);
    if (m != null) return '$name ${m.group(1)}';
  }
  return ua.length > 120 ? ua.substring(0, 120) : ua;
}
