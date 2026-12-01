#!/usr/bin/env bash
# Baixa os modelos oficiais do OpenCV Zoo e confere o SHA-256:
#  - SFace 2021dec fp32 (vetor do rosto), Apache-2.0;
#  - YuNet 2023mar (detecção do rosto), MIT.
# Destinos:
#  - assets/models/ do app do terminal (YuNet + SFace fp32 + licenças);
#  - tools/face_lab/assets/models/ do laboratório, só se a pasta tools/face_lab
#    existir (o laboratório também usa o SFace int8).
# Os .onnx ficam fora do git (~39 MB no app); as licenças entram no git.
# Só é usado na preparação, com rede; o app não baixa nada.
# Arquivo já presente é só conferido (sha errado = falha; apague e rode de novo).
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
sface=https://huggingface.co/opencv/face_recognition_sface/resolve/main
yunet=https://huggingface.co/opencv/face_detection_yunet/resolve/main
sface_fp32=0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79
sface_int8=2b0e941e6f16cc048c20aee0c8e31f569118f65d702914540f7bfdc14048d78a
yunet_2023mar=8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4

fetch() {
  local dir=$1 base=$2 file=$3 sha=$4
  mkdir -p "$dir"
  if [ ! -f "$dir/$file" ]; then curl -sSfL -o "$dir/$file" "$base/$file"; fi
  (cd "$dir" && echo "$sha  $file" | sha256sum -c -)
}
licenses() {
  local dir=$1
  if [ ! -f "$dir/SFACE-LICENSE.txt" ]; then curl -sSfL -o "$dir/SFACE-LICENSE.txt" "$sface/LICENSE"; fi
  if [ ! -f "$dir/YUNET-LICENSE.txt" ]; then curl -sSfL -o "$dir/YUNET-LICENSE.txt" "$yunet/LICENSE"; fi
}

app="$root/assets/models"
fetch "$app" "$yunet" face_detection_yunet_2023mar.onnx "$yunet_2023mar"
fetch "$app" "$sface" face_recognition_sface_2021dec.onnx "$sface_fp32"
licenses "$app"
echo "app: modelos ok em assets/models/"

if [ -d "$root/tools/face_lab" ]; then
  lab="$root/tools/face_lab/assets/models"
  fetch "$lab" "$yunet" face_detection_yunet_2023mar.onnx "$yunet_2023mar"
  fetch "$lab" "$sface" face_recognition_sface_2021dec.onnx "$sface_fp32"
  fetch "$lab" "$sface" face_recognition_sface_2021dec_int8.onnx "$sface_int8"
  licenses "$lab"
  echo "laboratório: modelos ok em tools/face_lab/assets/models/"
fi
