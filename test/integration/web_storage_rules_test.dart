import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/infrastructure/database/web_storage_rules.dart';

void main() {
  test('tabela de decisão do banco no navegador (sem chave: só existe/inicializado)', () {
    expect(decideWebStorage(exists: false, initialized: false), WebStorageAction.create);
    expect(decideWebStorage(exists: false, initialized: true), WebStorageAction.blockMissing, reason: 'já houve banco e sumiu: pode ter batida perdida, não recria calado');
    expect(decideWebStorage(exists: true, initialized: false), WebStorageAction.recreate, reason: 'criação interrompida antes de qualquer batida');
    expect(decideWebStorage(exists: true, initialized: true), WebStorageAction.open);
  });

  test('armazenamento só em memória bloqueia (janela anônima): batida sumiria ao fechar', () {
    expect(isVolatileStorage('inMemory'), isTrue);
    for (final ok in ['opfsShared', 'opfsLocks', 'sharedIndexedDb', 'unsafeIndexedDb']) {
      expect(isVolatileStorage(ok), isFalse, reason: ok);
    }
  });
}
