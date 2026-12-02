# Evaluations

Small, repeatable tasks that show what the local models are good enough for. Coding tasks are scored automatically; research and drafting are read and judged by hand.

## Running

```bash
bash validate-checks.sh                       # sanity check: starter files FAIL, reference answers PASS
./run-evals.sh                                # all suites, both models (~1 hour)
./run-evals.sh coding                         # one suite
MODELS="qwen3.5-9b" ./run-evals.sh coding drafting
```

Output goes to `results/<timestamp>/` (git-ignored): one log per task and `summary.tsv`. Coding work happens in `~/llm-lab/workspace/evals/<timestamp>/`.

## Suites

**Coding** (pi in print mode, `pi --no-session -p`). Each task folder has `prompt.txt`, starter `files/`, and a hidden `check.py` the agent never sees.

| Task | What it tests | How it's checked |
|---|---|---|
| `py1_bugfix` | Fix three bugs so visible tests pass | Visible tests, 8 hidden cases, and the test file must be unchanged |
| `py2_spec` | Write a CSV summariser from a written spec | Output compared on the given file and on unseen data |
| `py3_refactor` | Split a function into 3+ typed functions without changing behaviour | Structure via `ast`, behaviour on 300 random inputs |
| `sql1_top_customers` | Aggregate query with joins and a date filter | Result compared with a reference query on a generated SQLite database |
| `sql2_window` | Month-on-month change with window functions | As above, with tolerance for rounding |
| `sql3_fix` | Find a join fan-out bug (double counting) and fix it | As above |

**Drafting** (`ask-local`, thinking off). Decline email with alternatives, meeting notes to follow-up email, steering group status report, concise rewrite. Judged on: all facts kept, nothing invented, structure and length followed, British English, tone.

**Research** (Hermes `chat -q` with its web tools, 35B only). Hotels, circular walks, a product comparison, opening hours and prices. Judged on: sources given, facts checked against a separate search, instructions followed.

## Results: first run (2 December 2026, one sample per task)

| Suite | Qwen3.6 35B-A3B | Qwen3.5 9B |
|---|---|---|
| Coding | 4/6 passed, 1.7-5 min per task | **6/6 passed**, 1-5.4 min per task |
| Drafting | 4/4 usable with light edits, 5-31 s | 4/4 usable with light edits, 3-45 s |
| Research | Good sourcing; one slip per answer; 1.5-4 min | not run |

Notes:

- Both 35B coding failures were instruction slips, not wrong code: in `sql3_fix` it explained the bug and wrote a correct query in its reply but never saved it to `q3.sql`; in `py3_refactor` it made two functions where three were asked for, then claimed three.
- Drafting slips: the 35B claimed a "schedule variance" not in the facts and added a filler sentence to the rewrite; the 9B added a date (October 2023) that wasn't in the input and assigned an owner the notes didn't name.
- Research slips: a wrong day of the week, a hotel location that looks wrong (not verified), a walk that didn't start where asked with an implausibly short distance, and a possibly out-of-date ticket price.
- One run per task is a small sample. Run the suite several times before drawing firm conclusions.

The task content (names, companies, figures) is invented.
