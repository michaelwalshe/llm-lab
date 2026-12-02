#!/usr/bin/env bash
# Phase 3c: Claude Code inside WSL, used only via ~/llm-lab/bin/cc-local (local model).
set -euo pipefail
export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh" >/dev/null
npm install -g @anthropic-ai/claude-code >/dev/null 2>&1
echo "claude $(claude --version)"
chmod +x ~/llm-lab/bin/*
cd ~/llm-lab/workspace
start=$(date +%s)
timeout 900 ~/llm-lab/bin/cc-local -p "Reply with exactly: cc-local ok" 2>&1 | tail -5
echo "took $(( $(date +%s) - start ))s"
