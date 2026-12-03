# Setup guide

Step by step, in the order it was built. Each phase ends with a check, so you know it works before moving on. Expect an afternoon, most of it downloads.

Tested versions (December 2026): Windows 11, WSL2 Ubuntu 24.04, Podman 4.9.3, podman-compose 1.0.6, NVIDIA Container Toolkit 1.20.2, Node.js 26 (LTS via nvm), pi 1.7.0, Claude Code 2.1, Open WebUI 0.13.5, llama.cpp `server-cuda` image (build 12921), Hermes Agent `stable` image.

## Contents

0. [Windows and WSL preparation](#0-windows-and-wsl-preparation)
1. [GPU access for Podman](#1-gpu-access-for-podman)
2. [Models and the inference server](#2-models-and-the-inference-server)
3. [Chat: Open WebUI and phone access](#3-chat-open-webui-and-phone-access)
4. [Coding agents and bridges](#4-coding-agents-and-bridges)
5. [Hermes on Telegram](#5-hermes-on-telegram)
6. [Autostart and idle unloading](#6-autostart-and-idle-unloading)
7. [Web search in the chat](#7-web-search-in-the-chat)
8. [Evaluations](#8-evaluations)

---

## 0. Windows and WSL preparation

**Hardware.** An NVIDIA GPU with 8GB or more and 32GB of RAM. With less RAM, use only the 9B model.

**On Windows:**

1. Install or update the normal NVIDIA Game Ready or Studio driver. Do **not** install a driver inside WSL; WSL uses the Windows one.
2. Install WSL and Ubuntu 24.04: `wsl --install -d Ubuntu-24.04`.
3. Check free disk space. Models take ~23GB and container images ~10GB, all inside the WSL disk image, which lives on C: by default. To move it to another drive (from PowerShell, with WSL stopped):
   ```powershell
   wsl --shutdown
   wsl --manage Ubuntu --move E:\WSL\Ubuntu
   ```
   Run the move straight after the shutdown; if anything restarts WSL in between, it fails.
4. Copy [`windows/wslconfig.example`](../windows/wslconfig.example) to `%USERPROFILE%\.wslconfig` (merge with any existing settings), adjust `memory=` for your RAM, then `wsl --shutdown`. This sets mirrored networking (so `127.0.0.1` works both ways) and gives WSL enough RAM for the 35B model's expert layers.

**Inside Ubuntu:**

5. Make sure systemd is on. `/etc/wsl.conf` should contain:
   ```ini
   [boot]
   systemd=true
   ```
6. Install nvm and Node.js LTS by hand, after reading the installer: see the [nvm README](https://github.com/nvm-sh/nvm#installing-and-updating), then `nvm install --lts`.
7. Clone this repository to `~/llm-lab` (the scripts and systemd unit assume that path) and run:
   ```bash
   bash ~/llm-lab/setup/00-prereqs.sh
   ```
   This installs Podman, podman-compose, curl, jq and Python; checks the GPU, systemd and nvm; creates `lab.env` from the example; and links `llm-lab` into `~/.local/bin`.
8. Edit `~/llm-lab/lab.env`: set `TAILNET_HOST` once you have Tailscale (phase 3).

**Check:** `nvidia-smi` in Ubuntu lists your GPU; `podman --version` works; `llm-lab` is found (open a new terminal if not).

## 1. GPU access for Podman

```bash
bash ~/llm-lab/setup/01-gpu-containers.sh
```

Adds NVIDIA's apt repository, installs `nvidia-container-toolkit`, generates a CDI spec (`/etc/cdi/nvidia.yaml`, auto-detects WSL) and runs `nvidia-smi` in a test container.

**Check:** the script ends by printing your GPU from inside a container.

> Always start the stack with **podman-compose** (which `llm-lab up` does). `docker-compose` talking to the Podman socket silently drops the `nvidia.com/gpu=all` device, and llama-server falls back to the CPU at about half speed. `bench/gpu-compose-test.yaml` reproduces this.

## 2. Models and the inference server

```bash
bash ~/llm-lab/setup/02-download-models.sh   # resumable; rerun if interrupted
llm-lab up
python3 ~/llm-lab/bench/smoke-test.py qwen3.5-9b
python3 ~/llm-lab/bench/smoke-test.py qwen3.6-35b-a3b
```

The smoke test checks a chat reply, an OpenAI-style tool call and the Anthropic Messages API (used by Claude Code). The first request to each model loads it, which takes 5 seconds (9B) to about a minute (35B).

How the server is configured ([`config/models.ini`](../config/models.ini)):

- **Router mode** with `--models-max 1`: both models are listed, one is loaded at a time, and clients pick by name.
- **`fit = on`, `fit-target = 1024`**: llama.cpp works out how many layers go on the GPU, keeping 1GB free. Hand-tuning `--n-cpu-moe` near the 8GB limit was unreliable: Windows quietly spills GPU memory into shared system memory and reading speed collapsed from ~330 to ~55 tokens/s (`bench/sweep*.tsv`, `bench/tune-ncmoe.sh`, `bench/try-fit.sh`).
- **65,536 token context**, q8_0 KV cache, flash attention, 2 parallel slots sharing one KV pool (`kv-unified`), so one long request can still use the whole context.
- **`sleep-idle-seconds = 900`**: see phase 6.

Qwen3.6 thinks before answering by default. Low `max_tokens` values give empty replies; `ask-local` turns thinking off unless you pass `--think`.

**Check:** `llm-lab status` shows the loaded model and GPU memory in use.

## 3. Chat: Open WebUI and phone access

Open WebUI starts with `llm-lab up`. Open `http://127.0.0.1:3000` on the PC and create an account. **The first account becomes the admin.** Use `127.0.0.1`, not `localhost`: on Windows, `localhost` tries IPv6 first and times out against WSL.

**Phone access with Tailscale** (Open WebUI stays bound to `127.0.0.1`; Tailscale proxies to it):

1. Install Tailscale on the PC (Windows) and the phone, and sign in to both with the same account.
2. In the Tailscale admin console, under DNS: enable MagicDNS and HTTPS certificates. Optionally rename the tailnet to something readable (`<word>-<word>.ts.net`).
3. In an **elevated** PowerShell, run [`windows/tailscale-serve.ps1`](../windows/tailscale-serve.ps1). It serves Open WebUI at `https://<pc>.<tailnet>.ts.net:8443` and a redirect at `https://<pc>.<tailnet>.ts.net/chat`.
4. Put the host name in `lab.env` (`TAILNET_HOST=<pc>.<tailnet>.ts.net`) so `llm-lab status` shows the link.

Why a separate port and a redirect: Open WebUI can't run under a sub-path like `/chat` (its build hard-codes root asset paths), so `/chat` serves a tiny page that forwards to port 8443.

No Windows firewall rules are needed: Tailscale connects to `127.0.0.1` locally. You can't test the PC's own tailnet address from the PC itself; test from the phone.

**Sharing with someone else:** invite them to your tailnet, then have them create an Open WebUI account (approve it in Admin Panel > Users if sign-ups need approval). They get their own chats. The chat can't run commands on the PC, so it is safe to share; Hermes is not.

**Check:** the phone opens `https://<pc>.<tailnet>.ts.net/chat` and lands on the chat.

## 4. Coding agents and bridges

The split: **Claude Code** (on Windows, your normal subscription) for frontier work; **pi** (in WSL, local model) for small or private tasks.

### pi

```bash
bash ~/llm-lab/setup/03-pi.sh
```

Installs pi globally with npm, copies [`config/pi/`](../config/pi) into `~/.pi/agent/` (a custom `local` provider, the 9B as default, the `ask-claude` skill) without overwriting existing files, and adds `~/llm-lab/bin` to your PATH.

pi has a built-in llama.cpp provider, but in print mode (`-p`) it found no models, so the config defines its own `local` provider pointing at `http://127.0.0.1:8080/v1` with Qwen's thinking format.

**Check** (new terminal): `bash ~/llm-lab/bench/pi-smoke.sh qwen3.5-9b` creates and runs a FizzBuzz script in a scratch folder.

### Bridges

- **`ask-local`** (Claude Code to local). Claude Code calls it to hand off bulk or private text work. Install the skill on Windows by copying [`config/claude-code/skills/local-llm`](../config/claude-code/skills/local-llm) to `%USERPROFILE%\.claude\skills\local-llm`. From PowerShell:
  ```powershell
  # Quote the ~ path: PowerShell would otherwise expand ~ to your Windows home.
  Get-Content .\app.log -Raw | wsl -d Ubuntu -- '~/llm-lab/bin/ask-local' "List each distinct error with a count"
  ```
- **`ask-claude`** (pi to Claude). The pi skill tells pi to ask Claude after two failed attempts, for design trade-offs, or for an unfamiliar API. It runs the Windows `claude.exe -p` from a neutral folder, so Claude sees only what is piped in, and it only advises. Needs Claude Code installed and logged in on Windows; set `CLAUDE_EXE` in `lab.env` if it isn't in `%USERPROFILE%\.local\bin`.
- **`cc-local`** (Claude Code on the local model). For side-by-side comparisons only: Claude Code's large system prompt takes about two minutes to process locally.
  ```bash
  bash ~/llm-lab/setup/04-claude-code-wsl.sh
  ```
  It uses its own config folder (`~/.claude-local`), points `ANTHROPIC_BASE_URL` at llama-server's Anthropic API, maps every model tier to the local model, and sets `CLAUDE_CODE_MAX_CONTEXT_TOKENS=65536` (otherwise Claude Code assumes a 1M window and never compacts).

**Check:** `bash ~/llm-lab/bench/bridge-test.sh`.

## 5. Hermes on Telegram

Hermes Agent runs as the `hermes` service in [`compose.yaml`](../compose.yaml), with [`config/hermes/config.yaml`](../config/hermes/config.yaml) as its template:

- **Model:** the 9B (`qwen3.5-9b`) via `http://llama:8080/v1` on the compose network. Hermes refuses context windows under 64k, so it is pinned to 65,536. To use the 35B, set `default: "qwen3.6-35b-a3b"` under `model:` in `hermes/config.yaml` and run `podman restart llm-lab-hermes`.
- **Terminal:** runs inside the container, working in `/workspace`. `HERMES_WRITE_SAFE_ROOT` limits file writes to `/workspace` and its own data folder.
- **Approvals:** manual. Risky commands are put to you in Telegram; no answer in 5 minutes counts as no. Scheduled jobs can't run risky commands. `git push*` is always denied.
- **Web search:** works without API keys (Hermes rotates through free search services).

User mapping: under rootless Podman the service runs with `user: root` and `userns_mode: keep-id:uid=10000,gid=10000`, which maps you onto the image's `hermes` user (UID 10000). Files it writes in `workspace/` are owned by you. Plain `keep-id` with `HERMES_UID=1000` fails, because keep-id already creates a UID 1000 user.

Steps:

1. In Telegram, message **@BotFather**, send `/newbot`, choose a name and a username ending in `bot`. It replies with the bot token, which works like a password.
2. Message **@userinfobot** to get your numeric user ID.
3. Run:
   ```bash
   bash ~/llm-lab/setup/05-hermes.sh
   ```
   It installs the config template, asks for the token (hidden) and allowed user IDs, writes them to `hermes/.env` (mode 600, git-ignored) and starts the gateway.
4. Message your bot. The first reply takes a minute or two. Send `/sethome` in your direct chat so scheduled job results go there.

Several people can use the bot: list their IDs comma-separated in `TELEGRAM_ALLOWED_USERS` and restart (`podman restart llm-lab-hermes`). Everyone listed shares the same workspace, memory and command access.

**Check:** ask the bot to "create hello.py in the workspace that prints today's date, run it and show me the output". The file appears in `~/llm-lab/workspace`.

Signal is also supported (via a signal-cli container and a spare phone number) but not set up here.

## 6. Autostart and idle unloading

```bash
bash ~/llm-lab/setup/06-autostart.sh
```

Installs [`setup/llm-lab-stack.service`](../setup/llm-lab-stack.service) as a systemd user unit that runs `podman-compose up -d` when WSL starts, and enables linger. Podman's own `restart: unless-stopped` isn't enough: after a cold WSL boot, containers were left in "Created" and never started.

The stack starts with **WSL**, not with Windows. If nothing else starts WSL at login, it comes up the first time you open Ubuntu.

Idle unloading is `sleep-idle-seconds = 900` in `config/models.ini`. After 15 minutes without requests the loaded model sleeps: GPU memory drops to ~1.5GB and the server's RAM to ~0.5GB. The next request wakes it (5 seconds for the 9B, about a minute for the 35B). Change the number and run `podman restart llm-lab-llama`. `bench/idle-test.sh` and `bench/wake-test.sh` check this.

**Check** (PowerShell): `wsl --shutdown`, wait, open Ubuntu, run `llm-lab status`. All three containers should be up and Hermes should answer on Telegram.

### Keeping the PC awake while in use (optional)

Windows only counts keyboard and mouse input as activity, so a PC left alone will sleep in the middle of a chat from your phone. A PC woken by Wake-on-LAN and not touched can go back to sleep after about two minutes.

[`windows/keep-awake.ps1`](../windows/keep-awake.ps1) checks llama-server every minute and asks Windows not to sleep while a model is loaded. When the model goes to sleep after its idle time, the request is dropped and the normal Windows sleep timer applies again. Install it as a logon task (PowerShell, no elevation needed):

```powershell
powershell -ExecutionPolicy Bypass -File \\wsl.localhost\Ubuntu\home\<you>\llm-lab\windows\install-keep-awake.ps1
```

It copies the script to `%LOCALAPPDATA%\llm-lab\` and registers the task `llm-lab-keep-awake`. Run the installer again after changing the script.

**Check:** send a chat message, wait a minute, then look at `%LOCALAPPDATA%\llm-lab\keep-awake.log` for "model loaded: keeping PC awake". In an elevated PowerShell, `powercfg /requests` lists `powershell.exe` under SYSTEM.

### Waking the PC from your phone (optional)

With Wake-on-LAN enabled on the network card, the PC wakes from sleep when it receives a "magic packet". The packet only works inside your home network; it can't go over Tailscale, because Tailscale sleeps with the PC.

- **At home:** any Wake-on-LAN app on the phone, using the PC's Ethernet MAC address and your network's broadcast address (for example `192.168.0.255`), port 9.
- **Away:** use an always-on device at home that runs Tailscale (a Raspberry Pi, an old phone), or a router with a built-in wake option, to send the packet for you. Don't forward the wake port to the internet.

After waking, WSL and the containers carry on where they left off (set `vmIdleTimeout=-1` in `.wslconfig` so WSL itself doesn't shut down), Tailscale reconnects in a few seconds, and Telegram delivers any messages Hermes missed.

## 7. Web search in the chat

Set by environment variables on the `open-webui` service: DuckDuckGo (no key), 5 results, pages passed straight to the model (no local embedding model), **native tool calling** (the model decides when to search), and the web search toggle on by default for every model. The 9B is the default chat model.

On a **fresh** install these apply automatically. On an **existing** install they are ignored, because Open WebUI saves every setting to its database on first start and the saved value wins. Apply them with:

```bash
bash ~/llm-lab/setup/07-webui-settings.sh   # backs up webui.db, updates settings, restarts
```

After that, change settings in Admin Panel > Settings.

**Check:** in a new chat, ask about something current. You should see a search step and source links.

## 8. Evaluations

```bash
bash ~/llm-lab/evals/validate-checks.sh        # checkers fail on starter files, pass on known answers
~/llm-lab/evals/run-evals.sh                   # everything, ~1 hour
MODELS="qwen3.5-9b" ~/llm-lab/evals/run-evals.sh coding drafting
```

See [evals/README.md](../evals/README.md) for the tasks, how they are scored and the first results.

---

Problems? See [TROUBLESHOOTING.md](TROUBLESHOOTING.md).
