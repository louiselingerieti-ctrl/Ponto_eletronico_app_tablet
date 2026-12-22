import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../../application/ports/device_key.dart';
import '../../domain/device_assertion.dart';
import 'web_key_store.dart';

/// Chave do terminal no navegador: par P-256 do WebCrypto criado NÃO
/// exportável e guardado no IndexedDB do site. A privada nunca vira bytes
/// que o código possa ler; só a pública vai ao servidor na ativação.
/// Não há hardware seguro garantido no navegador: `hardwareBacked` é sempre
/// `false`, e isso vira incidente como no Android sem TEE.
class WebCryptoDeviceKey implements DeviceKey {
  WebCryptoDeviceKey({String database = 'ponto-terminal-keys'}) : _store = WebKeyStore(database);
  final WebKeyStore _store;
  static const entry = 'device';

  Future<JSObject>? _pair;

  web.SubtleCrypto get _subtle => web.window.crypto.subtle;

  Future<JSObject> _loadOrCreate() async {
    final existing = await _store.read(entry);
    if (existing != null) return existing as JSObject;
    final created = (await _subtle
        .generateKey({'name': 'ECDSA', 'namedCurve': 'P-256'}.jsify()!, false, ['sign'.toJS, 'verify'.toJS].toJS)
        .toDart) as JSObject;
    if (await _store.addIfAbsent(entry, created)) return created;
    return (await _store.read(entry)) as JSObject; // outra chamada gravou antes: vale a dela
  }

  Future<JSObject> _keys() => _pair ??= _loadOrCreate().catchError((Object e) {
        _pair = null; // falhou (ex.: IndexedDB ocupado): a próxima chamada tenta de novo
        throw e;
      });

  @override
  Future<DeviceKeyInfo> ensure() async {
    final pair = await _keys();
    final jwk = (await _subtle.exportKey('jwk', pair.getProperty<web.CryptoKey>('publicKey'.toJS)).toDart) as web.JsonWebKey;
    return DeviceKeyInfo(publicKey: PublicJwk(x: jwk.x, y: jwk.y), hardwareBacked: false);
  }

  /// O WebCrypto já devolve ECDSA em r‖s (IEEE P1363), o formato do JWS.
  @override
  Future<Uint8List> sign(Uint8List data) async {
    final pair = await _keys();
    final sig = (await _subtle
        .sign({'name': 'ECDSA', 'hash': 'SHA-256'}.jsify()!, pair.getProperty<web.CryptoKey>('privateKey'.toJS), data.toJS)
        .toDart) as JSArrayBuffer;
    return sig.toDart.asUint8List();
  }
}
