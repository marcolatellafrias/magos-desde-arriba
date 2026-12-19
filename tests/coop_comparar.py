import json, sys
def leer(p):
    return [json.loads(l[5:]) for l in open(p, encoding='utf8', errors='replace') if l.startswith('FOTO ')]
a, b = leer(sys.argv[1]), leer(sys.argv[2])
lejos = lambda p, q: ((p[0]-q[0])**2 + (p[1]-q[1])**2) ** .5
mal = 0 if a and len(a) == len(b) else 1
if mal: print('faltan fotos', len(a), len(b))
for x, y in zip(a, b):
    dif = []
    for k in ('host', 'amigo'):
        m, n = x['magos'][k], y['magos'][k]
        if lejos(m['lugar'], n['lugar']) > .6: dif.append(f"mago {k} {m['lugar']} {n['lugar']}")
        if abs(m['vida'] - n['vida']) > 3: dif.append(f"mago {k} vida {m['vida']} {n['vida']}")
        for c in ('muerto', 'bajas', 'cadenas', 'flota', 'lleva', 'brazos'):
            if m[c] != n[c]: dif.append(f"mago {k} {c} {m[c]} {n[c]}")
    for i, (m, n) in enumerate(zip(x['dummies'], y['dummies'])):
        if not m['muerto'] and lejos(m['lugar'], n['lugar']) > .8: dif.append(f"dummy {i} {m['lugar']} {n['lugar']}")
        for c in ('muerto', 'partes', 'en_el_aire'):
            if m[c] != n[c]: dif.append(f"dummy {i} {c} {m[c]} {n[c]}")
    c, d = x['cosas'], y['cosas']
    if set(c) != set(d): dif.append(f"cosas {sorted(set(c) ^ set(d))}")
    for k in set(c) & set(d):  # lo que está en el aire va un poco atrasado
        if lejos(c[k], d[k]) > 2.5: dif.append(f"cosa {k} {c[k]} {d[k]}")
    vio = [i for i, m in enumerate(x['dummies']) if m['muerto'] or not all(m['partes'])]
    print(f"t={x['t']:>4}", 'IGUAL' if not dif else dif, f"| cosas {len(c)} dummies rotos {vio} magos {[(k, v['lugar'], v['vida'], v['bajas'], v['cadenas'], v['lleva'], v['muerto']) for k, v in x['magos'].items()]}")
    mal += len(dif)
print('diferencias:', mal)
sys.exit(mal > 0)
