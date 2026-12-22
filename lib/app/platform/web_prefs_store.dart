import 'package:web/web.dart' as web;

import '../../shared/storage/prefs_store.dart';

/// Preferências do terminal web no localStorage do site (prefixo `ponto.`).
class WebPrefsStore implements PrefsStore {
  const WebPrefsStore();
  static const _prefix = 'ponto.';

  @override
  Future<String?> read(String name) async => web.window.localStorage.getItem('$_prefix$name');

  @override
  Future<void> write(String name, String value) async => web.window.localStorage.setItem('$_prefix$name', value);
}
