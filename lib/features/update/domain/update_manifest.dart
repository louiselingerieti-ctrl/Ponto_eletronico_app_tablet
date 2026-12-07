/// O que a release oficial diz sobre a versão nova (arquivo `update.json`
/// anexado à release do GitHub). O APK é conferido por este SHA-256 antes de
/// ir para o instalador do Android, que ainda confere a assinatura.
class UpdateManifest {
  const UpdateManifest({required this.versionCode, required this.versionName, required this.apkUrl, required this.sha256, required this.sizeBytes});

  /// Número do build (o `+N` do pubspec). Só sobe.
  final int versionCode;
  final String versionName;
  final Uri apkUrl;

  /// SHA-256 do APK, 64 caracteres hexadecimais minúsculos.
  final String sha256;
  final int sizeBytes;

  /// Teto de tamanho aceito (o APK tem ~200 MB).
  static const maxBytes = 400 * 1024 * 1024;

  static final _hex64 = RegExp(r'^[0-9a-f]{64}$');

  /// Lê o `update.json`. [assetUrl] acha o endereço do APK pelo nome do anexo
  /// da MESMA release; null quando falta algo ou vem fora do formato.
  static UpdateManifest? fromJson(Object? json, Uri? Function(String assetName) assetUrl) {
    if (json is! Map) return null;
    final code = json['versionCode'], name = json['versionName'], apk = json['apk'], sha = json['sha256'], size = json['sizeBytes'];
    if (code is! int || code < 1) return null;
    if (name is! String || name.isEmpty || name.length > 40) return null;
    if (apk is! String || apk.isEmpty) return null;
    if (sha is! String || !_hex64.hasMatch(sha)) return null;
    if (size is! int || size < 1 || size > maxBytes) return null;
    final url = assetUrl(apk);
    if (url == null) return null;
    return UpdateManifest(versionCode: code, versionName: name, apkUrl: url, sha256: sha, sizeBytes: size);
  }

  @override
  String toString() => 'UpdateManifest($versionName+$versionCode)';
}

/// O `+N` de `0.5.4+24`; null sem build.
int? buildNumberOf(String appVersion) {
  final i = appVersion.indexOf('+');
  return i < 0 ? null : int.tryParse(appVersion.substring(i + 1));
}
