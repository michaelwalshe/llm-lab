#!/usr/bin/env bash
# Sanity-check the coding checkers: starter files must FAIL, reference solutions must PASS.
set -u
EV=~/llm-lab/evals; C=$EV/coding; T=$(mktemp -d)
expect() { r=$("${@:2}" | head -1); [ "$r" = "$1" ] && echo "ok   $1  ${*:3:1}" || { echo "BAD  wanted $1 got $r: ${*:2}"; "${@:2}" | sed -n 2,4p; }; }

# py1: starter fails; fixed version passes
mkdir $T/p1 && cp $C/py1_bugfix/files/* $T/p1/; sha=$(sha256sum $T/p1/test_stats.py | cut -d' ' -f1)
expect FAIL python3 $C/py1_bugfix/check.py $T/p1 $sha
cat > $T/p1/stats.py <<'EOF'
def median(values):
    s = sorted(values); n = len(s); mid = n // 2
    return s[mid] if n % 2 else (s[mid - 1] + s[mid]) / 2
def percentile(values, p):
    s = sorted(values); k = (len(s) - 1) * p / 100; f = int(k)
    return s[f] if f + 1 >= len(s) else s[f] + (s[f + 1] - s[f]) * (k - f)
def moving_average(values, window):
    return [sum(values[i:i + window]) / window for i in range(len(values) - window + 1)]
EOF
expect PASS python3 $C/py1_bugfix/check.py $T/p1 $sha

# py2: no script fails; reference passes
mkdir $T/p2 && cp $C/py2_spec/files/* $T/p2/
expect FAIL python3 $C/py2_spec/check.py $T/p2
cat > $T/p2/summarise.py <<'EOF'
import csv, json
from collections import defaultdict
from decimal import Decimal, ROUND_HALF_UP
out = defaultdict(lambda: defaultdict(Decimal))
for r in csv.DictReader(open("transactions.csv", newline="", encoding="utf-8")):
    a = r["amount"].strip()
    if a: out[r["date"][:7]][r["category"].strip().lower()] += Decimal(a.replace("£", "").replace(",", ""))
q = lambda d: float(d.quantize(Decimal("0.01"), ROUND_HALF_UP))
res = {}
for m in sorted(out):
    res[m] = {c: q(out[m][c]) for c in sorted(out[m])}; res[m]["_total"] = q(sum(out[m].values()))
json.dump(res, open("summary.json", "w"), indent=2)
EOF
expect PASS python3 $C/py2_spec/check.py $T/p2

# py3: starter fails on structure only; a faithful refactor passes
mkdir $T/p3 && cp $C/py3_refactor/files/* $T/p3/
expect FAIL python3 $C/py3_refactor/check.py $T/p3
cat > $T/p3/orders.py <<'EOF'
from typing import Any
def _item_total(it: dict) -> float:
    p = it['price'] * it['qty']
    if it.get('discount'):
        p = p * (1 - it['discount'] / 100)
    return p
def _order_total(d: dict) -> float:
    t = 0
    for it in d['items']:
        t += _item_total(it)
    return t - 5 if t > 100 else t
def process(data: list) -> dict:
    """Total non-cancelled orders per customer, largest first."""
    r: dict[str, Any] = {}
    for d in data:
        if d.get('status') == 'cancelled':
            continue
        c = d['customer'].strip().lower(); t = _order_total(d)
        if c in r:
            r[c]['orders'] += 1; r[c]['total'] = round(r[c]['total'] + t, 2)
        else:
            r[c] = {'orders': 1, 'total': round(t, 2)}
    return dict(sorted(r.items(), key=lambda x: -x[1]['total']))
EOF
expect PASS python3 $C/py3_refactor/check.py $T/p3

# SQL: reference passes, empty/buggy fails
for t in sql1_top_customers:q1 sql2_window:q2 sql3_fix:q3; do
  d=${t%%:*}; q=${t##*:}; mkdir $T/$d; [ -d $C/$d/files ] && cp $C/$d/files/* $T/$d/
  (cd $T/$d && python3 $C/_shared/make_shop_db.py >/dev/null)
  [ -f $T/$d/$q.sql ] || echo "SELECT 1 AS x" > $T/$d/$q.sql
  expect FAIL python3 $C/$d/check.py $T/$d
  python3 - "$C/$d/check.py" "$T/$d/$q.sql" <<'EOF'
import re, sys
src = open(sys.argv[1]).read()
open(sys.argv[2], "w").write(re.search(r'REF = """(.*?)"""', src, re.S).group(1))
EOF
  expect PASS python3 $C/$d/check.py $T/$d
done
python3 -c "import sqlite3; db=sqlite3.connect('$T/sql1_top_customers/shop.db'); print('db rows:', [db.execute(f'select count(*) from {t}').fetchone()[0] for t in ('customers','products','orders','order_items')])"
rm -rf $T
