import 'ports/device_api.dart';
import 'ports/device_profile_store.dart';

/// O que a tela pública do terminal mostra. Cada estado tem uma tela.
sealed class TerminalState {
  const TerminalState();
}

/// Ainda não ativado: pedir o código.
final class NeedsActivation extends TerminalState {
  const NeedsActivation();
}

enum ActivationStep { creatingKey, verifyingCode, downloadingConfig }

final class Activating extends TerminalState {
  const Activating(this.step);
  final ActivationStep step;
}

enum ActivationError { invalidCode, network, rateLimited, scopeInactive, unexpected }

final class ActivationFailed extends TerminalState {
  const ActivationFailed(this.error, {this.retryAfter, this.requestId});
  final ActivationError error;
  final Duration? retryAfter;
  final String? requestId;
}

/// Ativado. [online] = a última tentativa de falar com o servidor deu certo.
final class Ready extends TerminalState {
  const Ready({required this.profile, required this.online, required this.pendingCount, required this.clockQuality});
  final DeviceProfile profile;
  final bool online;
  final int pendingCount;
  final String clockQuality;
}

enum BlockedReason { suspended, scopeInactive, revoked }

/// O servidor bloqueou o terminal. Suspenso e escopo desativado voltam sozinhos.
final class Blocked extends TerminalState {
  const Blocked(this.reason, this.profile);
  final BlockedReason reason;
  final DeviceProfile? profile;
}

/// O terminal não pode seguir com segurança; [code] vai para o suporte.
final class Maintenance extends TerminalState {
  const Maintenance(this.code);
  final String code;
}

ActivationError activationErrorOf(DeviceApiFailure f) => switch (f.kind) {
      DeviceApiFailureKind.invalidCode => ActivationError.invalidCode,
      DeviceApiFailureKind.network => ActivationError.network,
      DeviceApiFailureKind.rateLimited => ActivationError.rateLimited,
      DeviceApiFailureKind.scopeInactive => ActivationError.scopeInactive,
      _ => ActivationError.unexpected,
    };
