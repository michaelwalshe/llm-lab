"""Smoke test a model on the local llama-server: chat, tool call, Anthropic API.
Usage: python3 smoke-test.py <model-id>
"""
import json, sys, time, urllib.request

BASE = "http://localhost:8080"
MODEL = sys.argv[1]


def post(path, body, headers=None):
    req = urllib.request.Request(BASE + path, data=json.dumps(body).encode(),
                                 headers={"Content-Type": "application/json", **(headers or {})})
    t0 = time.time()
    resp = json.load(urllib.request.urlopen(req, timeout=900))
    return resp, time.time() - t0


# 1. Plain chat (first call also loads the model)
r, dt = post("/v1/chat/completions", {"model": MODEL, "max_tokens": 1024, "messages": [
    {"role": "user", "content": "In one sentence: what is a mixture-of-experts model?"}]})
msg = r["choices"][0]["message"]
print(f"[chat] {dt:.0f}s (incl. load)\n  {msg['content'].strip()[:300]}")
t = r.get("timings", {})
if t:
    print(f"  generation {t.get('predicted_per_second', 0):.1f} tok/s")

# 2. Tool call (OpenAI format) - the thing agents depend on
tools = [{"type": "function", "function": {
    "name": "read_file", "description": "Read a file from the workspace",
    "parameters": {"type": "object", "properties": {"path": {"type": "string"}}, "required": ["path"]}}}]
r, dt = post("/v1/chat/completions", {"model": MODEL, "max_tokens": 1024, "tools": tools, "messages": [
    {"role": "user", "content": "Open README.md and tell me what the project does."}]})
calls = r["choices"][0]["message"].get("tool_calls") or []
print(f"[tool call] {dt:.0f}s -> " + (", ".join(f"{c['function']['name']}({c['function']['arguments']})" for c in calls)
                                    if calls else "NO TOOL CALL"))

# 3. Anthropic Messages API (what Claude Code sends)
r, dt = post("/v1/messages", {"model": MODEL, "max_tokens": 1024, "messages": [
    {"role": "user", "content": "Reply with exactly: anthropic endpoint ok"}]},
    headers={"x-api-key": "local", "anthropic-version": "2023-06-01"})
text = " ".join(b.get("text", "") for b in r.get("content", []) if b.get("type") == "text")
print(f"[anthropic api] {dt:.0f}s -> {text.strip()[:100]}")
