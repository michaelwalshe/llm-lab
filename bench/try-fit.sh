#!/usr/bin/env bash
# Let llama.cpp's --fit pick the GPU/CPU split, then measure speed (3 runs).
# Usage: try-fit.sh <model.gguf> <ctx> [fit-target MiB]
set -uo pipefail
MODEL="$1"; CTX="$2"; MARGIN="${3:-1024}"
PORT=8099
podman rm -f llm-tune >/dev/null 2>&1
podman run -d --name llm-tune --device nvidia.com/gpu=all --security-opt=label=disable \
  -v ~/llm-lab/models:/models:ro -p 127.0.0.1:$PORT:8080 ghcr.io/ggml-org/llama.cpp:server-cuda \
  -m "/models/$MODEL" -c "$CTX" --fit on --fit-target "$MARGIN" \
  -fa on -ctk q8_0 -ctv q8_0 --host 0.0.0.0 --port 8080 >/dev/null
for i in $(seq 1 120); do curl -sf localhost:$PORT/health >/dev/null && break; sleep 2; done
echo "--- fit decisions:"; podman logs llm-tune 2>&1 | grep -iE "fit|n_cpu_moe|offloaded|CUDA0 model buffer|KV" | head -15
echo "--- VRAM used: $(nvidia-smi --query-gpu=memory.used --format=csv,noheader)"
PROMPT=$(python3 -c 'print("def add(a, b):\n    return a + b\n\n" * 220 + "# Write a Python function that parses ISO 8601 dates.\n")')
curl -s localhost:$PORT/completion -d '{"prompt":"Hello","n_predict":8}' >/dev/null
for run in 1 2 3; do
python3 - "$PROMPT" "$PORT" <<'PY'
import json, sys, urllib.request
prompt, port = sys.argv[1:]
req = urllib.request.Request(f"http://localhost:{port}/completion",
    data=json.dumps({"prompt": prompt, "n_predict": 256, "cache_prompt": False}).encode(),
    headers={"Content-Type": "application/json"})
t = json.load(urllib.request.urlopen(req, timeout=600))["timings"]
print(f"prompt {t['prompt_per_second']:.0f} tok/s, generation {t['predicted_per_second']:.1f} tok/s")
PY
done
podman rm -f llm-tune >/dev/null 2>&1
