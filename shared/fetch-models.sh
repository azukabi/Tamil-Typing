#!/bin/sh
# Downloads the two translation model files that are too big for GitHub (about 230 MB) and checks them.
set -e
cd "$(dirname "$0")/web/mt"
URL=https://huggingface.co/hari31416/indictrans2-indic-en-dist-200M-ONNX-int8/resolve/a7ecdc0ba73148c6e1d051ca372332471d8aff4f
get() {
  echo "$2  $1" | shasum -a 256 -c - >/dev/null 2>&1 && { echo "$1: already here"; return; }
  curl -fL -o "$1.part" "$URL/$1"
  echo "$2  $1.part" | shasum -a 256 -c - >/dev/null || { rm -f "$1.part"; echo "$1: wrong checksum" >&2; exit 1; }
  mv "$1.part" "$1"; echo "$1: done"
}
get encoder_model.onnx.data 6c402df00dfc45a69607e0231e1e5fd884508b19ca664836c94dd61bfa1ba137
get decoder_shared.onnx.data abe939ce4d60bcbb9744790640188686c8af084083eb50d63bdbb7266a325d9a
