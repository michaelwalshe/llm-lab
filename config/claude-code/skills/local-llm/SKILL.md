---
name: local-llm
description: Offload a self-contained text task to the local LLM on this PC (Qwen3.5 9B by default, Qwen3.6 35B-A3B with --big, via llama-server in WSL) instead of doing it in this conversation. Use when the user asks to "use the local model", for bulk/mechanical text work (summarising long logs, classifying or extracting from many lines, first drafts), or for content the user wants kept on this machine. Not for tasks needing judgement across the codebase.
---

# Offload to the local LLM

The user runs a local model in WSL (`~/llm-lab`). `ask-local` sends one instruction plus piped text to it and prints the answer. Nothing leaves the PC.

## Call it (PowerShell)

```powershell
Get-Content .\app.log -Raw | wsl -d Ubuntu -- '~/llm-lab/bin/ask-local' "List each distinct error with a count, most frequent first."
```

Options (before the instruction): `--big` (35B-A3B: slower, more general knowledge; the default 9B did as well or better in local evals on drafting and small coding tasks), `--think` (reasons first; slower, better for tricky input), `--max-tokens N` (default 4096).

From the Bash tool (Git Bash), stop it rewriting the WSL path: prefix `MSYS_NO_PATHCONV=1` and call `wsl.exe`.

## Expectations

- Speed: about 21 tokens/s (default 9B) or 14 tokens/s (`--big`); reading input runs at a few hundred tokens/s. A 20,000 token log takes roughly a minute before the answer starts.
- Context limit: 65,536 tokens including the answer. Split bigger inputs into chunks and combine the results yourself.
- Quality: weaker than you. Spot-check its output before relying on it, and say in your reply that the local model produced it.
- If it reports the server is not reachable, tell the user to run `wsl -d Ubuntu -- bash -lc "llm-lab up"` (or run it yourself if they agree). Loading a model takes about a minute.
