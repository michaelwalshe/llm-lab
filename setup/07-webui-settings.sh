#!/usr/bin/env bash
# Write Open WebUI settings straight into its saved config (the database wins over env vars
# after first start). Backs up webui.db first, then restarts Open WebUI.
# Fresh install: not needed, compose.yaml's env vars seed these on first start.
# Existing install: run this to apply web search, native tool calling and the 9B default.
set -euo pipefail
podman exec llm-lab-webui cp /app/backend/data/webui.db /app/backend/data/webui.db.bak-$(date +%Y%m%d-%H%M)
podman exec -i llm-lab-webui python3 - <<'PY'
import json, sqlite3, time
want = {
    "web.search.enable": True,
    "web.search.engine": "duckduckgo",
    "web.search.result_count": 5,
    "web.search.bypass_embedding_and_retrieval": True,
    "models.default_params": {"function_calling": "native"},
    "models.default_metadata": {"defaultFeatureIds": ["web_search"]},
    "ui.default_models": "qwen3.5-9b",
}
db = sqlite3.connect("/app/backend/data/webui.db")
for k, v in want.items():
    n = db.execute("update config set value=?, updated_at=? where key=?", (json.dumps(v), int(time.time()), k)).rowcount
    if n == 0:
        db.execute("insert into config(key, value, updated_at) values (?,?,?)", (k, json.dumps(v), int(time.time())))
    print(f"{'updated' if n else 'inserted'} {k} = {json.dumps(v)}")
db.commit()
PY
podman restart llm-lab-webui >/dev/null
for i in $(seq 1 60); do [ "$(curl -s -o /dev/null -w '%{http_code}' 127.0.0.1:3000/)" = 200 ] && break; sleep 5; done
podman exec -i llm-lab-webui python3 - <<'PY'
import sqlite3
db = sqlite3.connect("/app/backend/data/webui.db")
for k, v in db.execute("select key, value from config where key like 'web.search.enable' or key like 'web.search.engine' or key like 'models.default_%' or key='ui.default_models'"):
    print("  now:", k, v)
PY
podman logs --since 2m llm-lab-webui 2>&1 | grep -iE "error|exception" | tail -5 || true
