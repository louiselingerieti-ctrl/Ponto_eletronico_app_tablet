import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/platform/browser_label.dart';

void main() {
  test('reconhece os navegadores comuns pelo userAgent, só com a versão principal', () {
    expect(browserLabel('Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.6778.86 Safari/537.36'), 'Chrome 131');
    expect(browserLabel('Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36 Edg/131.0.2903.70'), 'Edge 131');
    expect(browserLabel('Mozilla/5.0 (Linux; Android 14; SM-X200) AppleWebKit/537.36 (KHTML, like Gecko) SamsungBrowser/26.0 Chrome/122.0.0.0 Safari/537.36'), 'Samsung Internet 26');
    expect(browserLabel('Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:133.0) Gecko/20100101 Firefox/133.0'), 'Firefox 133');
    expect(browserLabel('Mozilla/5.0 (iPad; CPU OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1'), 'Safari 17.4');
    expect(browserLabel('Mozilla/5.0 (iPad; CPU OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/131.0.6778.73 Mobile/15E148 Safari/604.1'), 'Chrome 131');
    expect(browserLabel('Mozilla/5.0 (Windows NT 10.0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36 OPR/115.0.0.0'), 'Opera 115');
  });

  test('desconhecido: o próprio userAgent, cortado em 120; vazio = null', () {
    final odd = 'CustomKiosk/1.0 ${'x' * 200}';
    expect(browserLabel(odd), odd.substring(0, 120));
    expect(browserLabel(''), isNull);
    expect(browserLabel('   '), isNull);
  });
}
