#!/usr/bin/env bash
# Phase 1: let rootless Podman containers use the NVIDIA GPU under WSL2 (via CDI).
# Run once:  bash ~/llm-lab/setup/01-gpu-containers.sh   (asks for your sudo password)
set -euo pipefail

echo "==> Adding NVIDIA container toolkit apt repo"
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey   | sudo gpg --dearmor --yes -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list   | sed "s#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g"   | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list >/dev/null

echo "==> Installing nvidia-container-toolkit"
sudo apt-get update -qq
sudo apt-get install -y nvidia-container-toolkit

echo "==> Generating CDI spec (auto-detects WSL mode)"
sudo nvidia-ctk cdi generate --output=/etc/cdi/nvidia.yaml
nvidia-ctk cdi list

echo "==> Test: GPU visible inside a Podman container?"
podman run --rm --device nvidia.com/gpu=all --security-opt=label=disable   docker.io/library/ubuntu:24.04 nvidia-smi -L

echo "==> Done. GPU passthrough to Podman works."
