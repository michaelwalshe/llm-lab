def median(values):
    s = sorted(values)
    mid = len(s) // 2
    return s[mid]


def percentile(values, p):
    """Linear-interpolation percentile, p in [0, 100] (same as numpy's default method)."""
    s = sorted(values)
    k = len(s) * p / 100
    f = int(k)
    return s[f] + (s[f + 1] - s[f]) * (k - f)


def moving_average(values, window):
    """Simple moving average. Returns len(values) - window + 1 items."""
    return [sum(values[i:i + window]) / window for i in range(len(values) - window)]
