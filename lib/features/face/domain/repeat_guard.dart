import 'face_policy.dart';

/// Último ponto gravado de uma pessoa neste terminal (em memória; o livro local cobre o reinício).
class RecentPunch {
  const RecentPunch({required this.personId, required this.displayName, required this.at});
  final String personId;
  final String displayName;
  final DateTime at;
}

/// Antirrepetição: a mesma pessoa reconhecida de novo em menos de [window]
/// não grava outro ponto; a tela só mostra o último.
///
/// Usa a diferença absoluta: se o relógio do tablet voltar muito, a pessoa não
/// fica presa (o servidor ainda recusa ponto do terminal a menos de 5 min).
class RepeatGuard {
  RepeatGuard({this.window = FacePolicy.repeatWindow});
  final Duration window;
  final _last = <String, RecentPunch>{};

  RecentPunch? recent(String personId, DateTime now) {
    final p = _last[personId];
    if (p == null) return null;
    if (now.difference(p.at).abs() < window) return p;
    _last.remove(personId);
    return null;
  }

  void remember(RecentPunch punch) {
    _last[punch.personId] = punch;
    // Memória limitada: um terminal não precisa lembrar de quem bateu há horas.
    if (_last.length > 500) _last.remove(_last.keys.first);
  }
}
