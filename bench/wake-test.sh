#!/usr/bin/env bash
echo "asleep, container RAM: $(podman stats --no-stream --format '{{.MemUsage}}' llm-lab-llama)"
s=$(date +%s)
curl -s localhost:8080/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"qwen3.5-9b","messages":[{"role":"user","content":"Reply with the word ok"}],"max_tokens":50,"chat_template_kwargs":{"enable_thinking":false}}' \
  | python3 -c 'import json,sys; print("reply:", json.load(sys.stdin)["choices"][0]["message"]["content"].strip())'
echo "wake + reply took $(( $(date +%s) - s ))s; awake RAM: $(podman stats --no-stream --format '{{.MemUsage}}' llm-lab-llama)"
