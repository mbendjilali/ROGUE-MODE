# Les plans des profondeurs : un seul dessin, un seul calcul. Une unité = 100 px du jeu ; un écran = 16 x 9.
# Un lieu : des salles (floor 1 cime, 0 sol, -1 dessous), des liens dessinés, des passages d'un étage à l'autre.
import json, math, heapq, random, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.join(HERE, "..", "..")
FONT = {}
def font(n, s):
    if (n, s) not in FONT: FONT[n, s] = ImageFont.truetype(os.path.join(ROOT, "game", "fonts", n + ".woff2"), s)
    return FONT[n, s]
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) if isinstance(h, str) else np.array(h, float)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
def bayer(h, w): return np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w]
def noise(h, w, step, seed):
    r = np.random.default_rng(seed); g = r.random((h // step + 3, w // step + 3)); y, x = np.mgrid[0:h, 0:w] / step; i, j = y.astype(int), x.astype(int); u, v = y - i, x - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u
def grow(m, n=1):
    for _ in range(n): q = m.copy(); q[1:] |= m[:-1]; q[:-1] |= m[1:]; q[:, 1:] |= m[:, :-1]; q[:, :-1] |= m[:, 1:]; m = q
    return m
def text(im, xy, s, c, f="Jersey10", size=18, back=None, anchor="la"):
    l = Image.new("L", im.size, 0); d = ImageDraw.Draw(l); d.fontmode = "1"; d.text(xy, s, 255, font(f, size), anchor=anchor); m = np.array(l) > 0
    a = np.array(im); 
    if back is not None: a[grow(m, 1) & ~m] = rgb(back)
    a[m] = rgb(c); im.paste(Image.fromarray(a))
def width(s, f="Jersey10", size=18): return font(f, size).getlength(s)

class Plan:
    def __init__(o, w, h, px, seed=1): o.w, o.h, o.px, o.seed = w, h, px, seed; o.W, o.H = int(w * px), int(h * px); o.zones = {}; o.links = []; o.ports = []; o.holes = np.zeros((o.H, o.W), bool); o.n = noise(o.H, o.W, 11, seed) * .65 + noise(o.H, o.W, 5, seed + 1) * .35; o.y, o.x = (np.mgrid[0:o.H, 0:o.W] + .5) / px
    # formes
    def blob(o, x, y, rx, ry=None, rough=.55): ry = ry or rx; return np.sqrt(((o.x - x) / rx) ** 2 + ((o.y - y) / ry) ** 2) < 1 + (o.n - .5) * rough
    def box(o, x, y, w, h): return (o.x >= x) & (o.x < x + w) & (o.y >= y) & (o.y < y + h)
    def ring(o, x, y, a, b, rough=.12): d = np.hypot(o.x - x, o.y - y) + (o.n - .5) * rough * b; return (d > a) & (d < b)
    def arc(o, x, y, a, b, t0, t1):    # degrés, dans le sens des aiguilles, 0 à droite
        t = np.degrees(np.arctan2(o.y - y, o.x - x)) % 360; return o.ring(x, y, a, b) & (((t - t0) % 360) <= (t1 - t0) % 360 if (t1 - t0) % 360 else True)
    def way(o, pts, wide, rough=.9):
        d = np.full((o.H, o.W), 1e9)
        for (a, b), (c, e) in zip(pts, pts[1:]): vx, vy = c - a, e - b; n = vx * vx + vy * vy or 1e-9; u = np.clip(((o.x - a) * vx + (o.y - b) * vy) / n, 0, 1); d = np.minimum(d, np.hypot(o.x - a - vx * u, o.y - b - vy * u))
        return d < wide / 2 * (1 + (o.n - .5) * rough)
    # le lieu
    def zone(o, key, at, mask, floor=0, **k): o.zones[key] = dict(at=at, mask=mask, floor=floor, **k)
    def link(o, a, b, kind="path", pts=None, wide=2.2, only=False, **k):
        A, B = o.zones[a], o.zones[b]; p = pts if only else [A["at"]] + (pts or []) + [B["at"]]; fl = {"path": 0, "bridge": 0, "door": 0, "ledge": -1, "tunnel": -1, "cable": 1}[kind]
        o.links.append(dict(a=a, b=b, kind=kind, pts=p, wide=wide, floor=fl, mask=o.way(p, wide, .9 if kind in ("path", "tunnel", "ledge") else 0), **k))
    def port(o, a, b, at, kind="ladder", to=None): o.ports.append(dict(a=a, b=b, at=at, to=to or at, kind=kind))      # ladder : dans les deux sens ; drop : sans retour ; lock : s'ouvre depuis b, puis dans les deux sens
    def solid(o):                      # ce qui se marche, étage par étage
        o.floor = {}
        if getattr(o, 'over', 0):          # des îles posées dans le trou
            for z in o.zones.values():
                if z['floor'] == 0: o.holes = o.holes & ~z['mask']
        for f in (-1, 0, 1):
            m = np.zeros((o.H, o.W), bool)
            for z in o.zones.values():
                if z["floor"] == f: m |= z["mask"]
            for l in o.links:
                if l["floor"] == f and l["kind"] != "bridge": m |= l["mask"]
            if f == 0: m &= ~o.holes
            for l in o.links:
                if l["floor"] == f and l["kind"] == "bridge": m |= l["mask"]
            o.floor[f] = m
    # calculs
    def check(o, name, start, end, ends=(), tour=(), show=True):
        q = max(1, o.px // 2); M = {f: o.floor[f][q // 2::q, q // 2::q] for f in o.floor}; cell = q / o.px
        def spot(p, f):
            i, j = int(p[1] / cell), int(p[0] / cell); m = M[f]; best = None
            for r in range(0, 14):
                for a in range(max(0, i - r), min(m.shape[0], i + r + 1)):
                    for b in range(max(0, j - r), min(m.shape[1], j + r + 1)):
                        if m[a, b]: k = (a - i) ** 2 + (b - j) ** 2; best = min(best or (1e9, 0, 0), (k, a, b))
                if best: return (f, best[1], best[2])
            raise SystemExit(f"{name} : rien a marcher pres de {p} etage {f}")
        jump = {}
        for p in o.ports:
            a, b = spot(p["at"], o.zones[p["a"]]["floor"]), spot(p["to"], o.zones[p["b"]]["floor"]); jump.setdefault(a, []).append((b, 3))
            if p["kind"] != "drop": jump.setdefault(b, []).append((a, 3))
        def far(src):
            d = {src: 0}; t = [(0, src)]
            while t:
                k, u = heapq.heappop(t)
                if k > d[u]: continue
                f, i, j = u; m = M[f]
                for di, dj, c in ((0, 1, 1), (1, 0, 1), (0, -1, 1), (-1, 0, 1), (1, 1, 1.414), (1, -1, 1.414), (-1, 1, 1.414), (-1, -1, 1.414)):
                    a, b = i + di, j + dj
                    if 0 <= a < m.shape[0] and 0 <= b < m.shape[1] and m[a, b] and k + c * cell < d.get((f, a, b), 1e9): d[f, a, b] = k + c * cell; heapq.heappush(t, (k + c * cell, (f, a, b)))
                for v, c in jump.get(u, ()):
                    if k + c < d.get(v, 1e9): d[v] = k + c; heapq.heappush(t, (k + c, v))
            return d
        at = {k: spot(z["at"], z["floor"]) for k, z in o.zones.items()}; D = {k: far(at[k]) for k in at}; tot = sum(int(m.sum()) for m in M.values()); s = D[start]
        lost = [k for k in at if at[k] not in s]; back = [k for k in at if at[start] not in D[k]]
        # deux chemins qui n'ont aucun passage en commun, dans le sens de la marche
        E = [(l["a"], l["b"]) for l in o.links] + [(l["b"], l["a"]) for l in o.links] + [(p["a"], p["b"]) for p in o.ports] + [(p["b"], p["a"]) for p in o.ports if p["kind"] != "drop"]
        def two(a, b):
            flow = set(); k = 0
            for _ in range(2):
                came = {a: None}; t = [a]
                while t and b not in came:
                    u = t.pop(0)
                    for i, (x, y) in enumerate(E):
                        if i not in flow and x == u and y not in came: came[y] = (i, u); t.append(y)
                        elif i in flow and y == u and x not in came: came[x] = (i, u); t.append(x)
                if b not in came: break
                k += 1; v = b
                while v != a: i, u = came[v]; flow ^= {i}; v = u
            return k
        K = list(at); In = [k for k in K if k not in ends]; P = [(a, b) for a in In for b in In if a != b]; bad = [(a, b) for a, b in P if two(a, b) < 2]; ok = len(P) - len(bad); one = sorted({b for a, b in bad if sum(q == b for _, q in bad) > len(In) / 2}); path = [start, *tour, end]; trip = sum(D[a].get(at[b], 1e9) for a, b in zip(path, path[1:]))
        # contacts non voulus : deux salles du même étage qui se touchent sans lien
        tied = {frozenset((l["a"], l["b"])) for l in o.links}; seen = []
        for i, a in enumerate(K):
            for b in K[i + 1:]:
                A, B = o.zones[a], o.zones[b]
                if A["floor"] == B["floor"] and frozenset((a, b)) not in tied:
                    ho = ~o.holes if A["floor"] == 0 else True
                    if (grow(A["mask"] & ho, 2) & B["mask"] & ho).any(): seen.append(a + "/" + b)
        area = tot * cell * cell / 144; scr = lambda v: v / 16
        o.facts = dict(area=area, all=len(s) / tot, out=scr(s.get(at[end], 1e9)), farthest=max((scr(s.get(at[k], 0)), k) for k in K), two=ok / len(P), one=one, ends=list(ends), trip=scr(trip), span=(o.w / 16, o.h / 9), zones=len(K), ways=len(o.links) + len(o.ports))
        if show: print(f"{name:8} {len(K)} lieux, {o.facts['ways']} passages | surface {area:.1f} ecrans dans {o.w/16:.1f} x {o.h/9:.1f} | accessible {100*o.facts['all']:.1f}% | sortie {o.facts['out']:.1f} ecrans, plus loin {o.facts['farthest'][0]:.1f} ({o.facts['farthest'][1]}) | parcours obligatoire {o.facts['trip']:.1f} | deux chemins {100*o.facts['two']:.0f}% des paires, hors culs-de-sac voulus {list(ends)}" + (f" | un seul chemin vers {one}" if one else "") + (f" | PERDU {lost}" if lost else "") + (f" | sans retour {back}" if back else "") + (f" | se touchent {seen}" if seen else ""))
        o.D, o.at = D, at
        return o.facts

# ---------- le dessin ----------
def mix(a, c, m, k=1.0): a[m] = a[m] * (1 - k) + rgb(c) * k
def dither(shape, k): return bayer(*shape) < k
def glow(a, x, y, r, c, k=1.0):        # un halo tramé, en trois marches
    h, w = a.shape[:2]; i0, i1, j0, j1 = max(0, int(y - r)), min(h, int(y + r) + 1), max(0, int(x - r)), min(w, int(x + r) + 1)
    if i0 >= i1 or j0 >= j1: return
    Y, X = np.mgrid[i0:i1, j0:j1]; f = np.clip(1 - np.hypot(X - x, Y - y) / r, 0, 1) ** 1.6 * k; q = np.floor(f * 5 + bayer(h, w)[i0:i1, j0:j1]) / 5
    a[i0:i1, j0:j1] = np.minimum(255, a[i0:i1, j0:j1] + rgb(c) * q[..., None])
def disc(a, x, y, r, c, k=1.0):
    h, w = a.shape[:2]; i0, i1, j0, j1 = max(0, int(y - r - 1)), min(h, int(y + r) + 2), max(0, int(x - r - 1)), min(w, int(x + r) + 2)
    if i0 >= i1 or j0 >= j1: return
    Y, X = np.mgrid[i0:i1, j0:j1]; m = np.hypot(X - x, Y - y) <= r; s = a[i0:i1, j0:j1]; s[m] = s[m] * (1 - k) + rgb(c) * k
def crown(a, x, y, r, cols, seed=0, tip=70):   # un arbre de fibres, vu d'au-dessus
    rr = np.random.default_rng(seed); disc(a, x + 1, y + 2, r, "#04060c", .7); disc(a, x, y, r * .9, rgb(cols[0]) * .45); n = int(10 + r * 3.4); h, w = a.shape[:2]
    for i in range(n):
        t = rr.random() * math.tau; l = r * (.55 + .5 * rr.random()); c = rgb(cols[rr.integers(len(cols))]); bend = rr.normal(0, .3)
        for k in np.arange(r * .12, l, .7): q = k / l; X, Y = int(x + math.cos(t + bend * q) * k), int(y + math.sin(t + bend * q) * k * .94);
        if 0 <= X < w and 0 <= Y < h: a[Y, X] = np.minimum(255, c * 1.25 + tip)
def stroke(im, pts, c, w=1): ImageDraw.Draw(im).line([tuple(q) for q in pts], fill=tuple(int(v) for v in rgb(c)), width=w)

def paint(p, th, seed=3):
    """Le fond : dehors, sol, trous, corniches, ponts, cime. th : les teintes du lieu."""
    H, W = p.H, p.W; r = np.random.default_rng(seed); a = np.zeros((H, W, 3)); by = bayer(H, W); n1, n2 = noise(H, W, 40, seed), noise(H, W, 9, seed + 1); G = p.floor[0]; any_ = G | p.holes
    a[:] = rgb(th["out"][0]); mix(a, th["out"][1], n1 + (by - .5) * .3 > .55)
    kind = th.get("around", "crowns")
    if kind == "crowns":
        for _ in range(int(W * H / 170)): x, y = r.random() * W, r.random() * H; crown(a, x, y, 7 + r.random() * 9, [rgb(th["trees"][r.integers(len(th["trees"]))]) * q for q in (.8, 1.0, 1.15)], int(r.integers(1e9)), 14)
    elif kind == "blocks":
        for _ in range(int(W * H / 420)):
            x, y = int(r.random() * W), int(r.random() * H); w, h = r.integers(8, 26), r.integers(8, 22); c = rgb(th["trees"][r.integers(len(th["trees"]))]); a[y:y + h, x:x + w] = c * .6; a[y:y + 1, x:x + w] = c * 1.3; a[y + h:y + h + 4, x:x + w] = c * .3
            for _ in range(5): i, j = y + h + r.integers(0, 4), x + r.integers(0, w); 
            if i < H and j < W: a[i, j] = rgb(th["spark"][r.integers(len(th["spark"]))])
    elif kind == "rock":
        for _ in range(int(W * H / 160)): x, y = r.random() * W, r.random() * H; q = 3 + r.random() * 9; c = rgb(th["trees"][r.integers(len(th["trees"]))]); disc(a, x, y + 1, q, c * .4); disc(a, x, y, q, c * (.7 + .3 * r.random())); disc(a, x - q * .2, y - q * .3, q * .5, c * 1.05)
    elif kind == "waves":
        for y in range(0, H, 3):
            for _ in range(W // 40): x = int(r.random() * W); a[y, x:x + r.integers(6, 26)] = rgb(th["trees"][r.integers(len(th["trees"]))])
    dist = np.zeros((H, W)); m = any_.copy()
    for k in range(9): dist[m] += 1; m = grow(m)
    a *= (.42 + .085 * dist)[..., None]                    # dehors s'éteint en s'éloignant du chemin
    # le sol
    g = np.zeros_like(a); g[:] = rgb(th["ground"][0]); mix(g, th["ground"][1], n1 + (by - .5) * .35 > .52); g *= (.86 + .28 * (np.floor((n2 + (by - .5) * .3) * 4) / 4))[..., None]
    im = Image.fromarray(np.clip(g, 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
    for _ in range(int(W * H / 900)):                      # des pistes de cuivre, ou des planches
        x, y = r.integers(0, W), r.integers(0, H); k = r.integers(8, 34); s = r.choice([-1, 1]); u = r.integers(3, 10); d.line([(x, y), (x + k, y), (x + k + u, y + s * u), (x + k + u + k // 2, y + s * u)], fill=tuple(int(v) for v in rgb(th["ground"][2])))
    g = np.array(im).astype(float); a[G] = g[G]
    up = np.roll(G, 1, 0); up[0] = False; lo = np.roll(G, -1, 0); lo[-1] = False; mix(a, th["edge"], G & ~up, .9); mix(a, rgb(th["ground"][1]) * .5, G & ~lo)
    for k in range(1, 5): s = np.roll(G, k, 0); s[:k] = False; mix(a, rgb(th["ground"][1]) * (.42 - .07 * k), s & ~G & ~p.holes)       # l'épaisseur du sol, au sud
    # les trous : ce qu'on voit de l'étage d'en dessous
    Hh = p.holes & ~G; v = np.zeros_like(a); deep = th["deep"]; v[:] = rgb(deep[0]); mix(v, deep[1], n1 + (by - .5) * .3 > .5)
    for _ in range(int(W * H / (60 if th.get("lights", 1) else 1e9)) if th.get("lights", 1) else 0):
        x, y = int(r.random() * W), int(r.random() * H); c = rgb(th["spark"][r.integers(len(th["spark"]))]); 
        if r.random() < .25: v[y:y + 5:2, x:x + 6:2] = c * .8
        else: v[y, x] = c
    a[Hh] = v[Hh]
    for k in range(5): s = np.roll(~p.holes, k + 1, 0); s[:k + 1] = False; mix(a, rgb(th["wall"]) * (1.05 - .14 * k), s & Hh & (~np.roll(~p.holes, k, 0) if k else True))
    # corniches et souterrains
    for z in [*p.links, *p.zones.values()]:
        if z["floor"] != -1: continue
        m = z["mask"]; seen = m & p.holes & ~G; hid = m & ~seen; c = rgb(th["under"]); sh = np.roll(seen, 3, 0) & p.holes; mix(a, "#05040a", sh & ~seen, .6); a[seen] = c * .8; Y, X = np.mgrid[0:H, 0:W]; a[seen & ((X + Y // 9 * 4) % 7 == 0)] = c * .5; mix(a, c * 1.35, seen & ~np.roll(m, 1, 0))
        a[hid & ((X + Y) % 5 < 2)] = c * .95; e = hid & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); a[e & ((X + Y) % 4 < 3)] = c * 1.3
    p.lamps_ = []
    for l in p.links:                                      # les ponts
        if l["kind"] not in ("bridge", "door"): continue
        m = l["mask"] & (p.holes | (l["kind"] == "door")); m = m if l["kind"] == "bridge" else l["mask"] & ~G | l["mask"]; 
        if l["kind"] == "door": continue
        m = grow(l["mask"] & p.holes, 2) & l["mask"]; mix(a, "#04030a", np.roll(m, 4, 0) & ~m, .55); Y, X = np.mgrid[0:H, 0:W]; pts = np.array(l["pts"]) * p.px; t = pts[-1] - pts[0]; t = t / np.hypot(*t); s = (X * t[0] + Y * t[1]).astype(int); q = (X * -t[1] + Y * t[0]).astype(int); col = [rgb(c) for c in th["bridge"]]
        for i, c in enumerate(col): a[m & (q % len(col) == i)] = c
        mix(a, "#1a1420", m & (s % 12 < 2)); mix(a, "#ffe0b0", m & ~(np.roll(m, 1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)), .8)
    return a
def canopy(p, a, th):                  # par-dessus tout : la cime, et ce qu'elle laisse deviner
    H, W = p.H, p.W; Y, X = np.mgrid[0:H, 0:W]; r = np.random.default_rng(8)
    for l in p.links:
        if l["floor"] == 1: m = l["mask"]; mix(a, "#04060a", np.roll(np.roll(m, 7, 0), 3, 1), .45); 
    for l in p.links:
        if l["floor"] == 1: m = l["mask"]; c = rgb(th["high"]); pts = np.array(l["pts"]) * p.px; t = pts[-1] - pts[0]; t = t / np.hypot(*t); s = (X * t[0] + Y * t[1]).astype(int); a[m] = c * .55; a[m & (s % 5 < 2)] = c * .95; e = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)); a[e] = c * 1.25
    for z in p.zones.values():
        if z["floor"] == 1: m = z["mask"]; c = rgb(th["high"]); mix(a, "#04060a", np.roll(np.roll(m, 7, 0), 3, 1) & ~m, .45); a[m] = c * .62; k = noise(H, W, 4, 3); a[m & (k > .55)] = c * .85; a[m & (k > .72)] = np.minimum(255, c * 1.12); a[m & ~np.roll(m, 1, 0)] = np.minimum(255, c * 1.3); mix(a, c * .3, m & ~np.roll(m, -1, 0))
def tag(im, x, y, s, c="#ffffff", back="#151020"):         # une pastille numérotée
    w = int(width(s, "Jersey10", 13)) + 6; d = ImageDraw.Draw(im); x, y = int(x), int(y); d.rectangle([x - w // 2 - 1, y - 7, x - w // 2 + w, y + 7], fill=back); d.rectangle([x - w // 2, y - 6, x - w // 2 + w - 1, y + 6], fill=tuple(int(v) for v in rgb(c))); text(im, (x - w // 2 + 3, y - 6), s, back, "Jersey10", 13)
def passage(im, q, px):                # échelle, saut, ou passage qui s'ouvre de l'autre côté
    x, y = int(q["at"][0] * px), int(q["at"][1] * px); d = ImageDraw.Draw(im); c = {"ladder": (255, 240, 190), "drop": (255, 130, 70), "lock": (110, 235, 255), "folder": (255, 170, 90), "bus": (255, 214, 80)}[q["kind"]]; k = (14, 8, 18)
    d.rectangle([x - 5, y - 6, x + 5, y + 6], fill=k); d.rectangle([x - 5, y - 6, x + 5, y + 6], outline=c)
    if q["kind"] == "ladder": d.line([(x - 2, y - 4), (x - 2, y + 4)], fill=c); d.line([(x + 2, y - 4), (x + 2, y + 4)], fill=c); [d.line([(x - 2, y + j), (x + 2, y + j)], fill=c) for j in (-3, 0, 3)]
    elif q["kind"] == "drop": d.line([(x, y - 4), (x, y + 3)], fill=c); d.line([(x - 3, y), (x, y + 3), (x + 3, y)], fill=c)
    elif q["kind"] == "lock": d.ellipse([x - 2, y - 4, x + 2, y], outline=c); d.line([(x, y), (x, y + 4)], fill=c); d.point([(x + 1, y + 4), (x + 1, y + 2)], fill=c)
    elif q["kind"] == "bus": d.rectangle([x - 3, y - 3, x + 3, y + 2], fill=c); d.rectangle([x - 2, y - 2, x + 2, y], fill=k); d.point([(x - 2, y + 3), (x + 2, y + 3)], fill=c)
    else: d.rectangle([x - 3, y - 2, x + 3, y + 3], fill=c); d.line([(x - 3, y - 3), (x - 1, y - 3)], fill=c)
def her(im, x, y):
    x, y = int(x), int(y); d = ImageDraw.Draw(im); d.ellipse([x - 5, y - 4, x + 5, y + 5], fill=(60, 230, 255)); d.ellipse([x - 4, y - 3, x + 4, y + 4], fill=(12, 22, 90)); d.line([(x - 2, y - 1), (x - 2, y + 1)], fill="white"); d.line([(x + 1, y - 1), (x + 1, y + 1)], fill="white"); d.point((x, y - 6), fill=(60, 230, 255))
def screen_(im, x, y, px, s="1 écran"): d = ImageDraw.Draw(im); d.rectangle([x, y, x + 16 * px, y + 9 * px], outline=(255, 240, 200)); text(im, (x + 4, y + 9 * px - 15), s, "#fff0c8", back="#0a0812")

def wrap(s, w, f="Jersey10", size=18):
    out = [""]
    for m in s.split(" "): t = (out[-1] + " " + m).strip(); out[-1:] = [t] if width(t, f, size) <= w or not out[-1] else [out[-1], m]
    return out
