#!/usr/bin/env bash
# pi smoke test: list local models, then a small tool-using task in a scratch dir.
set -uo pipefail
export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh" >/dev/null
export LLAMA_BASE_URL=http://127.0.0.1:8080
MODEL="${1:-qwen3.6-35b-a3b}"

echo "--- models pi can see:"
pi --list-models local 2>&1 | head -10

D=$(mktemp -d ~/llm-lab/workspace/pi-smoke-XXXX); cd "$D"
echo "--- task in $D with $MODEL"
start=$(date +%s)
timeout 900 pi --no-session --provider local --model "$MODEL" -p \
  "Create fizzbuzz.py that prints FizzBuzz for 1..15, run it with python3, and reply with only the last 3 lines of its output." 2>&1 | tail -15
echo "--- took $(( $(date +%s) - start ))s; files:"; ls -la "$D"
