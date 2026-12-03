# llm-lab

A small, private local LLM setup for a Windows gaming-class PC: one inference server in WSL, shared by a coding agent, a chat page you can use from your phone, a Telegram agent, and bridges to and from Claude Code.

Built and tested on a PC with an 8GB NVIDIA GPU (RTX 4060 Ti) and 32GB RAM, on Windows 11 with WSL2 Ubuntu 24.04 and rootless Podman.

## What you get

| Piece | What it's for | Where |
|---|---|---|
| **llama.cpp server** (CUDA) | Serves the models through OpenAI and Anthropic compatible APIs. Loads a model on demand, unloads it after 15 idle minutes. | `127.0.0.1:8080` |
| **Open WebUI** | Chat in the browser, with web search. Works from your phone over Tailscale. | `127.0.0.1:3000`, tailnet `:8443` and `/chat` |
| **pi** | Terminal coding agent running on the local model. | `pi` in WSL |
| **Hermes Agent** | Agent you message on Telegram. Can search the web and run commands in a sandboxed workspace, with approvals. | Telegram |
| **Bridges** | `ask-local`: Claude Code hands bulk or private text work to the local model. `ask-claude`: pi asks Claude for advice when stuck. `cc-local`: Claude Code itself running on the local model, for comparisons. | `bin/` |
| **Evals** | 14 small tasks (research, Python, SQL, drafting) with automatic checks, to see what the local models are good for. | `evals/` |

Models:

| Model | Role | Speed on the test PC |
|---|---|---|
| Qwen3.5 9B (Q4_K_M, 5.7GB) | Default for chat, pi, ask-local and Hermes. Fits entirely on the GPU. | ~21 tokens/s |
| Qwen3.6 35B-A3B (UD-IQ4_XS, 17.7GB) | Bigger mixture-of-experts model. Expert layers sit in system RAM. Pick it in pi, Open WebUI or with `ask-local --big`. | ~13-15 tokens/s, ~350 tokens/s reading |

## Architecture

```mermaid
flowchart LR
  subgraph Phone["Phone (Tailscale)"]
    browser[Browser]
    tg[Telegram app]
  end
  subgraph Windows["Windows 11"]
    ts["tailscale serve<br/>:8443 and /chat"]
    cc["Claude Code<br/>(frontier work)"]
  end
  subgraph WSL["WSL2 Ubuntu: rootless Podman (podman-compose)"]
    llama["llama-server router<br/>127.0.0.1:8080<br/>GPU via CDI"]
    webui["Open WebUI<br/>127.0.0.1:3000"]
    hermes["Hermes gateway<br/>workspace sandbox"]
    pi["pi coding agent"]
  end
  telegram[(Telegram)]
  web[(Web search)]

  browser --> ts --> webui --> llama
  tg --> telegram <--> hermes --> llama
  pi --> llama
  cc -- "ask-local" --> llama
  pi -- "ask-claude" --> cc
  webui --> web
  hermes --> web
```

Design choices, briefly:

- **One server, many clients.** llama-server in router mode holds one model at a time (`--models-max 1`). Every tool points at it, so there is only one copy of a model in memory.
- **Nothing listens on the network.** llama-server and Open WebUI bind to `127.0.0.1`. Phones reach the chat only through Tailscale HTTPS. Hermes has no open ports; it connects out to Telegram.
- **Containers as the sandbox.** Hermes runs commands inside its container, which sees only `hermes/` and `workspace/`. Risky commands need your approval in Telegram; `git push` is always refused.
- **Frontier and local side by side.** Claude Code stays the tool for hard or multi-file work; pi and the local model handle small, private or bulk tasks. The bridges let each hand work to the other.

## Quick start

Full instructions, including the Windows and Tailscale steps: **[docs/SETUP.md](docs/SETUP.md)**.

```bash
git clone <this repo> ~/llm-lab && cd ~/llm-lab
bash setup/00-prereqs.sh          # podman, podman-compose; checks GPU, systemd, nvm
bash setup/01-gpu-containers.sh   # NVIDIA container toolkit + CDI for Podman
bash setup/02-download-models.sh  # ~23GB of GGUF models
llm-lab up                        # llama-server + Open WebUI (+ Hermes once configured)
bash setup/03-pi.sh               # pi coding agent and config
bash setup/05-hermes.sh           # Telegram bot (optional)
bash setup/06-autostart.sh        # start with WSL
```

## Daily use

```bash
llm-lab status                    # containers, loaded model, GPU memory, URLs
llm-lab up | down                 # start or stop everything
llm-lab logs [llama|webui|hermes]
llm-lab unload [model]            # free GPU and RAM now instead of waiting 15 min

pi                                # coding agent on the 9B (switch model inside pi)
echo "..." | ask-local "Summarise this"         # one-shot, 9B; --big for the 35B
cat error.log | ask-claude "Why does this fail?" # advice from Claude (uses your plan)
cc-local                          # Claude Code on the local model, for A/B tests
```

Chat: `http://127.0.0.1:3000` on the PC, `https://<pc>.<tailnet>.ts.net/chat` from the phone. The first account you create is the admin.

## What the local models are good for

From one run of the eval suite (details in [evals/README.md](evals/README.md)):

| Area | Result | Verdict |
|---|---|---|
| Python and SQL (6 tasks, hidden checks) | 9B passed 6/6, 35B passed 4/6. Both 35B failures were instruction slips: a correct fix not saved to the file, two functions where three were asked for. | Good for small, well-specified tasks. Ask for the deliverable explicitly. |
| Email and document drafting (4 tasks) | Both models usable with light edits; occasional padding or a small invented detail. The 9B is about 3x faster. | Good |
| Web research via Hermes (4 tasks) | Searched well and cited sources, but each answer had a slip (wrong date, a doubtful hotel location, a walk that didn't start where asked). | First pass only; check facts |

Multi-file work in an unfamiliar codebase was not tested. That is still Claude Code's job.

## Repository layout

```
compose.yaml              llama-server, Open WebUI, Hermes
llm                       control script (symlinked as ~/.local/bin/llm-lab)
lab.env.example           local settings (tailnet name, Claude path); copy to lab.env
config/
  models.ini              llama-server router presets (both models, idle unload, GPU fit)
  hermes/config.yaml      Hermes template (model, sandbox, approvals)
  pi/                     pi provider, default model, ask-claude skill
  claude-code/skills/     local-llm skill for Claude Code on Windows
bin/                      ask-local, ask-claude, cc-local
setup/                    numbered setup scripts and the systemd unit
windows/                  .wslconfig example, Tailscale serve, /chat redirect, keep-awake task
bench/                    tuning sweeps, smoke and idle tests
evals/                    eval tasks, checkers and runner
docs/                     SETUP.md, TROUBLESHOOTING.md
```

Not in the repository (git-ignored): `models/`, `workspace/`, `hermes/` (runtime data and the Telegram token), `lab.env`, `evals/results/`.

## Security notes

- llama-server has no authentication. Keep it on `127.0.0.1`.
- Anyone on your tailnet can reach the chat page; Open WebUI accounts are the only gate. Tailscale access rules can narrow this.
- Hermes can run commands in its workspace. Only add Telegram users you trust with that. If `SIGNAL_ALLOWED_USERS` is ever used, set it explicitly: Hermes treats an unset Signal allowlist as open to everyone.
- Hermes's data folder includes its `.env`, so the agent itself could read the bot token.
- Web searches (Open WebUI and Hermes) send your queries to external search services. The model and chats stay on the PC.

## Credits

[llama.cpp](https://github.com/ggml-org/llama.cpp), [Open WebUI](https://github.com/open-webui/open-webui), [Hermes Agent](https://github.com/NousResearch/hermes-agent), pi coding agent, [Unsloth](https://huggingface.co/unsloth) GGUF quantisations of Qwen models, [Tailscale](https://tailscale.com), [Podman](https://podman.io).
