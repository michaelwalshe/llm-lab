def process(data):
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
