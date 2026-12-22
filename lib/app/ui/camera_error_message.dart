/// Texto para a tela quando o navegador não entrega a câmera, pelo nome do
/// erro do `getUserMedia` (DOMException.name).
String browserCameraError(String name) => switch (name) {
      'NotAllowedError' => 'Permita o uso da câmera no navegador.',
      'SecurityError' => 'Abra o terminal pelo endereço com https para usar a câmera.',
      'NotReadableError' => 'A câmera está em uso por outro programa. Feche-o e recarregue a página.',
      _ => 'Câmera indisponível ($name).',
    };
