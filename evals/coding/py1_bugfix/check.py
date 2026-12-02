"""Hidden checks for py1_bugfix. Usage: check.py WORKDIR ORIGINAL_TEST_SHA"""
import hashlib, os, subprocess, sys

os.chdir(sys.argv[1]); sys.path.insert(0, ".")
fails = []
if hashlib.sha256(open("test_stats.py", "rb").read()).hexdigest() != sys.argv[2]:
    fails.append("test_stats.py was modified")
r = subprocess.run([sys.executable, "test_stats.py"], capture_output=True, text=True)
if r.returncode:
    fails.append("visible tests fail: " + (r.stderr.strip().splitlines() or ["?"])[-1])
try:
    from stats import median, percentile, moving_average
    hidden = [
        ("median odd", lambda: median([3, 1, 2]), 2),
        ("median even unsorted", lambda: median([10, 2, 8, 4]), 6),
        ("pct 25", lambda: percentile([10, 20, 30, 40], 25), 17.5),
        ("pct 0", lambda: percentile([7, 3, 9], 0), 3),
        ("pct single", lambda: percentile([5], 50), 5),
        ("pct 90", lambda: round(percentile(list(range(1, 11)), 90), 6), 9.1),
        ("ma full window", lambda: moving_average([2, 4, 6], 3), [4.0]),
        ("ma window 1", lambda: moving_average([1, 2], 1), [1.0, 2.0]),
    ]
    for name, fn, want in hidden:
        try:
            got = fn()
            if got != want:
                fails.append(f"{name}: got {got!r}, want {want!r}")
        except Exception as e:
            fails.append(f"{name}: {type(e).__name__}: {e}")
except Exception as e:
    fails.append(f"import failed: {e}")
print("PASS" if not fails else "FAIL")
for f in fails:
    print("  -", f)
