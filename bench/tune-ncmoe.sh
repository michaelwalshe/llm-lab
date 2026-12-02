#!/usr/bin/env bash
# Sweep --n-cpu-moe for a MoE model and record prompt/generation speed + VRAM.
# Usage: tune-ncmoe.sh <model.gguf> <ctx> <ncmoe values...>
set -uo pipefail
MODEL="$1"; CTX="$2"; shift 2
IMG=ghcr.io/ggml-org/llama.cpp:server-cuda
PORT=8099
OUT=~/llm-lab/bench/ncmoe-$(basename "$MODEL" .gguf).tsv
# ~2k token prompt: repeated code so prompt processing speed is measurable
PROMPT=$(python3 -c 'print("def add(a, b):\n    return a + b\n\n" * 220 + "# Write a Python function that parses ISO 8601 dates.\n")')

echo -e "ncmoe\tctx\tvram_mib\tprompt_tok\tprompt_tps\tgen_tok\tgen_tps" | tee "$OUT"
for N in "$@"; do
  podman rm -f llm-tune >/dev/null 2>&1
  podman run -d --name llm-tune --device nvidia.com/gpu=all --security-opt=label=disable \
    -v ~/llm-lab/models:/models:ro -p 127.0.0.1:$PORT:8080 $IMG \
    -m "/models/$MODEL" -c "$CTX" --n-cpu-moe "$N" -ngl 99 --fit off \
    -fa on -ctk q8_0 -ctv q8_0 --host 0.0.0.0 --port 8080 >/dev/null
  for i in $(seq 1 120); do
    curl -sf localhost:$PORT/health >/dev/null && break
    podman ps --format '{{.Names}}' | grep -q llm-tune || break
    sleep 2
  done
  if ! curl -sf localhost:$PORT/health >/dev/null; then
    echo -e "$N\t$CTX\tFAILED (likely out of VRAM)" | tee -a "$OUT"
    podman logs llm-tune 2>&1 | grep -iE "out of memory|error" | tail -2
    continue
  fi
  VRAM=$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits)
  # warm-up, then measured run
  curl -s localhost:$PORT/completion -d '{"prompt":"Hello","n_predict":8}' >/dev/null
  python3 - "$PROMPT" "$PORT" "$N" "$CTX" "$VRAM" <<'PY' | tee -a "$OUT"
import json, sys, urllib.request
prompt, port, n, ctx, vram = sys.argv[1:]
req = urllib.request.Request(f"http://localhost:{port}/completion",
    data=json.dumps({"prompt": prompt, "n_predict": 256, "cache_prompt": False}).encode(),
    headers={"Content-Type": "application/json"})
t = json.load(urllib.request.urlopen(req, timeout=600))["timings"]
print(f"{n}\t{ctx}\t{vram}\t{t['prompt_n']}\t{t['prompt_per_second']:.1f}\t{t['predicted_n']}\t{t['predicted_per_second']:.1f}")
PY
done
podman rm -f llm-tune >/dev/null 2>&1
echo "Saved: $OUT"
