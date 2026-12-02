"""Compare a candidate SQL file's result with a reference query on shop.db."""
import math, os, sqlite3


def check(workdir, query_file, reference_sql, abs_tol):
    os.chdir(workdir)
    fails = []
    db = sqlite3.connect("shop.db")
    want_cur = db.execute(reference_sql)
    want_cols = [d[0] for d in want_cur.description]
    want = want_cur.fetchall()
    try:
        cur = db.execute(open(query_file).read())
        cols = [d[0] for d in cur.description]
        got = cur.fetchall()
        if cols != want_cols:
            fails.append(f"columns {cols} != expected {want_cols}")
        if len(got) != len(want):
            fails.append(f"{len(got)} rows, expected {len(want)}")
        for i, (g, w) in enumerate(zip(got, want)):
            for a, b in zip(g, w):
                if isinstance(b, float) or isinstance(a, float):
                    if a is None or b is None:
                        ok = a is None and b is None
                    else:
                        ok = math.isclose(a, b, abs_tol=abs_tol.get(type(b).__name__, 0.011) if isinstance(abs_tol, dict) else abs_tol)
                else:
                    ok = a == b
                if not ok:
                    fails.append(f"row {i + 1}: got {g}, expected {w}")
                    break
            if len(fails) > 4:
                break
    except Exception as e:
        fails.append(f"{type(e).__name__}: {e}")
    print("PASS" if not fails else "FAIL")
    for f in fails:
        print("  -", f)
