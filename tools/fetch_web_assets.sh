#!/usr/bin/env bash
# Baixa os arquivos da VERSÃO WEB do terminal e confere o SHA-256:
#  - sqlite3.wasm (sqlite3.dart 3.9.1, MIT) e drift_worker.js (drift 2.35.4, MIT):
#    o banco do terminal no navegador;
#  - onnxruntime-web 1.31.1 (MIT), a mesma versão do backend: a detecção do
#    rosto na foto do ponto por código.
# Destino: web/ (fora do git). Só é usado na preparação do build web, com rede;
# o site não busca nada fora do próprio endereço.
# Arquivo já presente é só conferido (sha errado = falha; apague e rode de novo).
#
# --selftest: baixa também a foto do autoteste da detecção (retrato oficial da
# NASA, domínio público, Wikimedia Commons "Neil_Armstrong_pose.jpg") para
# test_web/assets/ (fora do git). Nunca foto de funcionário.
set -eu
root="$(cd "$(dirname "$0")/.." && pwd)"
web="$root/web"

sqlite3_wasm=e7451780e78c56ff864fe9317a0fbcd6aeb2e8de3beba7f5efd963202f7ec3d9
drift_worker=48c950cd8e3bc3cddb34816c860e228be8832bef07a297c27e9907c057ff8162
ort_tgz=bdccdb9fbb9ab537247c0c734e9b1d2b1b338b4f2a09faa58f0dc1cfa27c312c
ort_min_js=b8a78c408c40da65fdc8ba0846f7b2948e92a4c6d6b23cc8e4165e428ad95443
ort_wasm=4b884c203b0fa48d057be3332c65513ff85aa3c5bddd6946acc0fab7ecda001d
ort_mjs=30ed0b5cd1182ede931fea448afb567d4dc705ec957af09f108a2be5f770dac3

check() { (cd "$(dirname "$1")" && echo "$2  $(basename "$1")" | sha256sum -c - >/dev/null) || { echo "SHA-256 errado: $1" >&2; exit 1; }; }
fetch() {
  local url=$1 dest=$2 sha=$3
  mkdir -p "$(dirname "$dest")"
  if [ ! -f "$dest" ]; then curl -sSfL -A "ponto-terminal-build/1.0" -o "$dest" "$url"; fi
  check "$dest" "$sha"
}

fetch https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.9.1/sqlite3.wasm "$web/sqlite3.wasm" "$sqlite3_wasm"
fetch https://github.com/simolus3/drift/releases/download/drift-2.35.4/drift_worker.js "$web/drift_worker.js" "$drift_worker"

ort="$web/ort"
if [ ! -f "$ort/ort.wasm.min.js" ] || [ ! -f "$ort/ort-wasm-simd-threaded.wasm" ] || [ ! -f "$ort/ort-wasm-simd-threaded.mjs" ]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  fetch https://registry.npmjs.org/onnxruntime-web/-/onnxruntime-web-1.31.1.tgz "$tmp/ort.tgz" "$ort_tgz"
  tar -xzf "$tmp/ort.tgz" -C "$tmp" package/dist/ort.wasm.min.js package/dist/ort-wasm-simd-threaded.wasm package/dist/ort-wasm-simd-threaded.mjs
  mkdir -p "$ort"
  cp "$tmp"/package/dist/ort.wasm.min.js "$tmp"/package/dist/ort-wasm-simd-threaded.wasm "$tmp"/package/dist/ort-wasm-simd-threaded.mjs "$ort/"
fi
check "$ort/ort.wasm.min.js" "$ort_min_js"
check "$ort/ort-wasm-simd-threaded.wasm" "$ort_wasm"
check "$ort/ort-wasm-simd-threaded.mjs" "$ort_mjs"
echo "web: arquivos ok em web/ (sqlite3.wasm, drift_worker.js, ort/)"

if [ "${1:-}" = "--selftest" ]; then
  fetch https://upload.wikimedia.org/wikipedia/commons/0/0d/Neil_Armstrong_pose.jpg "$root/test_web/assets/face-nasa.jpg" 2acf38e1ed3f9502daedb95cecdd4f69f1626f62241e4ce42a2ba3979b93dee0
  echo "autoteste: foto ok em test_web/assets/face-nasa.jpg"
fi
