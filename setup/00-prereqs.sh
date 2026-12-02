#!/usr/bin/env bash
# Phase 0: base packages inside WSL Ubuntu 24.04, plus checks for things installed by hand.
# Run once:  bash ~/llm-lab/setup/00-prereqs.sh   (asks for your sudo password)
set -euo pipefail

echo "==> Checking the GPU is visible in WSL (needs the normal NVIDIA Windows driver, nothing inside WSL)"
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader \
  || { echo "nvidia-smi failed: install/update the NVIDIA driver on Windows first"; exit 1; }

echo "==> Installing podman, podman-compose and tools"
sudo apt-get update -qq
sudo apt-get install -y podman podman-compose curl jq python3

echo "==> Checking systemd is enabled in WSL (needed for autostart)"
if [ "$(ps -p 1 -o comm=)" != systemd ]; then
  echo "systemd is not PID 1. Add this to /etc/wsl.conf, then run 'wsl --shutdown' from Windows:"
  printf '  [boot]\n  systemd=true\n'
fi

echo "==> Checking Node.js via nvm (needed for pi and Claude Code)"
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  . "$NVM_DIR/nvm.sh"; echo "nvm $(nvm --version)"
else
  echo "nvm not found. Install it yourself (review the script first), then re-run this:"
  echo "  https://github.com/nvm-sh/nvm#installing-and-updating"
  echo "  then: nvm install --lts"
fi

mkdir -p ~/llm-lab/models ~/llm-lab/workspace
[ -f ~/llm-lab/lab.env ] || cp ~/llm-lab/lab.env.example ~/llm-lab/lab.env
mkdir -p ~/.local/bin && ln -sfn ~/llm-lab/llm ~/.local/bin/llm-lab
echo "==> Done. Edit ~/llm-lab/lab.env, then run 01-gpu-containers.sh"
