#!/usr/bin/env bash
# Run the local LLM evaluation suites and collect results.
#   ./run-evals.sh [suites...]    suites: research coding drafting (default: all)
#   MODELS="qwen3.6-35b-a3b qwen3.5-9b" ./run-evals.sh coding drafting
# Research uses Hermes (web search) on the main model only.
# Output: results/<timestamp>/ with one log per task and summary.tsv.
set -uo pipefail
export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh" >/dev/null
EV="$HOME/llm-lab/evals"
MODELS="${MODELS:-qwen3.6-35b-a3b qwen3.5-9b}"
SUITES="${*:-research coding drafting}"
OUT="$EV/results/$(date +%Y%m%d-%H%M)"; mkdir -p "$OUT"
WORK="$HOME/llm-lab/workspace/evals/$(basename "$OUT")"; mkdir -p "$WORK"
SUM="$OUT/summary.tsv"; printf 'suite\ttask\tmodel\tseconds\tresult\n' > "$SUM"
log() { printf '%s\t%s\t%s\t%s\t%s\n' "$@" >> "$SUM"; echo "[$(date +%H:%M:%S)] $*"; }

run_research() {
  while IFS=$'\t' read -r name prompt; do
    [ -z "$name" ] && continue
    s=$(date +%s)
    timeout 900 podman exec --user hermes -w /workspace llm-lab-hermes hermes chat -q "$prompt" \
      > "$OUT/research-$name.txt" 2>&1
    rc=$?
    log research "$name" qwen3.6-35b-a3b $(( $(date +%s) - s )) "exit=$rc (graded by reading)"
  done < "$EV/research/prompts.txt"
}

run_coding() {
  local model=$1
  for T in "$EV"/coding/*/; do
    name=$(basename "$T"); [ "$name" = _shared ] && continue
    W="$WORK/$model/$name"; mkdir -p "$W"
    [ -d "$T/files" ] && cp -r "$T/files/." "$W/"
    case $name in sql*) (cd "$W" && python3 "$EV/coding/_shared/make_shop_db.py" >/dev/null) ;; esac
    sha=""; [ -f "$W/test_stats.py" ] && sha=$(sha256sum "$W/test_stats.py" | cut -d' ' -f1)
    s=$(date +%s)
    (cd "$W" && timeout 900 pi --no-session --provider local --model "$model" -p "$(cat "$T/prompt.txt")") \
      > "$OUT/coding-$model-$name.txt" 2>&1
    secs=$(( $(date +%s) - s ))
    res=$(python3 "$T/check.py" "$W" $sha 2>&1)
    printf '\n===== CHECK =====\n%s\n' "$res" >> "$OUT/coding-$model-$name.txt"
    log coding "$name" "$model" "$secs" "$(echo "$res" | head -1)"
  done
}

run_drafting() {
  local model=$1
  for F in "$EV"/drafting/*.txt; do
    name=$(basename "$F" .txt)
    instr=$(sed -n '/^INSTRUCTION:/,/^INPUT:/p' "$F" | sed '1d;$d')
    s=$(date +%s)
    sed -n '/^INPUT:/,$p' "$F" | sed '1d' | \
      "$HOME/llm-lab/bin/ask-local" --model "$model" "$instr" > "$OUT/drafting-$model-$name.txt" 2> "$OUT/drafting-$model-$name.timing"
    log drafting "$name" "$model" $(( $(date +%s) - s )) "graded by reading"
  done
}

for suite in $SUITES; do
  case $suite in
    research) run_research ;;
    coding|drafting) for m in $MODELS; do "run_$suite" "$m"; done ;;
  esac
done
echo "done: $OUT"; column -t -s $'\t' "$SUM"
