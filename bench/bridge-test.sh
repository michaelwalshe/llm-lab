#!/usr/bin/env bash
# Test both bridges from inside WSL.
set -uo pipefail
chmod +x ~/llm-lab/bin/* ~/llm-lab/llm
export PATH="$HOME/llm-lab/bin:$PATH"

echo "=== ask-local (main model, no thinking)"
printf 'def mean(xs):\n    return sum(xs) / len(xs) - 1\n' | ask-local "One sentence: what is wrong with this function?"

echo; echo "=== ask-local --fast"
printf 'login fails on Safari\nadd dark mode\nhow do I export data?\n' | ask-local --fast "Label each line bug, feature or question. Output only 'line: label'."

echo; echo "=== ask-claude"
printf 'def mean(xs):\n    return sum(xs) / len(xs)\n' | ask-claude "In one sentence: what edge case does this miss?"
