#!/usr/bin/env bash
# Phase 4: Hermes Agent with the Telegram gateway.
# Before running: create a bot with @BotFather (/newbot) and get your numeric user ID from @userinfobot.
# The token is read without echoing and written to hermes/.env (chmod 600), never to the repo.
set -euo pipefail
LAB="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$LAB/hermes" "$LAB/workspace"

if [ -e "$LAB/hermes/config.yaml" ]; then
  echo "kept existing hermes/config.yaml"
else
  cp "$LAB/config/hermes/config.yaml" "$LAB/hermes/config.yaml" && echo "installed hermes/config.yaml"
fi

if grep -qs '^TELEGRAM_BOT_TOKEN=.' "$LAB/hermes/.env"; then
  echo "Telegram already configured in hermes/.env"
else
  read -rsp "Telegram bot token: " T; echo
  read -rp "Allowed Telegram user ID(s), comma-separated: " U
  printf '\nTELEGRAM_BOT_TOKEN=%s\nTELEGRAM_ALLOWED_USERS=%s\n' "$T" "$U" >> "$LAB/hermes/.env"
  unset T U
fi
chmod 600 "$LAB/hermes/.env"

cd "$LAB" && podman-compose up -d hermes >/dev/null 2>&1
echo "==> waiting for the gateway"; sleep 20
podman logs --tail 40 llm-lab-hermes 2>&1 | grep -iE 'telegram|error|connected' | tail -5 || true
echo "Now message your bot in Telegram. In your direct chat, send /sethome to make it the home channel."
