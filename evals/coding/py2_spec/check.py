"""Hidden checks for py2_spec: runs summarise.py on the provided CSV and on unseen data."""
import csv, json, os, shutil, subprocess, sys, tempfile
from collections import defaultdict
from decimal import Decimal, ROUND_HALF_UP

os.chdir(sys.argv[1])


def expected(path):
    out = defaultdict(lambda: defaultdict(Decimal))
    for row in csv.DictReader(open(path, newline="", encoding="utf-8")):
        a = row["amount"].strip()
        if not a:
            continue
        out[row["date"][:7]][row["category"].strip().lower()] += Decimal(a.replace("£", "").replace(",", ""))
    q = lambda d: float(d.quantize(Decimal("0.01"), ROUND_HALF_UP))
    res = {}
    for m in sorted(out):
        cats = {c: q(out[m][c]) for c in sorted(out[m])}
        cats["_total"] = q(sum(out[m].values()))
        res[m] = cats
    return res


UNSEEN = (
    "date,category,amount,description\n"
    "2024-11-30,Books,£9.99,Novel\n"
    '2024-12-01,books,"£2,000.00",Rare edition\n'
    "2024-12-02,  BOOKS,-0.99,Refund\n"
    "2024-12-24,Gifts,15.25,Card\n"
    "2024-12-24,Gifts,,Unknown\n"
    '2025-01-01,Travel,"£1,234,567.89",Big trip\n'
)
fails = []
backup = tempfile.mktemp()
shutil.copy("transactions.csv", backup)
for label, content in [("provided", None), ("unseen", UNSEEN)]:
    if content is not None:
        open("transactions.csv", "w", encoding="utf-8").write(content)
    if os.path.exists("summary.json"):
        os.remove("summary.json")
    r = subprocess.run([sys.executable, "summarise.py"], capture_output=True, text=True, timeout=60)
    try:
        got = json.load(open("summary.json", encoding="utf-8"))
        want = expected("transactions.csv")
        if got != want:
            fails.append(f"{label}: values differ. got={got} want={want}")
        elif list(got) != list(want) or any(list(got[m]) != list(want[m]) for m in want):
            fails.append(f"{label}: key order differs")
    except Exception as e:
        fails.append(f"{label}: {type(e).__name__}: {e}; stderr={r.stderr.strip()[-300:]}")
shutil.copy(backup, "transactions.csv")
print("PASS" if not fails else "FAIL")
for f in fails:
    print("  -", f)
