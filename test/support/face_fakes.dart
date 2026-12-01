import 'package:ponto_terminal/features/activation/application/ports/device_authorization.dart';

/// Token fixo: os testes dos casos de uso não passam pelo T1.
class FakeAuth implements DeviceAuthorization {
  final tokens = <String>[];
  @override
  Future<T> authorized<T>(Future<T> Function(String accessToken) call) {
    tokens.add('tok');
    return call('tok');
  }
}
