---
name: ask-claude
description: Consult frontier Claude for advice when stuck. Use after two failed attempts at the same problem, for a design decision with real trade-offs, or for an unfamiliar library/API you keep getting wrong. Not for routine work.
---

# Ask Claude for advice

You are running on a local model. A stronger model is available for advice through the `ask-claude` command. It costs the user's Claude quota, so use it sparingly.

## When to use it

- You have tried the same fix twice and it still fails.
- You need to choose between designs and the trade-offs are not obvious.
- You are unsure how an unfamiliar library or API behaves and guessing has failed.

Do not use it for things you can find out by reading files, running the code or running tests.

## How

Claude cannot see the repository. Pipe in exactly the context it needs (the relevant code, the error output, what you already tried) and ask one specific question:

```bash
{ echo "## Code"; cat src/parser.py; echo "## Error"; python -m pytest tests/test_parser.py 2>&1 | tail -40; echo "## Tried"; echo "Escaping quotes before split; using shlex"; } \
  | ask-claude "Why does test_nested_quotes still fail, and what change fixes it?"
```

Keep the piped context under about 2,000 lines. Trim long logs to the relevant part.

## After the answer

Claude only gives advice. Apply the change yourself, run the tests, and tell the user that you consulted Claude and what it suggested.
