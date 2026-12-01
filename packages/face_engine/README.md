# face_engine

Motor de reconhecimento facial do terminal, **no aparelho, sem nuvem e sem licença paga**.

| Etapa | Peça | Licença |
|---|---|---|
| Achar o rosto e os 5 pontos | YuNet 2023mar, OpenCV Zoo, no ONNX Runtime Android | MIT / MIT |
| Ângulo da cabeça | estimado pelos 5 pontos (`estimateHeadPose`, a calibrar) | nosso |
| Prova de vida ativa (virar o rosto) | `LivenessCheck` (Dart puro) | nosso |
| Vetor do rosto (128 números) | SFace, OpenCV Zoo, no ONNX Runtime Android | Apache-2.0 / MIT |
| Comparação 1:N e limiar | `Gallery`, `Identification.decide` (Dart puro) | nosso |

Fidelidade ao OpenCV:

- detecção igual à de `FaceDetectorYN` (`face_detect.cpp`): entrada BGR 0–255, sobra preta embaixo e à direita, strides 8/16/32,
  nota = √(cls·obj), NMS com limiar 0,3. O modelo oficial tem entrada **fixa** 640×640, por isso o quadro é encaixado com escala uniforme;
- alinhamento pelos 5 pontos de `FaceRecognizerSF.alignCrop` (mesmos destinos 112×112), entrada RGB 0–255 e comparação por cosseno
  (limiar de referência 0,363). O limiar para 1:N é medido no laboratório.

O YuNet **não** informa se o olho está aberto, nem acompanha o rosto entre quadros. Por isso a prova de "piscar" não existe nesta versão,
e a prova de vida confere se é o mesmo rosto pela continuidade da posição.

Os modelos `.onnx` não ficam no git: `tools/fetch_models.sh` baixa da fonte oficial e confere o SHA-256.
