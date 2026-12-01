import 'dart:math' as math;
import 'dart:typed_data';

/// Vetor do rosto devolvido pelo SFace (128 números), já normalizado (norma 1).
class FaceVector {
  FaceVector._(this.values);

  factory FaceVector.normalized(List<double> raw) {
    if (raw.length != 128) throw ArgumentError('SFace devolve 128 números (recebido: ${raw.length}).');
    var n = 0.0;
    for (final v in raw) {
      n += v * v;
    }
    n = math.sqrt(n);
    if (n < 1e-9) throw ArgumentError('Vetor nulo: imagem sem rosto?');
    return FaceVector._(Float32List.fromList([for (final v in raw) v / n]));
  }

  final Float32List values;

  /// Semelhança de cosseno (como `FaceRecognizerSF.match` com FR_COSINE).
  double cosine(FaceVector o) {
    var s = 0.0;
    for (var i = 0; i < values.length; i++) {
      s += values[i] * o.values[i];
    }
    return s;
  }

  /// Média normalizada de várias amostras da mesma pessoa.
  static FaceVector mean(List<FaceVector> samples) {
    if (samples.isEmpty) throw ArgumentError('Sem amostras.');
    final acc = List<double>.filled(128, 0);
    for (final s in samples) {
      for (var i = 0; i < 128; i++) {
        acc[i] += s.values[i];
      }
    }
    return FaceVector.normalized(acc);
  }

  List<double> toList() => values.toList();
}

/// Limiar de referência do OpenCV para o SFace (cosseno). A prova de conceito
/// mede o limiar certo para 1:N com o tablet e a luz reais.
const sfaceReferenceThreshold = 0.363;

class Candidate {
  const Candidate(this.personId, this.score);
  final String personId;
  final double score;
}

class Identification {
  const Identification({required this.ranking});

  /// Todas as pessoas cadastradas, da mais parecida para a menos.
  final List<Candidate> ranking;

  Candidate? get best => ranking.isEmpty ? null : ranking.first;
  Candidate? get second => ranking.length < 2 ? null : ranking[1];

  /// Reconhece só se o melhor passa do limiar E se destaca do segundo pela
  /// margem (evita confundir duas pessoas parecidas). `null` = não reconheceu.
  String? decide({required double threshold, double margin = 0.05}) {
    final b = best;
    if (b == null || b.score < threshold) return null;
    final s = second;
    if (s != null && b.score - s.score < margin) return null;
    return b.personId;
  }
}

/// Rostos cadastrados de UM estabelecimento (1:N no próprio tablet).
class Gallery {
  final _samples = <String, List<FaceVector>>{};

  Iterable<String> get people => _samples.keys;
  int samplesOf(String personId) => _samples[personId]?.length ?? 0;

  void enroll(String personId, List<FaceVector> samples) {
    if (samples.isEmpty) throw ArgumentError('Cadastro sem amostras.');
    _samples[personId] = List.unmodifiable(samples);
  }

  void remove(String personId) => _samples.remove(personId);
  void clear() => _samples.clear();

  Map<String, List<FaceVector>> get all => Map.unmodifiable(_samples);

  /// Nota de cada pessoa = a maior semelhança entre a consulta e as amostras dela.
  Identification identify(FaceVector query) {
    final ranking = [
      for (final MapEntry(key: id, value: samples) in _samples.entries) Candidate(id, samples.map(query.cosine).reduce(math.max)),
    ]..sort((a, b) => b.score.compareTo(a.score));
    return Identification(ranking: ranking);
  }
}
