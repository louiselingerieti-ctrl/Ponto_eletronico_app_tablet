import 'package:flutter_test/flutter_test.dart';
import 'package:ponto_terminal/app/ui/camera_error_message.dart';

void main() {
  test('câmera do navegador: permissão negada pede para permitir; os outros erros dizem qual foi', () {
    expect(browserCameraError('NotAllowedError'), 'Permita o uso da câmera no navegador.');
    expect(browserCameraError('SecurityError'), 'Abra o terminal pelo endereço com https para usar a câmera.');
    expect(browserCameraError('NotReadableError'), 'A câmera está em uso por outro programa. Feche-o e recarregue a página.');
    expect(browserCameraError('NotFoundError'), 'Câmera indisponível (NotFoundError).');
    expect(browserCameraError('AbortError'), 'Câmera indisponível (AbortError).');
  });
}
