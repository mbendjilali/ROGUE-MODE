# Thread Forest sans matériel : la planche du directeur artistique, docs/propositions/foret.png
# python tools/monde/foret_logiciel.py [dossier où écrire aussi une vignette et les mesures en image]
# « Aujourd'hui » n'est pas un souvenir : foret_actuel.png, rangé à côté, est découpé dans le vrai sol du jeu (les vues Board et
# BoardIs de main.tscn, un point pour 3 unités). A, B et le coin de forêt sont peints ici, puis tout passe sous la même lumière,
# recopiée de scene.gdshaderinc, mode4.gdshaderinc et post.gdshader.
from carte import *
OUT = os.path.join(ROOT, "docs", "propositions", "foret.png")
PT = 3.0
SILK, GOLD, INK = "#c3d2c2", "#d9ad55", "#10181a"
CYAN, VIOLET = np.array([.10, .85, .72]), np.array([.62, .40, 1.])
fr = lambda v: v - np.floor(v)
def h1(x, y):
    a, b, c = fr(x * .1031), fr(y * .1031), fr(x * .1031); k = a * (b + 33.33) + b * (c + 33.33) + c * (a + 33.33); return fr((a + k + b + k) * (c + k))
def vnoise(x, y):
    i, j = np.floor(x), np.floor(y); u, v = x - i, y - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (h1(i, j) * (1 - u) + h1(i + 1, j) * u) * (1 - v) + (h1(i, j + 1) * (1 - u) + h1(i + 1, j + 1) * u) * v
def fbm(x, y): return vnoise(x, y) * .55 + vnoise(x * 2.1 + 7, y * 2.1 + 7) * .28 + vnoise(x * 4.3 + 3, y * 4.3 + 3) * .17
sstep = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
def mixc(c, k, m): m = np.asarray(m, float)[..., None]; return c * (1 - m) + np.asarray(k, float) * m
def hx(c, k=1.0): return tuple(int(min(255, v * k)) for v in rgb(c))
def blend(a, b, k): return tuple(int(x * (1 - k) + y * k) for x, y in zip(rgb(a), rgb(b)))

# les petits noms du sol : une police de points, la même que dans tous les explorateurs. Sept lignes, la dernière ligne pleine est la base ; deux de plus dessous
GLYPH = {k: v.split("/") for k, v in (q.split("=", 1) for q in """a=..../..../.##./...#/.###/#..#/.###
b=#.../#.../###./#..#/#..#/#..#/###.|c=..../..../.###/#.../#.../#.../.###|d=...#/...#/.###/#..#/#..#/#..#/.###|e=..../..../.##./#..#/####/#.../.###|f=.##/#../###/#../#../#../#..
h=#.../#.../###./#..#/#..#/#..#/#..#|i=#/./#/#/#/#/#|j=.#/../.#/.#/.#/.#/.#/#.|k=#.../#.../#..#/#.#./##../#.#./#..#|l=#/#/#/#/#/#/#|m=...../...../####./#.#.#/#.#.#/#.#.#/#.#.#
n=..../..../###./#..#/#..#/#..#/#..#|o=..../..../.##./#..#/#..#/#..#/.##.|p=..../..../###./#..#/#..#/#..#/###./#.../#...|q=..../..../.###/#..#/#..#/#..#/.###/...#/...#|r=.../.../#.#/##./#../#../#..|s=..../..../.###/#.../.##./...#/###.
t=.#./.#./###/.#./.#./.#./.##|u=..../..../#..#/#..#/#..#/#..#/.###|w=...../...../#.#.#/#.#.#/#.#.#/#.#.#/.####|x=..../..../#..#/#..#/.##./#..#/#..#|y=..../..../#..#/#..#/#..#/#..#/.###/...#/.##.|.=./././././.#/#|_=..../..../..../..../..../..../####|~=...../...../...../.#..#/#.##.
0=.##./#..#/#..#/#..#/#..#/#..#/.##.|1=.#/##/.#/.#/.#/.#/.#|2=.##./#..#/...#/..#./.#../#.../####|4=..#./.##./#.#./#.#./####/..#./..#.|7=####/...#/...#/..#./..#./.#../.#..|8=.##./#..#/#..#/.##./#..#/#..#/.##.""".replace("|", "\n").split("\n"))}
GLYPH["."] = [".", ".", ".", ".", ".", ".", "#"]
def dotted(t, put):                                       # rend la largeur
    x = 0
    for ch in t:
        g = GLYPH.get(ch, ["..."])
        for j, row in enumerate(g):
            for i, v in enumerate(row):
                if v == "#" and put: put(x + i, j)
        x += len(g[0]) + 1
    return x - 1

# ---------- le sol : une toile en points de 3 unités, et ce qui y luit ----------
class Floor:
    def __init__(s, w, h, seed=0, tiles=True):
        s.w, s.h, s.r = w, h, np.random.default_rng(seed); y, x = np.mgrid[0:h, 0:w]; ox, oy = seed * 137 % 900, seed * 71 % 500
        # le vernis du jeu (board.gdshader), mais rangé en carreaux de 8 points, comme un motif de fond d'écran
        q = 8 if tiles else 1; X, Y = (x + ox) // q * q + q / 2, (y + oy) // q * q + q / 2; d = bayer(h, w) - .5
        k = fbm(X / 74, Y / 74) * 3.4 - .2 + d * .5; hue = fbm(X / 190 + 20, Y / 190 + 20) + d * .06
        A = np.array([[.150, .330, .285], [.175, .385, .310], [.215, .440, .335]]); B = np.array([[.155, .270, .365], [.180, .315, .420], [.220, .365, .465]])
        i = np.clip(np.floor(k), 0, 2).astype(int); a = np.where((hue > .54)[..., None], B[i], A[i])
        if tiles: a = a * np.where(((x + ox) % 8 == 0) | ((y + oy) % 8 == 0), .93, 1.)[..., None]
        s.im = Image.fromarray((a * (.97 + .06 * h1(x + ox, y + oy))[..., None] * 255).clip(0, 255).astype("uint8")); s.glow = Image.new("RGB", (w, h)); s.d = ImageDraw.Draw(s.im); s.g = ImageDraw.Draw(s.glow); s.d.fontmode = "1"; s.g.fontmode = "1"
        s.top = np.zeros((h, w), bool); s.discs = []
    def px(s, x, y, c, w=1, h=1): s.d.rectangle([x, y, x + w - 1, y + h - 1], fill=hx(c) if isinstance(c, str) else c)
    def lit(s, x, y, c, w=1, h=1): s.g.rectangle([x, y, x + w - 1, y + h - 1], fill=hx(c))
    def at(s, x, y): return s.im.getpixel((int(min(max(x, 0), s.w - 1)), int(min(max(y, 0), s.h - 1))))
    def text(s, x, y, t, c="#dfe9d8", k=.85):
        c = blend("#%02x%02x%02x" % s.at(x, y), c, k); dotted(t, lambda i, j: s.px(x + i, y + j, c))
    def bevel(s, x, y, w, h, face, up=True, soft=1.0):
        hi, lo = blend(face, "#ffffff", .45 * soft), blend(face, "#000814", .5 * soft); a, b = (hi, lo) if up else (lo, hi); s.px(x, y, face, w, h); s.px(x, y, a, w, 1); s.px(x, y, a, 1, h); s.px(x, y + h - 1, b, w, 1); s.px(x + w - 1, y, b, 1, h)
    # --- A : l'arborescence ---
    def dots(s, pts, tint="#a9cdb8", live=None):          # une ligne pointillée, un point sur deux ; live : où passe le signal
        n = 0
        for (x, y), (u, v) in zip(pts, pts[1:]):
            m = max(abs(u - x), abs(v - y))
            for i in range(m + 1):
                p, q = x + (u - x) * i // max(m, 1), y + (v - y) * i // max(m, 1)
                if (p + q) % 2 == 0: s.px(p, q, tint)
                if live and live[0] <= n < live[0] + 9: s.px(p, q, live[1]); s.lit(p, q, live[1])
                n += 1
    def plus(s, x, y, open_=False):                       # la case [+] ou [-], centrée
        s.px(x - 4, y - 4, INK, 9, 9); s.px(x - 3, y - 3, GOLD, 7, 7); s.px(x - 2, y - 2, "#22393a", 5, 5); s.px(x - 1, y, "#f4e6bc", 3, 1)
        if not open_: s.px(x, y - 1, "#f4e6bc", 1, 3)
    def folder(s, x, y, c="#d9ad55"):
        s.px(x, y - 4, INK, 6, 2); s.px(x, y - 3, INK, 12, 9); s.px(x + 1, y - 3, hx(c, 1.05), 4, 1); s.px(x + 1, y - 2, c, 10, 7); s.px(x + 1, y - 1, hx(c, 1.25), 10, 1); s.px(x + 1, y + 4, hx(c, .7), 10, 1)
    def page(s, x, y, c="#cdd8cf"):
        s.px(x, y - 5, INK, 9, 11); s.px(x + 1, y - 4, c, 7, 9); s.px(x + 6, y - 4, INK, 2, 2); s.px(x + 5, y - 3, hx(c, .7), 2, 1)
        for i in range(3): s.px(x + 2, y - 1 + i * 2, "#5f7f86", 5 if i < 2 else 3, 1)
    def tree(s, x, y, rows, live=-1):                     # rows : (profondeur, nom, « + », « - » ou « . »)
        last = {}
        for i, (n, name, what) in enumerate(rows):
            X, Y = x + n * 13, y + i * 12
            if n: up = last[n - 1]; s.dots([(X - 13 + 6, up + 7), (X - 13 + 6, Y)]); 
            if n: s.dots([(X - 7, Y), (X + 1, Y)], live=(0, "#7dffd8") if live == i else None)
            last[n] = Y
        for i, (n, name, what) in enumerate(rows):
            X, Y = x + n * 13, y + i * 12
            if n and what != ".": s.plus(X - 7, Y, what == "-")
            (s.page if what == "." else s.folder)(X + 1, Y); s.text(X + (13 if what == "." else 16), Y - 3, name)
    def ghost(s, x, y, w, h, name):                       # le contour pointillé d'une fenêtre qu'on déplace : l'empreinte d'une puce absente
        for i in range(0, w, 2): s.px(x + i, y, SILK); s.px(x + i, y + h, SILK); s.px(x + i, y + 9, SILK)
        for i in range(0, h, 2): s.px(x, y + i, SILK); s.px(x + w, y + i, SILK)
        s.text(x + 3, y + 2, name, k=.7); [s.px(x + w - 5 - 4 * i, y + 4, GOLD, 2, 2) for i in range(2)]
    def lane(s, way, kind="A"):                           # la piste des porteurs. A : une ligne choisie, son cadre pointillé, des flèches de menu
        P = path(way); m = np.zeros((s.h, s.w)) + 99; y, x = np.mgrid[0:s.h, 0:s.w]
        for a, b in zip(P[::3], P[3::3]): m = np.minimum(m, seg(x, y, a, b))
        a = np.array(s.im); e = (m < 5.5) & (m >= 4.4); f = m < 4.4
        a[m < 6.4] = (a[m < 6.4] * .8).astype("uint8")
        a[f] = rgb("#47867f") if kind == "A" else np.where(((x + y) % 2 == 0)[..., None], rgb("#5d978c"), rgb("#467c78"))[f]
        a[e] = np.where(((x + y) // 2 % 2 == 0)[..., None], rgb("#f1ecc4"), rgb("#3c6a66"))[e] if kind == "A" else rgb("#24474a")
        s.im.paste(Image.fromarray(a))
        for i in range(8, len(P) - 4, 13 if kind == "A" else 999):
            d = np.array(P[i + 3]) - np.array(P[i]); d = d / np.hypot(*d); c = np.array(P[i])
            for t in range(4):
                for w in np.arange(-3 + t, 3.1 - t, .5): q = c + d * t + np.array([-d[1], d[0]]) * w; s.px(int(q[0]), int(q[1]), "#b4ecd2")
        return P
    # --- B : les barres de défilement ---
    def scroll(s, x, y, n, wide=9, side=False, thumb=(.3, .3), busy=False, face="#8fb0a4"):
        w, h = (n, wide) if side else (wide, n); s.px(x - 1, y - 1, INK, w + 2, h + 2)
        for j in range(h):
            for i in range(w):
                s.px(x + i, y + j, "#6f9d90" if (i + j) % 2 else "#3f706c")
        room = n - 2 * wide; t0 = wide + int(room * thumb[0]); tl = max(5, int(room * thumb[1]))
        for k, (o, l) in enumerate(((0, wide), (n - wide, wide), (t0, tl))):
            X, Y, W, H = (x + o, y, l, wide) if side else (x, y + o, wide, l); s.bevel(X, Y, W, H, "#e0b765" if k == 2 and busy else face)
            if k == 2:
                if busy: [s.lit(X + 1 + i, Y + 1 + j, "#5a4418") for j in range(H - 2) for i in range(W - 2)]
                continue
            q = wide // 2; r = max(1, wide // 2 - 2); f = -1 if k == 0 else 1
            for i in range(r + 1):
                a = q + f * (r - i) - f * (r // 2); s.px(X + a if side else X + q - i, Y + q - i if side else Y + a, INK, 1 if side else 2 * i + 1, 2 * i + 1 if side else 1)
    def group(s, x, y, w, h, name):                       # un cadre de boîte de dialogue, gravé
        s.bevel(x, y, w, h, "#%02x%02x%02x" % s.at(x + 3, y + 3), False, .7); s.bevel(x + 1, y + 1, w - 2, h - 2, "#%02x%02x%02x" % s.at(x + 3, y + 3), True, .5); s.text(x + 5, y + 4, name)
    # --- ce qui tient debout ---
    def disc(s, x, y, r, pic):
        a = np.array(s.im).astype(float); Y, X = np.mgrid[0:s.h, 0:s.w]; d = np.hypot(X + .5 - x, Y + .5 - y)
        for q, k in ((r + 4, .38), (r + 1.7, .55)): a[d < q] = a[d < q] * (1 - k) + np.array([5, 13, 18]) * k
        c, m = pic((X + .5 - x), (Y + .5 - y), r); a[m] = c[m]; s.im.paste(Image.fromarray(a.clip(0, 255).astype("uint8"))); g = np.array(s.glow); g[d < r] = 0; s.glow.paste(Image.fromarray(g)); s.top |= d < r; s.discs.append((x * PT, y * PT, r * PT))
    def number(s, x, y, t, c="#ffdf9e"): x, y = round(x - dotted(t, None) / 2), round(y - 3.5); dotted(t, lambda i, j: (s.px(x + i, y + j, c), s.lit(x + i, y + j, hx_(c, .45))))
    def crown(s, x, y, r, t, seed=1):                     # l'arbre à threads d'aujourd'hui, recopié de board.gd (_tree)
        R = np.random.default_rng(seed); s.disc(x, y, r, lambda X, Y, r: (np.zeros(X.shape + (3,)) + rgb(t[0]) * .62, np.hypot(X, Y) < r * .95)); curl = (1 if seed % 2 else -1) * (.55 + .6 * R.random()); n = int(r * 6.3)
        for i in range(n):
            a = i * math.tau * .618034 + R.uniform(-.05, .05); far = r * (R.uniform(.80, 1.03) if i > n * .35 else R.uniform(.45, .85)); tone, tip = R.random(2); q = None
            for k in range(1, 8):
                u = k / 7; b = a + curl * u ** 1.4; p = (x + math.cos(b) * far * u, y + math.sin(b) * far * u); c = tuple(int(v) for v in (rgb(t[0]) * (1 - u) + rgb(t[1] if tone < .6 else t[2]) * u) * (.80 + .35 * u * tone))
                if q: s.d.line([q, p], fill=c)
                q = p
            if tip < .55: s.px(int(q[0]), int(q[1]), t[3] if tip < .3 else t[2])
            if tip < .30: s.lit(int(q[0]), int(q[1]), t[3])
        for k, c in ((.21, "#0f1216"), (.17, t[1]), (.10, "#0f1216"), (.05, GOLD)): s.d.ellipse([x - r * k, y - r * k, x + r * k, y + r * k], fill=hx(c))
    def socket(s, x, y): x, y = int(x), int(y); s.px(x - 13, y - 13, "#171b22", 26, 26); s.px(x - 11, y - 11, "#3d434c", 22, 22); [s.px(x + a, y + b, "#a9adb0", 2, 2) for a in (-9, 8) for b in (-9, 8)]
    def porters(s, P, every=17, seed=3, first=6):         # les petits programmes de swarm_view.gd
        R = np.random.default_rng(seed)
        for i in range(first, len(P) - 3, every):
            i += int(R.integers(-4, 5)); i = min(max(i, 0), len(P) - 4); x, y = (int(v) for v in P[i]); c = ["#e07f9e", "#a9c46a", "#e8935a", "#e8d9b8"][R.integers(4)]; b = ["#f2b84b", "#e8647a", "#9bd06a", "#b9bfa6", "#c792f0", "#f4ead2"][R.integers(6)]; left = P[i + 3][0] < P[i][0]
            for k, (row, tone) in enumerate(((".###.", 1.25), ("#####", 1), ("#####", 1), ("#####", .75))):
                for j in range(5):
                    if row[j] == "#": s.px(x - 2 + j, y - 4 + k, hx(c, tone)); s.lit(x - 2 + j, y - 4 + k, hx_(c, .4 * tone))
            s.px(x - 2, y + 1, INK, 5, 1); [s.px(x - 2 + j, y - 3, "#1a0f1c") for j in ((0, 2) if left else (2, 4))]
            for k in range(4): s.px(x - 2, y - 8 + k, hx(b, 1.35 if k == 0 else .65 if k == 3 else 1), 4, 1); s.lit(x - 2, y - 8 + k, hx_(b, .4), 4, 1)
def hx_(c, k): return "#%02x%02x%02x" % hx(c, k)
def seg(x, y, a, b): vx, vy = b[0] - a[0], b[1] - a[1]; u = np.clip(((x - a[0]) * vx + (y - a[1]) * vy) / max(1e-9, vx * vx + vy * vy), 0, 1); return np.hypot(x - a[0] - vx * u, y - a[1] - vy * u)
def path(way, r=16):                                      # un chemin aux angles arrondis, un point par pas
    P = [np.array(way[0], float)]
    for a, b, c in zip(way, way[1:], way[2:]):
        a, b, c = (np.array(v, float) for v in (a, b, c)); u, v = (a - b) / np.hypot(*(a - b)), (c - b) / np.hypot(*(c - b)); P += [(1 - t) ** 2 * (b + u * r) + 2 * t * (1 - t) * b + t * t * (b + v * r) for t in np.linspace(0, 1, 9)]
    P.append(np.array(way[-1], float)); o = []
    for a, b in zip(P, P[1:]): n = max(1, int(round(np.hypot(*(b - a))))); o += [tuple(a + (b - a) * i / n) for i in range(n)]
    return o

# ---------- les objets ronds : chacun reçoit x, y depuis son centre et son rayon, en points ----------
COPPER = [rgb(c) for c in ("#3a1c12", "#7c3d1e", "#a85a2a", "#d98a48", "#f3bb78")]
def loop(X, Y, r):                                        # bobine A : deux flèches qui se courent après, en segments de cuivre
    d, a = np.hypot(X, Y) / r, np.arctan2(Y, X) / math.tau % 1; c = np.zeros(X.shape + (3,)) + rgb("#4c281c"); c[d > .95] = COPPER[0]; n = 8
    for h in (0, .5):
        u = (a - h) % 1 / .5; k = np.floor(u / .64 * n) / n; body = (u > .03) & (u < .66) & (d > .58) & (d < .87); tone = np.array(COPPER)[np.clip((2.1 + k * 1.9 + (bayer(*X.shape) - .5) * .5).astype(int), 1, 3)]; c[body] = tone[body]
        c[body & (u / .64 * n % 1 < 1.15 * n / .64 / (math.pi * r * .72))] = COPPER[1] * .8
        t = (h + .62 * .5) * math.tau; ex, ey = X * math.cos(t) + Y * math.sin(t), -X * math.sin(t) + Y * math.cos(t); tip = .50 * r; w = (.36 * r) * (1 - ey / tip); q = abs(ex + ey * .42 - .725 * r)
        head = (ey > -.5) & (ey < tip) & (d < .98); c[head & (q < w + 1.2)] = COPPER[0]; c[head & (q < w)] = COPPER[4]; c[head & (q < w) & (ex + ey * .42 < .725 * r)] = COPPER[3] * 1.06
    c[d < .47] = rgb("#241a18"); c[d < .41] = rgb("#29484a"); return c, d < 1
def clock(X, Y, r):                                       # bobine B : une horloge, soixante traits de cuivre et deux aiguilles
    d, a = np.hypot(X, Y) / r, np.arctan2(Y, X); c = np.zeros(X.shape + (3,)) + COPPER[0]; n = int(r * 2.2) // 4 * 4; i = np.floor((a / math.tau % 1) * n).astype(int); ring = (d > .66) & (d < .96); c[ring] = np.array([COPPER[3], COPPER[2], COPPER[1]])[i % 3][ring]
    c[d < .66] = rgb("#15110f"); c[d < .60] = rgb("#2d5450")
    for k in range(12):
        t = k * math.tau / 12; R = .80 if k % 3 == 0 else .52
        if k % 3 == 0: m = np.maximum(abs(X - math.cos(t) * r * R), abs(Y - math.sin(t) * r * R)) < 2; c[m] = COPPER[4]
        else: m = np.hypot(X - math.cos(t) * r * R, Y - math.sin(t) * r * R) < .75; c[m] = rgb("#8fc0b0")
    for t, l, w in ((-2.5, .36, 1.25), (-.75, .52, .9)): c[seg(X, Y, (0, 0), (math.cos(t) * r * l, math.sin(t) * r * l)) < w] = rgb("#fff0cc")
    return c, d < 1
def pie(a0=-1.9, used=.62, more=.2, tint="#9aa3b4", hot="#c0668c", third="#d8cfa8"):
    def f(X, Y, r):                                       # condensateur A : un camembert d'espace disque, avec son épaisseur
        x, y = X + .6, Y + 2.2; R = r - 2.4; d, a = np.hypot(x, y) / R, (np.arctan2(y, x) - a0) / math.tau % 1; c = np.zeros(X.shape + (3,)) + rgb("#1d2036"); all_ = np.hypot(X, Y) < r
        k = np.where(a < used, 0, np.where(a < used + more, 1, 2)); C = np.array([rgb(tint), rgb(hot), rgb(third)])
        aa = (np.arctan2(Y, X) - a0) / math.tau % 1; kk = np.where(aa < used, 0, np.where(aa < used + more, 1, 2)); side = all_ & (np.hypot(X, Y) < r - 1); c[side] = (C * .60)[kk][side]      # la tranche
        top = d < 1; c[top] = C[k][top]; h = top & (k == 1) & ((X.astype(int) + Y.astype(int)) % 2 == 0); c[h] = rgb(hot) * .74
        rim = top & (d > 1 - 1.3 / R) & (x + y < 0); c[rim] = np.minimum(255, c[rim] * 1.28)
        for t in (0, used, used + more):
            b = a0 + t * math.tau; e = (math.cos(b) * R, math.sin(b) * R); c[top & (seg(x, y, (0, 0), e) < .85)] = rgb("#23263c")
        return c, all_
    return f
def radio(on=True, face="#aab3b8", body="#232a4a"):
    def f(X, Y, r):                                       # condensateur B : un bouton radio, creusé
        d = np.hypot(X, Y); up = X + Y < 0; c = np.zeros(X.shape + (3,)) + rgb(body) * .8; m = d < r - 1.5; c[m] = np.where(up[..., None], rgb("#3a4058"), rgb("#e4e8e4"))[m]
        m = d < r - 4; c[m] = np.where(up[..., None], rgb("#22263c"), rgb("#c0c6c8"))[m]; m = d < r - 6.5; c[m] = rgb(face); q = m & (X - Y * -1 > r * .5) & ((X.astype(int) + Y.astype(int)) % 2 == 0); c[q] = rgb(face) * .9
        if on: c[d < r * .30] = rgb("#3c4468")
        return c, d < r
    return f

# ---------- la lumière du jeu ----------
AMB = np.array([.30, .37, .58])
def sb(x, y, b, r): qx, qy = abs(x - b[0] - b[2] / 2) - b[2] / 2 + r, abs(y - b[1] - b[3] / 2) - b[3] / 2 + r; return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r
def shade_box(x, y, L, b, t):
    a, c = np.full(x.shape, 1 / (1 + t)), np.ones(x.shape); X, Y = x - L[0], y - L[1]
    for _ in range(14): m, n = a + (c - a) * .34, a + (c - a) * .66; k = sb(L[0] + X * m, L[1] + Y * m, b, 4) < sb(L[0] + X * n, L[1] + Y * n, b, 4); c, a = np.where(k, n, c), np.where(k, a, m)
    u = (a + c) / 2; return sb(L[0] + X * u, L[1] + Y * u, b, 4) / u
def shade_disc(x, y, L, q, t): X, Y = x - L[0], y - L[1]; cx, cy = q[0] - L[0], q[1] - L[1]; u = np.clip((cx * X + cy * Y) / np.maximum(X * X + Y * Y, 1e-4), 1 / (1 + t), 1); return (np.hypot(X * u - cx, Y * u - cy) - q[2]) / u
def render(alb, glow, top, S, lamps, discs=(), wins=(), foes=(), her_=None, look=(1, 0), t=2.4, bulbs=()):
    """alb : le sol, un pixel par point ; S : pixels d'écran par point. Rend l'image et la carte de l'ombre."""
    H, W = alb.shape[0] * S, alb.shape[1] * S; y, x = np.mgrid[0:H, 0:W]; x, y = (x + .5) * PT / S, (y + .5) * PT / S; up = lambda a: a.repeat(S, 0).repeat(S, 1); alb, glow, solid = up(alb), up(glow), up(top.astype(float)); L = np.zeros((H, W, 3)); high = L.copy(); sd = np.full((H, W), -1e5)
    for l in lamps:                                       # x, y, portée, éclat, direction, demi-angle ; un regard n'éclaire pas ce qui lui fait de l'ombre
        X, Y = l[0] - x, l[1] - y; d = np.hypot(X, Y); far = l[2]; s = far - d; eye = len(l) > 4; in_ = 0 if eye else 9
        if eye: s = np.minimum(s, np.maximum((l[5] - abs((np.arctan2(-Y, -X) - l[4] + math.pi) % math.tau - math.pi)) * d, 60 - d))
        bare = s.copy()
        for w in wins: s = np.minimum(s, shade_box(x, y, l, (w[0] + in_, w[1] + in_, w[2] - 2 * in_, w[3] - 2 * in_), 50))
        for q in discs:
            if math.dist(q[:2], l[:2]) - q[2] < far: s = np.minimum(s, shade_disc(x, y, l, (q[0], q[1], q[2] - in_), 50))
        k = np.clip(1 - d / far, 0, 1); soft = 2 + 11 * d / far; waves = .90 + .16 * (fr(d / 26 - t * (1.6 if eye else .55)) > .62); tint = (np.array([1, .66, .30]) * (1 - k[..., None]) + np.array([1, .84, .56]) * k[..., None]) * ((.42 + 1.05 * k * k) * l[3] * waves * .94)[..., None]
        L += tint * sstep(-soft, 3, s)[..., None]; high += tint * sstep(-16, 16, bare)[..., None]; sd = np.maximum(sd, s)
    L = L * (1 - solid[..., None]) + np.maximum(L, high * .92) * solid[..., None]; lr = L[..., :1]
    grey = (alb @ np.array([.36, .44, .20]))[..., None] * 1.45; c = alb * AMB * (1 - .22 * 0) * (1 - .6 * np.minimum(lr * 1.6, 1)) + (alb * .34 + grey * .66) * L
    c = c + glow * 1.0 * (1 - .5 * np.minimum(lr, 1)); c += np.array([1, .72, .42]) * (.30 * np.exp(-((sd - 1) / 2.2) ** 2))[..., None]
    shade = (sd < -14) & (solid < .5)
    for b in bulbs:
        q = np.hypot(x - b[0], y - b[1]); h = np.hypot(x - b[0] + 4, y - b[1] + 5); c += np.array([1, .62, .28]) * (.34 * np.exp(-np.maximum(q - 15, 0) / 16))[..., None]; c = mixc(c, (.16, .12, .14), sstep(24, 22.6, q)); g = sstep(16, 2, h)[..., None]; c = mixc(c, np.array([1, .72, .36]) * (1 - g) + np.array([1.25, 1.12, .92]) * g, sstep(17.6, 16.2, q))
    for w in wins:
        q = sb(x, y, w, 8); c *= (1 - .38 * np.exp(-np.maximum(q, 0) / 9) * (q >= 0))[..., None]; pic = w[4]((W, H), S / PT); m = sstep(.8, -.6, q); k = pic * (np.array([.66, .69, .82]) + np.minimum(high, .9) * .42); c = mixc(c, k, m); shade &= q > 6
    for f in foes: c = sentinel(c, x, y, f, t); shade &= np.hypot(x - f[0], y - f[1]) > 75
    if her_: c = her(c, x, y, her_, look, t); shade &= np.hypot(x - her_[0], y - her_[1]) > 80
    return c, shade, (sd > 8) & (solid < .5), (solid > .5) & (high[..., 0] > .3)
def sentinel(c, x, y, f, t):                              # scene.gdshaderinc, au calme
    TEAL = np.array([.42, .95, .82]); hw, hh = 34, 31; fx, fy = x - f[0] + hw, y - f[1] + hh; q = sb(fx, fy, (0, 0, 68, 62), 6); c = c * (1 - .38 * np.exp(-np.maximum(q, 0) / 9) * (q >= 0))[..., None]; c += TEAL * (.22 * np.exp(-np.maximum(q, 0) / 16) * (q >= 0))[..., None]
    k = (fy / 14)[..., None]; T = np.array([.357, .341, .310]) * (1 - k) + np.array([.227, .216, .196]) * k
    for j in range(3): T = mixc(T, (.925, .416, .200) if j == 0 else (.553, .529, .486), sstep(.6, -.6, np.hypot(fx - 9 - j * 9, fy - 7.5) - 3))
    B = np.array([.05, .10, .09]) + (.035 * (fr(fy / 6) > .5))[..., None]; gx, gy = np.floor((fx - hw) / 3) * 3 + 1.5, np.floor((fy - hh) / 3) * 3 + 1.5; white = np.hypot(gx / 23, gy / 12.5) < 1; B = mixc(B, (.62, .95, .86), white); B = mixc(B, (.03, .06, .06), white & (np.hypot(gx - math.cos(f[2]) * 9, gy - math.sin(f[2]) * 4) < 6.5))
    ex, ey = fx - 6, fy - (62 - 13); bar = (ex > 0) & (ey > 0) & (ex < 56) & (ey < 7); B = mixc(B, (.30, .82, .70), bar & (fr(ex / 56 * 5) > .12)); T = np.where((fy > 14)[..., None], B, T); k = T * .86 + T * TEAL * .25 + TEAL * (.55 * np.exp(-((q + 1.2) / 1.6) ** 2))[..., None]; return mixc(c, k, sstep(.8, -.6, q))
def her(c, x, y, at, look, t):                            # mode4.gdshaderinc, éveillée et au calme
    gx, gy = np.floor((x - at[0]) / 3 + .5), np.floor((y - at[1]) / 3 + .5); X, Y = gx * 3, gy * 3; T = math.floor(t * 12) / 12; m = np.full(x.shape, 1e5)
    def bl(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b * (1 - h) + a * h - k * h * (1 - h)
    for i in range(7): m = bl(np.hypot(X, Y) - max(23 - i * 3.2, 0), m, 13)
    m += (vnoise(X * .10 + 3 + 50, Y * .10 + T * 2.4 + 50) - .5) * 6.5
    for (u, ox) in ((.42, 5), (.70, -7)):
        rise = 30; m = bl(m, np.hypot((X - ox) * 1.2, (Y + 13 + rise * u) * .72) - 10.5 * (1 - u), 9 * (1 - u) + 1)
    by = np.tile(BAYER, (1, 1))[(gy.astype(int)) % 4, (gx.astype(int)) % 4] - .5; tone = (-m + by * 2.6) / 3.3 + (vnoise(X * .15 + 57, Y * .15 + T * 2 + 50) - .5) * 1.5
    k = np.array([[.30, .93, 1.], [.07, .52, 1.], [.09, .19, .80], [.045, .055, .235]])[np.where(tone < 1, 0, np.where(tone < 2, 1, np.where(tone < 3.1, 2, 3)))]
    c = c + np.array([.10, .40, 1.]) * (.28 * np.exp(-np.maximum(m, 0) / 17) * (m >= 0))[..., None]; c = mixc(c, k, m <= 0); e = np.zeros(x.shape); glow = e.copy()
    for s in (-1, 1): vx, vy = x - at[0] - look[0] * 6 - s * 7.8, y - at[1] - look[1] * 6 + 3; e = np.maximum(e, sstep(1.15, .85, np.hypot(vx / 3.5, vy / 7.2))); glow = np.maximum(glow, np.exp(-np.hypot(vx, vy) / 6))
    return mixc(c + np.array([.20, .55, 1.]) * (glow * .5)[..., None], (1, 1, 1), e)
def blur(c, n):                                           # un halo, comme les mipmaps de post
    h, w = c.shape[:2]; im = [Image.fromarray(c[..., i].astype("float32")).resize((max(1, w // n), max(1, h // n)), Image.BOX).resize((w, h), Image.BICUBIC) for i in range(3)]; return np.stack([np.array(i) for i in im], -1)
def tube(c, S):                                           # post.gdshader : halo, couleurs, balayage. Sans la courbure ni le grain
    b = blur(c, 8) * .3 + blur(c, 16) * .35 + blur(c, 32) * .35; b = np.maximum(b, 0); c = c + b * b * .30 + np.maximum(b - .45, 0) * np.array([.14, .24, .52]) * .35; c = np.where(c > .7, 1 - .3 * np.exp(-(c - .7) / .3), c); W = np.array([.3, .59, .11]); l = (c @ W)[..., None]; c = l + (c - l) * .84; c = c * .7 + c * c * (3 - 2 * c) * .3
    z = np.array([.030, .020, .036]); c = z + c * (np.array([.93, .97, .98]) - z); l = np.clip(c @ W, 0, 1)[..., None]; line = np.zeros((c.shape[0], 1, 1)); line[S - 1::S] = 1; return np.clip(c * (1 - (.17 - .10 * l) * line) * 1.14, 0, 1)

# ---------- les fenêtres nettes ----------
def window(w, h, title, lines, dark=True):
    def at(x, y):
        def paint(size, k):
            q = 3; s = k * q; im = Image.new("RGB", (int(w * s), int(h * s)), hx("#2c0f24" if dark else "#f6f1ea")); d = ImageDraw.Draw(im)
            for i in range(int(28 * s)): d.line([(0, i), (w * s, i)], fill=blend("#5b574f", "#3a3732", i / (28 * s)))
            for i, c in enumerate(("#ec6a33", "#8d877c", "#8d877c")): X, Y = (16 + 19 * i) * s, 14 * s; d.ellipse([X - 7.5 * s, Y - 7.5 * s, X + 7.5 * s, Y + 7.5 * s], fill=hx("#2a2824")); d.ellipse([X - 6 * s, Y - 6 * s, X + 6 * s, Y + 6 * s], fill=hx(c))
            d.text((73 * s, 14 * s), title, font=font("Jersey10", int(22 * s)), fill=hx("#efe6da"), anchor="lm")
            for i, t in enumerate(lines): d.text((14 * s, (46 + i * 24) * s), t, font=font("VT323", int(21 * s)), fill=hx("#e9dccf" if dark else "#1f1218"), anchor="lm")
            im = im.resize((int(w * k), int(h * k)), Image.LANCZOS); o = Image.new("RGB", size); o.paste(im, (int(x * k), int(y * k))); return np.array(o) / 255.
        return (x, y, w, h, paint)
    return at

# ---------- les cases ----------
CW, CH, GAP = 620, 288, 10
def lighted(F, S, lamps, **k): return render(np.array(F.im) / 255., np.array(F.glow) / 255., F.top, S, lamps, F.discs, **k)
def now(y, w, h, disc=None):                              # le vrai sol du jeu, et ce qui y vit (board_is)
    a = np.array(Image.open(os.path.join(HERE, "foret_actuel.png")).convert("RGB")) / 255.; alb, is_ = a[y:y + h, :w], a[y:y + h, 155:155 + w]
    run = fr(is_[..., 0] * 9 - .42 * 2.4); sig = (is_[..., 1] > .12) & (is_[..., 1] < .4) & (is_[..., 0] > .004); g = np.where((is_[..., 1] > .33)[..., None], VIOLET, CYAN) * (sig * (sstep(.9, 1, run) * 1.05 + .035))[..., None] + alb * (is_[..., 2] * .8)[..., None]
    F = Floor(w, h); F.im = Image.fromarray((alb * 255).astype("uint8")); F.glow = Image.fromarray((g.clip(0, 1) * 255).astype("uint8")); F.d = ImageDraw.Draw(F.im); F.g = ImageDraw.Draw(F.glow)
    if disc: Y, X = np.mgrid[0:h, 0:w]; F.top = np.hypot(X + .5 - disc[0], Y + .5 - disc[1]) < disc[2]; F.discs = [tuple(v * PT for v in disc)]
    return F
LAMP = (145.5 * PT, 14.7 * PT, 330, 1.); LANE = [(17, -8), (17, 80)]
def ground(kind):
    if kind == "now": F = now(0, 155, 72); F.porters(path(LANE), 15, 5)
    elif kind == "A":
        F = Floor(155, 72, 5); F.ghost(84, 3, 45, 22, "core_0")
        for i in range(3): F.dots([(122 + i * 4, 72), (122 + i * 4, 48 - i * 5), (154, 48 - i * 5)], live=(12 + i * 9, "#7dffd8") if i != 1 else None)
        F.tree(28, 8, [(0, "threads", "-"), (1, "idle", "+"), (1, "sort", "-"), (2, "a.tmp", "."), (2, "b.tmp", "."), (1, "wait", "+")], 2)
        F.dots([(97, 32), (97, 70)]); F.plus(97, 32); F.dots([(97, 50), (110, 50)], live=(2, "#c79bff")); F.page(110, 50); F.plus(97, 66); F.dots([(101, 66), (109, 66)]); F.folder(109, 66); F.porters(F.lane(LANE), 15, 5)
    else:
        F = Floor(155, 72, 5); F.group(74, 4, 46, 22, "core_0"); F.scroll(34, 4, 64, 9, False, (.15, .3), True); F.scroll(47, 4, 64, 9, False, (.55, .2)); F.scroll(64, 34, 87, 9, True, (.3, .28), True); F.scroll(64, 47, 87, 9, True, (.05, .5)); F.scroll(64, 60, 87, 7, True, (.6, .16)); F.scroll(60, 4, 26, 7, False, (.4, .3))
        P = F.lane([(17, -8), (17, 80)], "B"); F.bevel(12, 0, 10, 9, "#8fb0a4"); [F.px(17 - i, 3 + i, INK, 2 * i + 1, 1) for i in range(3)]; F.bevel(12, 63, 10, 9, "#8fb0a4"); [F.px(17 - i, 68 - i, INK, 2 * i + 1, 1) for i in range(3)]; F.porters(P[17:-17], 15, 5)
    F.socket(145.5, 14.7); return lighted(F, 4, [LAMP], bulbs=[LAMP])
def thing(kind, what):
    at = {"coil": (45.3, 28.6, 23.), "cap": (44.7, 28.3, 21.7)}[kind]
    if what == "now": F = now(72 if kind == "coil" else 130, 124, 58, at)
    else:
        F = Floor(124, 58, 9 if kind == "coil" else 12)
        F.dots([(98, 0), (98, 57)]); 
        for y, n, k in ((9, "+", 0), (30, "+", 1), (50, ".", 0)): F.dots([(98, y), (108, y)], live=(0, "#7dffd8") if k else None); F.plus(98, y) if n == "+" else None; (F.folder if n == "+" else F.page)(109, y)
        F.dots([(0, 6), (12, 6), (12, 57)]); F.plus(12, 6, True); F.disc(*at, {("coil", "A"): loop, ("coil", "B"): clock, ("cap", "A"): pie(), ("cap", "B"): radio()}[kind, what])
        if (kind, what) == ("coil", "A"): F.number(at[0], at[1], "42")
    return lighted(F, 5, [(-75, -60, 520, 1.)])

# ---------- le coin de forêt ----------
def corner():
    F = Floor(470, 190, 3); L = (118, 36); W1 = window(215, 128, "rogue.cfg", ["seen      = corrected", "not seen  = unknown", "unknown   = threat"])(560, 232)
    # le sol : des arborescences, dont les branches filent d'un bord à l'autre
    for i in range(5): F.dots([(196 + i * 4, 0), (196 + i * 4, 20 + i * 4), (262 + i * 5, 20 + i * 4), (262 + i * 5, 0)], live=(30 + i * 13, "#7dffd8") if i % 2 == 0 else None)
    for i in range(4): F.dots([(0, 92 + i * 4), (64 + i * 4, 92 + i * 4), (64 + i * 4, 189)], live=(20 + i * 17, "#7dffd8") if i != 2 else None)
    for i in range(4): F.dots([(330 + i * 4, 189), (330 + i * 4, 122 - i * 4), (469, 122 - i * 4)], live=(40 + i * 21, "#c79bff" if i % 2 else "#7dffd8") if i != 1 else None)
    F.tree(140, 12, [(0, "threads", "-"), (1, "idle", "+"), (1, "sort", "-"), (2, "a.tmp", ".")], 2); F.tree(84, 84, [(0, "queue", "-"), (1, "job_1", "."), (1, "job_2", "."), (1, "spool", "+")], 1); F.tree(262, 128, [(0, "wait", "-"), (1, "17", "."), (1, "18", ".")], 1)
    F.tree(352, 134, [(0, "shade", "-"), (1, "roots", "+"), (1, "leaf", "."), (1, "leaf~", ".")], 2); F.ghost(228, 40, 44, 26, "cache")
    P = F.lane([(-10, 173), (238, 173), (262, 182), (262, 200)]); Q = F.lane([(312, 200), (312, 84), (330, 66), (480, 66)]); F.porters(P, 16, 2); F.porters(Q, 16, 8)
    F.crown(30, 122, 34, ["#36205c", "#6d43a8", "#a878e0", "#ead0ff"], 4); F.crown(452, 20, 31, ["#5c2f1c", "#b0602c", "#e59a4e", "#ffd9a0"], 7); F.crown(438, 168, 27, ["#143f46", "#23808a", "#4fc4b8", "#baffee"], 9)
    F.disc(40, 34, 21, loop); F.number(40, 34, "42"); F.disc(164, 142, 17, loop); F.number(164, 142, "7"); F.disc(290, 34, 21, pie()); F.disc(104, 148, 17, pie(.6, .5, .3, "#a39ab4")); F.disc(414, 98, 16, pie(2.2, .7, .16, "#93a8a8"))
    F.socket(*L); lamp = (L[0] * PT, L[1] * PT, 560, 1.05); foe = (1155, 130, 2.04); me = (738, 420)
    return lighted(F, 4, [lamp, (foe[0], foe[1], 350, 1., foe[2], .52)], wins=[W1], foes=[foe], her_=me, look=(.87, -.5), bulbs=[lamp])

def main():
    im = Image.new("RGB", (1900, 10), hx("#120c14")); rows = []; names = [("sol", "Le sol", ["Aujourd'hui : circuit", "A : arborescence", "B : barres de défilement"]), ("coil", "", ["Aujourd'hui : bobine", "A : boucle", "B : horloge"]), ("cap", "", ["Aujourd'hui : condensateur", "A : camembert", "B : bouton radio"])]
    HEAD = 34; X0 = 10; y = 6; tall = 3 * (HEAD + CH + 8) + HEAD + 760 + 16; im = Image.new("RGB", (1900, tall), hx("#120c14")); d = ImageDraw.Draw(im); F = font("Jersey10", 30)
    log = []
    for kind, _, ns in names:
        for i, w in enumerate(("now", "A", "B")):
            c, sh, li, up = ground(w) if kind == "sol" else thing(kind, w); a = tube(c, 4 if kind == "sol" else 5)[:CH, :CW]; x = X0 + i * (CW + GAP); d.text((x + 2, y + 15), ns[i], font=F, fill=hx("#ffa584" if i else "#a89aa6"), anchor="lm"); im.paste(Image.fromarray((a * 255).astype("uint8")), (x, y + HEAD)); log.append((ns[i], a, sh[:CH, :CW], li[:CH, :CW], up[:CH, :CW]))
        y += HEAD + CH + 8
    c, sh, li, up = corner(); a = tube(c, 4); d.text((X0 + 2, y + 15), "Un coin de forêt, avec mes choix : A partout", font=F, fill=hx("#ffa584"), anchor="lm"); im.paste(Image.fromarray((a * 255).astype("uint8")), (X0, y + HEAD)); log.append(("coin", a, sh, li, up)); im.save(OUT, optimize=True); print(OUT, im.size)
    for n, a, sh, li, up in log:                              # l'ombre, contre tout ce qui est éclairé
        l = a @ np.array([.3, .59, .11]); g = np.array(Image.fromarray(l.astype("float32")).resize((l.shape[1] // 12, l.shape[0] // 12), Image.BOX)); q = lambda m: np.array(Image.fromarray(m.astype("float32")).resize(g.shape[::-1], Image.BOX)) > .99; s_, l_, o_ = g[q(sh)], g[q(li)], g[q(up)]
        v = lambda z: "%.3f (de %.3f à %.3f)" % (np.median(z), np.percentile(z, 5), np.percentile(z, 95)) if z.size else "aucun"; print("%-27s ombre %s | sol éclairé %s | dessus des objets %s" % (n, v(s_), v(l_), v(o_)))
    if len(sys.argv) > 1:
        v = im.copy(); v.thumbnail((300, 9999), Image.LANCZOS); v.save(os.path.join(sys.argv[1], "vignette.png")); k = Image.fromarray((a * 255).astype("uint8")); k.thumbnail((300, 999), Image.LANCZOS); k.save(os.path.join(sys.argv[1], "vignette_coin.png"))
if __name__ == "__main__": main()
