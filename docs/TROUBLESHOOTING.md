# Troubleshooting

Problems hit while building this, with causes and fixes.

## GPU and performance

**llama-server is slow (~7 tokens/s) and `nvidia-smi` shows little GPU memory in use.**
The container has no GPU. Most likely the stack was started with `docker-compose` (or `docker compose`) through the Podman socket, which drops CDI devices. `deploy.resources` GPU syntax doesn't help. Stop it and start with `llm-lab up`, which uses podman-compose. Check with `podman inspect llm-lab-llama --format '{{.HostConfig.Devices}}'`.

**Prompt reading speed drops from ~350 to ~55 tokens/s after changing GPU layer settings.**
Windows (WDDM) silently spills GPU memory into shared system memory when the card is nearly full. Don't hand-tune `n-cpu-moe` close to the limit; use `fit = on` with `fit-target = 1024` (the default in `config/models.ini`). Games or other GPU apps running at the same time reduce what's available.

**Empty answers from the 35B.**
Qwen3.6 thinks first by default, and a low `max_tokens` runs out during thinking. Raise `max_tokens` or turn thinking off (`"chat_template_kwargs": {"enable_thinking": false}`).

**A single request only gets half the context.**
With `parallel = 2`, each slot gets `ctx-size / 2` unless `kv-unified = true` is set.

## Networking

**`localhost:3000` or `localhost:8080` times out from Windows.**
Windows tries IPv6 first. Use `127.0.0.1`. This also matters for `ANTHROPIC_BASE_URL` on the Windows side.

**The tailnet address times out from the PC itself.**
Expected. Test from another device.

**`tailscale serve --set-path ... <file>` fails with 401 or access denied.**
Serving a file needs an elevated PowerShell on Windows. Proxying a port doesn't.

**Open WebUI at `/chat` shows a blank page.**
Open WebUI can't run under a sub-path. Use the separate port and the redirect page (`windows/`).

## Open WebUI

**A setting in `compose.yaml` (default model, web search) has no effect.**
Open WebUI saves every setting to `webui.db` on first start; after that the database wins over environment variables. Change it in Admin Panel > Settings, or run `setup/07-webui-settings.sh`.

**Web searches start failing.**
DuckDuckGo rate-limits heavy use. Wait, lower the result count, or switch to a self-hosted SearXNG container.

## pi and Claude Code

**pi says "Unknown provider" or lists no models with `-p`.**
pi's built-in llama.cpp provider didn't find models in print mode. Use the custom `local` provider from `config/pi/models.json`.

**`cc-local` warns about a 1M context window or never compacts.**
Claude Code doesn't know the local model's id. `CLAUDE_CODE_MAX_CONTEXT_TOKENS=65536` (set in `bin/cc-local`) fixes it.

**A script in `bin/` or `llm` stops running ("permission denied").**
Editing it from Windows through `\\wsl.localhost` can drop the executable bit. `chmod +x ~/llm-lab/llm ~/llm-lab/bin/*`.

**Commands sent from PowerShell with `wsl -- bash -c '...'` behave oddly.**
PowerShell mangles `$variables`, `%{...}` and redirects in the quoted string. Put the commands in a script file and run `wsl -d Ubuntu -- bash path/to/script.sh`. From Git Bash, prefix `MSYS_NO_PATHCONV=1` so `/mnt/...` paths aren't rewritten.

## Hermes

**"Permission denied" on `/opt/data`, or "UID '1000' already exists".**
Use the user mapping in `compose.yaml`: `user: root` and `userns_mode: keep-id:uid=10000,gid=10000`, with no `HERMES_UID`.

**Warning that the provider advertises 131072 tokens but 65536 is pinned.**
Expected. llama-server's context is 65,536; keep the pin.

**Running Hermes CLI commands by hand.**
`bench/hermes-test.sh doctor` or `bench/hermes-test.sh chat -q "..."` runs a throwaway container with the same mounts. Inside the running container use `podman exec --user hermes llm-lab-hermes hermes ...` so files aren't created as root.

## Autostart

**Containers are "Created" but not running after a reboot.**
Podman's restart policy doesn't survive a cold WSL boot. Install the systemd unit (`setup/06-autostart.sh`) and check `systemctl --user status llm-lab-stack`.

**`llm-lab status` lists no llm-lab containers, or the chat and Hermes stop answering.**
The containers were removed (for example by `podman-compose down`). `llm-lab up` recreates them; models, settings, chats and Hermes data live in volumes and folders that survive. Check `journalctl --user -u llm-lab-stack` for what happened.
