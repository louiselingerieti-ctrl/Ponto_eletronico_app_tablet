#!/usr/bin/env bash
# Gera .zst e .gz ao lado dos arquivos grandes do build web. O Caddy entrega
# esses prontos (file_server precompressed) em vez de comprimir a cada acesso.
# Rodar por último, com a pasta já final: bash tools/compress_web.sh build/web
set -euo pipefail
dir="${1:?uso: compress_web.sh <pasta do build>}"
find "$dir" -type f -size +1k \( -name '*.js' -o -name '*.mjs' -o -name '*.wasm' -o -name '*.json' -o -name '*.ttf' -o -name '*.otf' -o -name '*.onnx' \) -print0 \
  | xargs -0 -r -P "$(nproc)" -I{} sh -c 'zstd -q -f -19 "$1" -o "$1.zst" && gzip -9 -k -f "$1"' _ {}
test -s "$dir/main.dart.js.zst" && test -s "$dir/main.dart.js.gz"
