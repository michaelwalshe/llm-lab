#!/usr/bin/env bash
# Phase 3a: install the pi coding agent and point it at the local llama-server router.
# Installs config/pi/* into ~/.pi/agent/ without overwriting files you already have.
set -euo pipefail
LAB="$(cd "$(dirname "$0")/.." && pwd)"
export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh"
nvm alias default 'lts/*' >/dev/null
nvm use default >/dev/null
echo "node $(node --version)"

# --ignore-scripts: pi doesn't need install scripts, and skipping them avoids running extra code.
npm install -g --ignore-scripts @earendil-works/pi-coding-agent >/dev/null
echo "pi $(pi -v)"

# pi config: a custom "local" provider (pi's built-in llama.cpp provider found no models in -p mode),
# the 9B as default model, and the ask-claude skill.
mkdir -p ~/.pi/agent/skills
for f in models.json settings.json; do
  if [ -e ~/.pi/agent/$f ]; then echo "kept existing ~/.pi/agent/$f (compare with $LAB/config/pi/$f)"
  else cp "$LAB/config/pi/$f" ~/.pi/agent/$f && echo "installed ~/.pi/agent/$f"; fi
done
[ -e ~/.pi/agent/skills/ask-claude ] || cp -r "$LAB/config/pi/skills/ask-claude" ~/.pi/agent/skills/

# Put the lab's helper commands (ask-local, ask-claude, cc-local) on PATH.
if ! grep -q 'llm-lab/bin' ~/.bashrc; then
  cat >> ~/.bashrc <<'EOF'

# Local LLM lab helpers (ask-local, ask-claude, cc-local). See ~/llm-lab
export LLAMA_BASE_URL=http://127.0.0.1:8080
export PATH="$HOME/llm-lab/bin:$PATH"
EOF
  echo "added ~/llm-lab/bin to PATH in ~/.bashrc (open a new terminal)"
fi
chmod +x "$LAB"/bin/* "$LAB/llm"
