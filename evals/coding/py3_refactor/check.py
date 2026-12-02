"""Hidden checks for py3_refactor: structure (functions, hints, docstring) + behaviour on 300 random inputs."""
import ast, importlib.util, os, random, sys

os.chdir(sys.argv[1])


def original(data):
    r = {}
    for d in data:
        if d.get('status') == 'cancelled':
            continue
        c = d['customer'].strip().lower()
        t = 0
        for it in d['items']:
            p = it['price'] * it['qty']
            if it.get('discount'):
                p = p * (1 - it['discount'] / 100)
            t += p
        if t > 100:
            t = t - 5
        if c in r:
            r[c]['orders'] += 1
            r[c]['total'] = round(r[c]['total'] + t, 2)
        else:
            r[c] = {'orders': 1, 'total': round(t, 2)}
    return dict(sorted(r.items(), key=lambda x: -x[1]['total']))


fails = []
tree = ast.parse(open("orders.py").read())
funcs = [n for n in ast.walk(tree) if isinstance(n, ast.FunctionDef)]
if len(funcs) < 3:
    fails.append(f"only {len(funcs)} functions")
for f in funcs:
    if f.returns is None or any(a.annotation is None for a in f.args.args):
        fails.append(f"missing type hints on {f.name}")
proc = [f for f in funcs if f.name == "process"]
if not proc:
    fails.append("process() missing")
elif not ast.get_docstring(proc[0]):
    fails.append("process() has no docstring")
try:
    spec = importlib.util.spec_from_file_location("orders", "orders.py")
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    rng = random.Random(42)
    names = ["Ann", " ann", "BOB ", "Cara", "dev", "Eli"]
    mismatch = []
    for trial in range(300):
        data = []
        for _ in range(rng.randint(0, 8)):
            items = []
            for _ in range(rng.randint(0, 4)):
                it = {"price": round(rng.uniform(0.5, 80), 2), "qty": rng.randint(1, 5)}
                if rng.random() < 0.4:
                    it["discount"] = rng.choice([0, 5, 10, 12.5, 50])
                items.append(it)
            o = {"customer": rng.choice(names), "items": items}
            if rng.random() < 0.3:
                o["status"] = rng.choice(["cancelled", "shipped", "pending"])
            data.append(o)
        try:
            got, want = m.process(data), original(data)
            if got != want or list(got) != list(want):
                mismatch.append(trial)
        except Exception as e:
            mismatch.append(f"{trial}:{type(e).__name__}")
    if mismatch:
        fails.append(f"behaviour differs on {len(mismatch)}/300 random inputs (first: {mismatch[:3]})")
except Exception as e:
    fails.append(f"import failed: {e}")
print("PASS" if not fails else "FAIL")
for f in fails:
    print("  -", f)
