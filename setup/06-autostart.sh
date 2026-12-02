#!/usr/bin/env bash
# Phase 5: start the stack whenever WSL starts (systemd user unit), and keep it running
# without an open terminal (linger). Assumes the repo is at ~/llm-lab.
set -euo pipefail
command -v podman-compose >/dev/null
mkdir -p ~/.config/systemd/user
cp ~/llm-lab/setup/llm-lab-stack.service ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable llm-lab-stack.service
if [ "$(loginctl show-user "$USER" -p Linger --value)" != yes ]; then
  sudo loginctl enable-linger "$USER"
fi
systemctl --user start llm-lab-stack.service
systemctl --user --no-pager status llm-lab-stack.service | head -6
echo "Test with a cold start from PowerShell:  wsl --shutdown; then open Ubuntu and run: llm-lab status"
