#!/usr/bin/env bash
# Download the lab's GGUF models from Hugging Face (resumable: rerun to continue).
set -euo pipefail
cd "$(dirname "$0")/../models"

MODELS=(
  "unsloth/Qwen3.6-35B-A3B-GGUF Qwen3.6-35B-A3B-UD-IQ4_XS.gguf"   # main: MoE, experts in RAM (17.7GB)
  "unsloth/Qwen3.5-9B-GGUF Qwen3.5-9B-Q4_K_M.gguf"                # fast: fits fully in 8GB VRAM (5.7GB)
)

for entry in "${MODELS[@]}"; do
  read -r repo file <<<"$entry"
  echo "==> $file"
  curl -fSL --retry 5 -C - -o "$file" "https://huggingface.co/$repo/resolve/main/$file?download=true"
done
ls -lh
