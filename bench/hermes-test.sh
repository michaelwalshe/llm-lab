#!/usr/bin/env bash
# Run a hermes CLI command in a throwaway container with the same mounts/user mapping as the compose service.
#   hermes-test.sh doctor
#   hermes-test.sh chat -q "..."
# keep-id:uid=10000 maps host uid 1000 (you) onto the image's hermes user (10000),
# so files Hermes writes in ./workspace and ./hermes are owned by you on the WSL side.
cd ~/llm-lab
exec podman run --rm --user root --userns keep-id:uid=10000,gid=10000 \
  -e HERMES_WRITE_SAFE_ROOT=/workspace:/opt/data -e HERMES_API_TIMEOUT=1800 \
  -v ./hermes:/opt/data -v ./workspace:/workspace --net llm-lab_default \
  docker.io/nousresearch/hermes-agent:stable "$@"
