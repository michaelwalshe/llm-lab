#!/usr/bin/env bash
# Check that sleep-idle-seconds frees GPU memory in router mode.
cd ~/llm-lab
podman restart llm-lab-llama >/dev/null
until curl -sf localhost:8080/health >/dev/null; do sleep 2; done
gpu() { nvidia-smi --query-gpu=memory.used --format=csv,noheader; }
state() { curl -s localhost:8080/v1/models | python3 -c 'import json,sys; print([(m["id"], m.get("status",{}).get("value")) for m in json.load(sys.stdin)["data"]])'; }
echo "before load: $(gpu)"
curl -s localhost:8080/v1/chat/completions -H 'Content-Type: application/json' \
  -d '{"model":"qwen3.5-9b","messages":[{"role":"user","content":"Say hi"}],"max_tokens":200,"chat_template_kwargs":{"enable_thinking":false}}' >/dev/null
echo "after request: $(gpu)  $(state)"
for t in 30 60 90 120; do sleep 30; echo "t+${t}s: $(gpu)  $(state)"; done
podman logs --since 3m llm-lab-llama 2>&1 | grep -iE 'sleep|idle|unload|wak' | tail -8
