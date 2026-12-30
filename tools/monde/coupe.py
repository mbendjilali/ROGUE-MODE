# La machine en coupe, du bureau au BIOS : docs/monde/coupe.png
from carte import *
W, H = 1080, 664; r = np.random.default_rng(11); by = bayer(H, W); Y, X = np.mgrid[0:H, 0:W]
N1, N2, N3 = noise(H, W, 26, 3), noise(H, W, 9, 4), noise(H, W, 4, 5)
def grad(cols, t):                     # un dégradé tramé, par marches
    cols = [rgb(c) for c in cols]; k = np.clip(t, 0, .9999) * (len(cols) - 1) * 4; k = np.floor(k + by) / 4; i = np.clip(k.astype(int), 0, len(cols) - 2); f = np.clip(k - i, 0, 1)[..., None]; C = np.array(cols); return C[i] * (1 - f) + C[i + 1] * f
def poly(pts, rough=5):                # une grotte : le polygone, au bord irrégulier
    im = Image.new("L", (W, H), 0); ImageDraw.Draw(im).polygon([tuple(q) for q in pts], fill=255); m = np.array(im) > 0; ox = ((N2 - .5) * rough * 2).astype(int); oy = ((N3 - .5) * rough * 2).astype(int); return m[np.clip(Y + oy, 0, H - 1), np.clip(X + ox, 0, W - 1)]
def way(pts, w, rough=.8):
    d = np.full((H, W), 1e9)
    for (a, b), (c, e) in zip(pts, pts[1:]): vx, vy = c - a, e - b; u = np.clip(((X - a) * vx + (Y - b) * vy) / max(1e-9, vx * vx + vy * vy), 0, 1); d = np.minimum(d, np.hypot(X - a - vx * u, Y - b - vy * u))
    return d < w / 2 * (1 + (N2 - .5) * rough)
a = np.zeros((H, W, 3))
# la chambre, la nuit : le mur, le bureau, la lueur de l'écran
a[:] = grad(["#0a0918", "#141030", "#1e1640", "#171034"], Y / H); a[H - 26:] = grad(["#2a1a28", "#1a1020"], (Y - H + 26) / 26)[H - 26:]
glow(a, 250, 70, 330, "#3a4a9a", .55)
# la tour : une coque beige coupée en deux
x0, y0, x1, y1 = 26, 150, 700, 634
def rect(x, y, w, h, c, k=1.0): a[y:y + h, x:x + w] = a[y:y + h, x:x + w] * (1 - k) + rgb(c) * k
rect(x0 - 6, y1 + 2, x1 - x0 + 12, 6, "#05030a", .7)
for i, c in enumerate(["#6a6252", "#e8dfc8", "#d2c7ac", "#b8ac90", "#8a7f68", "#4a4238"]): rect(x0 + i, y0 + i, x1 - x0 - 2 * i, y1 - y0 - 2 * i, c)
for x in (x0 + 30, x1 - 70): rect(x, y1, 40, 5, "#4a4238")
body = np.zeros((H, W), bool); body[y0 + 10:y1 - 10, x0 + 10:x1 - 10] = True
rock = grad(["#1c3a3c", "#1a2f4a", "#33244e", "#3a2030", "#34161c"], (Y - y0) / (y1 - y0)) * (.72 + .4 * np.floor(N1 * 5) / 5)[..., None]; a[body] = rock[body]
im = Image.fromarray(a.astype("uint8")); d = ImageDraw.Draw(im)
for _ in range(520):                   # la carte mère, ses pistes, ses puces : la roche de ce monde
    x, y = r.integers(x0 + 12, x1 - 60), r.integers(y0 + 12, y1 - 22); c = tuple(int(v) for v in np.array(im.getpixel((int(x), int(y)))) * 1.45); k = int(r.integers(6, 34)); s = int(r.choice([-1, 1])); u = int(r.integers(3, 9))
    if r.random() < .82: d.line([(x, y), (x + k, y), (x + k + u, y + s * u)], fill=c); d.point([(x, y - 1), (x, y + 1)], fill=c)
    else: d.rectangle([x, y, x + 9 + k // 4, y + 6], fill=(18, 14, 26), outline=c); [d.point((x + i, y + 7), fill=(170, 160, 130)) for i in range(1, 9 + k // 4, 2)]
a = np.array(im).astype(float); a[~body & (X > x0) & (X < x1) & (Y > y0) & (Y < y1)] *= 1
# les lieux : chacun creusé dans la roche
R = {"forest": [(96, 182), (190, 172), (420, 170), (560, 178), (604, 206), (598, 246), (540, 262), (452, 258), (400, 268), (330, 262), (250, 270), (150, 262), (92, 240)], "socket": [(618, 210), (664, 200), (682, 226), (676, 262), (648, 276), (616, 262)],
 "city": [(204, 300), (300, 288), (420, 292), (560, 286), (664, 296), (676, 344), (660, 392), (560, 402), (420, 396), (300, 404), (212, 392), (190, 346)], "west": [(50, 300), (110, 290), (168, 300), (176, 340), (166, 384), (106, 392), (52, 384)],
 "leak": [(520, 424), (600, 418), (676, 428), (682, 470), (668, 512), (590, 516), (528, 500), (508, 460)], "mine": [(190, 430), (300, 420), (420, 424), (484, 436), (490, 470), (440, 510), (400, 528), (300, 530), (240, 506), (184, 470)],
 "hell": [(236, 552), (330, 544), (470, 548), (600, 540), (668, 552), (672, 596), (640, 612), (420, 616), (250, 612), (226, 586)], "home": [(52, 508), (110, 496), (172, 504), (190, 544), (180, 598), (110, 608), (52, 596), (42, 550)]}
M = {k: poly(v) for k, v in R.items()}
tunnels = {"drop": way([(350, 256), (346, 280), (352, 300)], 34), "arena": way([(604, 232), (620, 236)], 12), "down": way([(648, 268), (640, 284), (620, 300)], 14), "bus_w": way([(170, 344), (196, 346)], 14), "leak_in": way([(548, 392), (538, 410), (540, 432)], 14), "drive": way([(250, 392), (244, 412), (250, 436)], 16), "fall": way([(520, 480), (500, 490), (470, 486)], 11), "rail": way([(108, 384), (120, 420), (160, 440), (196, 450)], 9), "shaft": way([(340, 520), (346, 536), (344, 556)], 16)}
tr = sum(tunnels.values()) > 0
def carve(m, sky, t):                  # le creux, son fond, et l'épaisseur de la roche au-dessus
    s = grad(sky, t); a[m] = s[m]
    for k in range(1, 7): e = m & np.roll(~m, k, 0); a[e] *= .55 + .07 * k
    e = np.roll(m, -1, 0) & ~m & body; a[e] = a[e] * .3; e = np.roll(m, 1, 0) & ~m & body; a[e] = np.minimum(255, a[e] * 1.9 + 26)
def inside(m, pic): a[m] = pic[m]
carve(tr & body, ["#120c1e", "#1c1028"], N1)
def band(key): ys = np.where(M[key].any(1))[0]; return ys[0], ys[-1]
def T(key): p, q = band(key); return (Y - p) / (q - p)
carve(M["forest"], ["#0c2a4a", "#12506a", "#1a7a7c", "#1c5a5c"], T("forest")); carve(M["socket"], ["#3a1420", "#7a2c28", "#c85a30"], T("socket")); carve(M["city"], ["#120c30", "#2a1a56", "#5a2a72", "#b0466a"], T("city")); carve(M["west"], ["#e8702c", "#ff9c44", "#ffd080", "#e0883c"], T("west"))
carve(M["leak"], ["#2ac0c8", "#1688a8", "#0e4a80", "#0a2450"], T("leak")); carve(M["mine"], ["#2a1a30", "#4a2438", "#7a2c24", "#c83a18"], T("mine")); carve(M["hell"], ["#2a0a14", "#6a1414", "#d03a14", "#ff9428"], T("hell")); carve(M["home"], ["#2a2040", "#5a3a50", "#a86a4a", "#e09a58"], T("home"))
def put(key, f):                       # dessine puis découpe à la forme du creux
    global a; q = a.copy(); im = Image.fromarray(np.clip(q, 0, 255).astype("uint8")); f(ImageDraw.Draw(im), im); q = np.array(im).astype(float); m = M[key]; a[m] = q[m]
rgbt = lambda c, k=1.0: tuple(int(min(255, v * k)) for v in rgb(c))
def fibre(d, x, y, h, w, cols, lit=1.0):  # un arbre de fibres, de côté
    for i in range(int(4 + w / 5)): c = cols[i % len(cols)]; d.line([(x - w * .12 + i * w * .24 / (4 + w / 5), y), (x + r.normal(0, w * .06), y - h * .55)], fill=rgbt(c, .75 * lit))
    for i in range(int(w * 1.8)):
        t = -math.pi / 2 + r.normal(0, .75); l = h * .5 * (.55 + .5 * r.random()); u, v = x, y - h * .55; c = rgbt(cols[r.integers(len(cols))], (.6 + .6 * r.random()) * lit)
        for k in range(int(l)): q = k / l; xx, yy = u + math.cos(t) * k * w / h * 1.4, v + math.sin(t) * k + q * q * l * .7; d.point((xx, yy), fill=c)
        d.point((xx, yy), fill=rgbt("#ffffff", .9 * lit))
def forest(d, im):
    for i in range(26): x = 92 + i * 20 + r.integers(-5, 5); fibre(d, x, 258, 46 + r.integers(0, 20), 26, ["#1c5a70", "#1a4a68"], .8)
    d.rectangle([90, 252, 610, 275], fill=rgbt("#16484e")); d.line([(90, 251), (610, 251)], fill=rgbt("#58c8b0"))
    for x in (130, 176, 226, 278, 420, 470, 520, 566): fibre(d, x, 254, 58 + int(r.integers(0, 16)), 36, [["#60e0b0", "#2f9a86"], ["#7a9aff", "#4a5ad0"], ["#ffb060", "#b06a3a"], ["#c08af0", "#7a50c0"]][int(r.integers(4))])
    for x in (152, 252, 446, 544): d.line([(x, 250), (x, 226)], fill=(20, 14, 26)); d.rectangle([x - 2, 223, x + 2, 226], fill=(255, 244, 190)); [d.point((x + j, 227 + abs(j) * 2 + k), fill=(200, 160, 80)) for j in range(-9, 10) for k in range(0, 23 - abs(j) * 2, 2) if (j + k) % 3 == 0]
def init_(d, im):                      # l'arbre numéro un, et ses racines dans la ville
    for i in range(18): c = ["#e08a4a", "#8a6ad0", "#4a90b0", "#d8b070", "#a05a40"][i % 5]; x = 338 + i * 1.6; d.line([(x, 172), (x + math.sin(i) * 2, 252)], fill=rgbt(c)); pts = [(x, 250)] + [(x + (i - 9) * k * .55 + math.sin(k * .8 + i) * 3, 250 + k * (6 + i % 4)) for k in range(1, 9)]; d.line(pts, fill=rgbt(c, .85))
    for i in range(110): t = -math.pi / 2 + r.normal(0, 1.0); l = 20 + r.random() * 34; c = ["#8af0c0", "#5ac8a0", "#ffd890", "#a8a0ff"][i % 4]; d.line([(352, 190), (352 + math.cos(t) * l * 1.5, 190 + math.sin(t) * l * .4 + 6), (352 + math.cos(t) * l * 1.9, 200 + r.random() * 14)], fill=rgbt(c, .5 + .5 * r.random()))
def city(d, im):
    for lay, (c, k) in enumerate((("#3a2468", 92), ("#2a1a50", 70), ("#170f30", 46))):
        x = 188
        while x < 680:
            w = int(r.integers(12, 26)); h = int(k * (.45 + .75 * r.random())); d.rectangle([x, 398 - h, x + w, 410], fill=rgbt(c)); d.line([(x, 398 - h), (x + w, 398 - h)], fill=rgbt(c, 1.7))
            for _ in range(int(w * h / 26)): u, v = x + 2 + int(r.integers(0, max(1, w - 3))), 400 - h + int(r.integers(2, h)); d.point((u, v), fill=rgbt(["#ffb04a", "#4ae0f0", "#ff5a9a", "#ffe08a"][int(r.integers(4))], .6 + .2 * lay))
            if r.random() < .3: d.rectangle([x + 3, 404 - h, x + 6, 404 - h + 14], fill=rgbt(["#ff4f9a", "#38e0e8", "#ffd257"][int(r.integers(3))]))
            x += w + int(r.integers(1, 6))
    d.rectangle([500, 318, 536, 344], fill=(14, 10, 40), outline=(255, 90, 160)); d.ellipse([509, 322, 527, 340], fill=(30, 50, 190), outline=(90, 230, 255)); d.line([(515, 328), (515, 333)], fill="white"); d.line([(521, 328), (521, 333)], fill="white")
    y = 366; d.line([(188, y), (680, y)], fill=rgbt("#8a7ab8")); d.line([(188, y + 2), (680, y + 2)], fill=rgbt("#3a2a5a")); [d.line([(x, y + 2), (x, 404)], fill=rgbt("#4a3a70")) for x in range(200, 680, 26)]
    for i in range(3): d.rectangle([392 + i * 25, y - 11, 392 + i * 25 + 23, y - 1], fill=rgbt("#d8d0c0"), outline=rgbt("#4a3a5a")); [d.rectangle([395 + i * 25 + j * 5, y - 9, 397 + i * 25 + j * 5, y - 6], fill=(255, 214, 90)) for j in range(4)]
def west(d, im):
    d.ellipse([92, 304, 122, 334], fill=(255, 244, 200)); d.polygon([(40, 372), (60, 340), (84, 344), (92, 366), (130, 360), (146, 334), (172, 338), (182, 372)], fill=rgbt("#b8502c")); d.rectangle([40, 370, 182, 396], fill=rgbt("#7a3420")); d.line([(40, 370), (182, 370)], fill=rgbt("#ffc070"))
    for i, (x, w, h, c) in enumerate(((56, 20, 26, "#5a2420"), (78, 17, 20, "#6a3024"), (97, 22, 30, "#4a1c28"), (121, 16, 19, "#5e2a22"))): d.rectangle([x, 370 - h, x + w, 370], fill=rgbt(c)); d.rectangle([x - 1, 368 - h, x + w + 1, 371 - h], fill=rgbt("#d88a4a")); d.rectangle([x + 3, 375 - h, x + w - 3, 379 - h], fill=rgbt("#ffe0a0")); d.rectangle([x + w // 2 - 2, 362, x + w // 2 + 2, 370], fill=(255, 200, 90))
    d.line([(148, 370), (152, 344)], fill=(40, 16, 20)); d.line([(158, 370), (154, 344)], fill=(40, 16, 20)); d.rectangle([146, 330, 160, 345], fill=(60, 24, 28)); d.polygon([(145, 330), (153, 323), (161, 330)], fill=(60, 24, 28))
def leak(d, im):
    for i in range(7): x = 520 + i * 26; d.polygon([(x, 420), (x + 8, 420), (x - 10, 510), (x - 34, 510)], fill=tuple(int(v) for v in np.array(im.getpixel((min(W - 1, x), 440))) * 1.10)) if i % 2 else None
    for x, h in ((520, 26), (552, 40), (584, 30), (650, 46)): d.rectangle([x, 512 - h, x + 20, 520], fill=rgbt("#0c4a58")); d.line([(x, 512 - h), (x + 20, 512 - h)], fill=rgbt("#7af0d8")); [d.rectangle([x + 3 + 6 * (j % 3), 516 - h + j // 3 * 9, x + 6 + 6 * (j % 3), 521 - h + j // 3 * 9], fill=(8, 24, 40)) for j in range(9)]
    d.ellipse([606, 474, 646, 512], fill=rgbt("#1c3a78"), outline=rgbt("#4a80c0")); d.ellipse([616, 486, 622, 497], fill=(210, 230, 240)); d.ellipse([630, 486, 636, 497], fill=(150, 180, 200))
    for _ in range(26): x, y = int(r.integers(514, 676)), int(r.integers(428, 500)); d.point((x, y), fill=(190, 250, 250)); d.point((x + 1, y), fill=(190, 250, 250)) if r.random() < .4 else None
    for x, y in ((560, 446), (574, 452), (640, 442)): d.polygon([(x, y), (x + 5, y - 2), (x + 5, y + 2)], fill=(255, 210, 120))
def mine(d, im):
    for i in range(6): w = 146 - i * 24; y = 446 + i * 13; c = rgbt("#7a5a80", 1.0 - i * .1); d.rectangle([338 - w - 20, y, 338 - w + 8, y + 4], fill=c); d.rectangle([338 + w - 8, y, 338 + w + 20, y + 4], fill=c); d.rectangle([338 - w - 20, y + 4, 338 - w + 8, y + 13], fill=rgbt("#4a2c38", 1 - i * .08)); d.rectangle([338 + w - 8, y + 4, 338 + w + 20, y + 13], fill=rgbt("#4a2c38", 1 - i * .08)); [d.point((x, y - 1), fill=(255, 190, 90)) for x in (338 - w - 4, 338 + w + 4)]; k = [(214, 80, 80), (90, 180, 230), (240, 200, 90)][i % 3]; d.rectangle([338 - w - 12 + i, y - 5, 338 - w - 5 + i, y - 1], fill=k) if i % 2 else d.rectangle([338 + w + 5, y - 5, 338 + w + 12, y - 1], fill=k)
    d.rectangle([334, 446, 342, 530], fill=rgbt("#8a86a8")); d.rectangle([335, 446, 336, 530], fill=rgbt("#c8c4e0")); d.rectangle([330, 436, 346, 447], fill=(255, 255, 245)); d.polygon([(346, 438), (484, 424), (484, 452), (346, 445)], fill=tuple(int(v) for v in rgb("#a894a8"))); d.polygon([(330, 438), (330, 445), (186, 462), (186, 440)], fill=tuple(int(v) for v in rgb("#8a6c84")))
    d.rectangle([330, 436, 346, 447], fill=(255, 255, 245)); d.polygon([(327, 436), (349, 436), (338, 426)], fill=rgbt("#4a4468"))
def hell(d, im):
    for _ in range(90): x = int(r.integers(228, 672)); h = int(r.integers(6, 24)); d.polygon([(x - 4, 616), (x + 4, 616), (x + int(r.integers(-3, 4)), 612 - h)], fill=rgbt(["#ff8a1c", "#ffd050", "#e03a14"][int(r.integers(3))]))
    for x in range(250, 640, 17): h = 20 + int(8 * math.sin(x * .05)); d.rectangle([x, 546, x + 6, 552 + h], fill=rgbt("#2c1424")); d.line([(x, 546), (x, 552 + h)], fill=rgbt("#7a4058"))
    d.rectangle([250, 596, 560, 601], fill=rgbt("#3a1a28")); d.line([(250, 595), (560, 595)], fill=rgbt("#d87a5a"))
    d.rectangle([588, 548, 606, 616], fill=rgbt("#7a2420")); [d.line([(588, y), (606, y)], fill=rgbt("#ff9a40")) for y in range(550, 616, 6)]; [d.line([(592 + (j % 2) * 7, 550 + j * 6), (592 + (j % 2) * 7, 556 + j * 6)], fill=rgbt("#ff9a40")) for j in range(11)]
    cx, cy = 520, 576
    for i in range(18): t = i / 18 * math.tau; l = 25 - 7 * (i % 2); d.polygon([(cx + math.cos(t - .22) * 13, cy + math.sin(t - .22) * 10), (cx + math.cos(t + .22) * 13, cy + math.sin(t + .22) * 10), (cx + math.cos(t + .1) * l * 1.35, cy + math.sin(t + .1) * l * .8)], fill=(240, 28, 36))
    d.ellipse([cx - 16, cy - 12, cx + 16, cy + 12], fill=(240, 28, 36)); d.polygon([(cx, cy - 10), (cx + 3, cy), (cx, cy + 7), (cx - 3, cy)], fill=(16, 2, 6)); [d.polygon([(cx - 10 + i * 5, cy + 6), (cx - 6 + i * 5, cy + 6), (cx - 8 + i * 5, cy + 11)], fill="white") for i in range(5)]
def home(d, im):
    for _ in range(70): x, y = int(r.integers(40, 192)), int(r.integers(578, 610)); s = int(r.integers(4, 11)); c = ["#f0e8d8", "#d8d0e0", "#5a76b8", "#e88a44", "#efe0c0", "#c8c0d8"][int(r.integers(6))]; d.rectangle([x, y, x + s, y + s * 2 // 3], fill=rgbt(c, .85), outline=rgbt(c, .45))
    d.rectangle([40, 588, 192, 610], fill=rgbt("#5a3a40")); d.line([(40, 588), (192, 588)], fill=rgbt("#ffd8a0")); [d.rectangle([x, 583 - int(r.integers(0, 6)), x + 8, 588], fill=rgbt(c)) for x, c in ((56, "#f0e8d8"), (66, "#5a76b8"), (150, "#e88a44"), (164, "#f0e8d8"), (172, "#d8d0e0"))]
    d.polygon([(74, 588), (90, 566), (106, 588)], fill=rgbt("#e8e4f0")); d.rectangle([87, 578, 92, 588], fill=(60, 30, 50))
    for k, c in ((7, "#ff7a2a"), (4, "#ffd050")): d.polygon([(122 - k, 588), (122 + k, 588), (122, 588 - k * 2)], fill=rgbt(c))
    for x, c in ((110, "#8fd07a"), (134, "#b79bff"), (142, "#ffb45e")): d.rectangle([x, 581, x + 5, 587], fill=rgbt(c)); d.point([(x + 1, 583), (x + 3, 583)], fill=(20, 10, 20))
    for i in range(15): x = 48 + i * 9.4; y = 520 + 11 * math.sin(i / 14 * math.pi * 2 + 1.2) ** 2; d.rectangle([x, y, x + 2, y + 2], fill=rgbt(["#ff6b5a", "#ffd257", "#6de08a", "#5ad0ff", "#c79bff"][i % 5]))
def socket(d, im):
    [d.ellipse([648 - k, 256 - k * .34, 648 + k, 256 + k * .34], fill=rgbt(c)) for k, c in ((30, "#4a1c28"), (24, "#8a3430"), (17, "#d87a40"), (9, "#ffe0a0"))]; d.polygon([(640, 206), (656, 206), (664, 256), (632, 256)], fill=rgbt("#ffb060", .8)); d.rectangle([643, 246, 652, 256], fill=rgbt("#c8a060")); d.rectangle([645, 249, 650, 251], fill=(255, 60, 40))
for k, f in (("forest", forest), ("city", city), ("west", west), ("leak", leak), ("mine", mine), ("hell", hell), ("home", home), ("socket", socket)): put(k, f)
im = Image.fromarray(np.clip(a, 0, 255).astype("uint8")); q = im.copy(); init_(ImageDraw.Draw(q), q); q = np.array(q).astype(float); m = M["forest"] | tunnels["drop"] | M["city"]; a[m] = q[m]
for x, y, k, c, s in ((352, 190, 60, "#4a9a80", .4), (450, 330, 120, "#7a3a90", .35), (107, 319, 46, "#ffb050", .5), (338, 442, 70, "#fff0e0", .5), (338, 522, 40, "#ff5a20", .7), (520, 576, 60, "#ff3010", .6), (122, 582, 60, "#ff9a40", .6), (648, 250, 40, "#ff8a40", .4), (596, 440, 80, "#30c0c0", .3)): glow(a, x, y, k, c, s)
# l'écran, en haut : le bureau
def monitor():
    x, y = 176, 12
    for i, c in enumerate(["#5a5244", "#efe6d0", "#d8cdb2", "#c0b498", "#a89c80"]): rect(x + i, y + i, 148 - 2 * i, 112 - 2 * i, c)
    rect(x + 11, y + 11, 126, 82, "#1a1420"); Y2 = (Y - y) / 90; g = grad(["#e0703a", "#b0486a", "#5a2a6a"], Y2 * .9 + X / W * .2); a[y + 13:y + 91, x + 13:x + 135] = g[y + 13:y + 91, x + 13:x + 135]; rect(x + 13, y + 13, 122, 7, "#3a3440")
    for wx, wy, ww, hh in ((22, 28, 44, 30), (52, 46, 50, 32)): rect(x + wx + 2, y + wy + 3, ww, hh, "#1a0c20", .5); rect(x + wx, y + wy, ww, hh, "#f4eee6"); rect(x + wx, y + wy, ww, 6, "#4a444e"); rect(x + wx + 2, y + wy + 2, 2, 2, "#e2673a"); [rect(x + wx + 4, y + wy + 10 + j * 4, ww - 10 - j * 5, 1, "#8a8090") for j in range(4)]
    rect(x + 118, y + 74, 9, 12, "#c8c4dc"); rect(x + 117, y + 72, 11, 2, "#e8e4f4"); [rect(x + 120 + j * 3, y + 77, 1, 7, "#6a6480") for j in range(3)]; rect(x + 128, y + 98, 5, 3, "#6de08a"); rect(x + 48, y + 112, 52, 10, "#b8ac90"); rect(x + 30, y + 122, 88, 8, "#d2c7ac"); rect(x + 30, y + 129, 88, 2, "#6a6252"); glow(a, x + 74, y + 52, 90, "#ff9a60", .25)
monitor()
# le port : dehors, derrière la tour, la mer du matin
sx, sy = 712, 470; sea = np.zeros((H, W), bool); sea[sy:H - 26, sx:] = True; hz = 528
g = grad(["#1e1640", "#4a2a68", "#b05a7a", "#ff9a6a", "#ffe0a0"], (Y - sy) / (hz - sy)); s = grad(["#ffc890", "#c0709a", "#6a4a90", "#3a2a6a"], (Y - hz) / (H - 26 - hz)); fade = np.clip((X - sx) / 60, 0, 1) * np.clip((Y - sy) / 26, 0, 1) > by; m = sea & fade; a[m & (Y < hz)] = g[m & (Y < hz)]; a[m & (Y >= hz)] = s[m & (Y >= hz)]
disc(a, 936, hz - 2, 13, "#fff4d0"); a[hz:hz + 14, 920:952] = s[hz:hz + 14, 920:952]
for y in range(hz + 1, H - 27, 2): k = int(6 + (y - hz) * .45 + r.integers(0, 12)); x = 936 - k // 2 + int(r.integers(-5, 6)); a[y, x:x + k] = rgb("#ffecb8")
for _ in range(150): y = int(r.integers(hz + 2, H - 28)); x = int(r.integers(sx + 30, W - 20)); a[y, x:x + int(r.integers(3, 14))] = rgb("#e89ab0")
im = Image.fromarray(np.clip(a, 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
d.rectangle([728, 598, 836, 603], fill=rgbt("#7a4a4a")); d.line([(728, 598), (836, 598)], fill=rgbt("#ffc090")); [d.rectangle([x, 603, x + 3, 622], fill=rgbt("#4a2a40")) for x in range(734, 836, 16)]
d.rectangle([742, 586, 772, 598], fill=rgbt("#d8cdb8"), outline=rgbt("#6a5a60")); [d.rectangle([746 + i * 4, 590, 747 + i * 4, 591], fill=rgbt(["#ff5a40", "#ffce50", "#6de08a"][i % 3])) for i in range(6)]; d.polygon([(752, 586), (762, 586), (760, 556), (754, 556)], fill=rgbt("#f0e4d0")); d.rectangle([753, 568, 761, 574], fill=rgbt("#d8594a")); d.rectangle([753, 550, 761, 556], fill=(255, 244, 190)); d.polygon([(751, 550), (763, 550), (757, 544)], fill=rgbt("#b8443a"))
for x, y, k in ((868, 574, 8), (902, 552, 5), (984, 586, 9), (1014, 546, 4)): d.polygon([(x - k, y), (x + k, y), (x + k * .6, y + k * .5), (x - k * .6, y + k * .5)], fill=rgbt("#fff4e4")); d.polygon([(x - 1, y - k), (x + 1, y - k), (x + k * .5, y), (x - k * .5, y)], fill=rgbt("#ffe0d0"))
d.line([(700, 606), (716, 606), (724, 600)], fill=rgbt("#4a3a5c"), width=2)      # le fil du téléphone
d.line([(836, 602), (858, 612), (900, 616), (960, 604), (1010, 590), (1078, 566)], fill=rgbt("#2a1c4a"), width=2); [d.rectangle([x, y, x + 2, y + 2], fill=(255, 150, 90)) for x, y in ((858, 611), (900, 615), (944, 606), (990, 594), (1036, 579))]
her(im, 828, 592); her(im, 114, 243)
# ce qui relie : descendre, le Bus, la corbeille
def dash(pts, c, on=5, off=4, w=2):
    t = 0
    for (x, y), (u, v) in zip(pts, pts[1:]):
        l = math.hypot(u - x, v - y)
        for k in range(int(l)):
            if (t + k) % (on + off) < on: px_, py_ = x + (u - x) * k / l, y + (v - y) * k / l; d.rectangle([px_, py_, px_ + w - 1, py_ + w - 1], fill=rgbt(c))
        t += l
def head(x, y, c, dx=0, dy=1): s = 5; d.polygon([(x + dy * s - dx * s, y + dx * s - dy * s), (x - dy * s - dx * s, y - dx * s - dy * s), (x + dx * 3, y + dy * 3)], fill=rgbt(c))
chute = "#b8c8e8"; d.line([(40, 128), (40, 540)], fill=rgbt("#20182c"), width=9); d.line([(36, 128), (36, 540)], fill=rgbt(chute)); d.line([(44, 128), (44, 540)], fill=rgbt(chute, .6)); d.line([(176, 96), (110, 96), (40, 124)], fill=rgbt("#20182c"), width=7); d.line([(176, 93), (110, 93), (38, 122)], fill=rgbt(chute)); d.line([(176, 100), (112, 100), (44, 128)], fill=rgbt(chute, .6))
for y, x in ((236, 96), (330, 54), (466, 188)): d.line([(44, y + 8), (x, y - 4)], fill=rgbt("#20182c"), width=6); d.line([(44, y + 5), (x, y - 7)], fill=rgbt(chute)); d.line([(44, y + 11), (x, y - 1)], fill=rgbt(chute, .6))
head(44, 545, "#ffd8a0", 1, 1)
bus = [(182, 560), (214, 540), (214, 410), (226, 372), (388, 372)]; dash(bus, "#ffd650", 6, 3, 2); dash([(214, 410), (186, 398), (170, 380)], "#ffd650", 6, 3, 2); dash([(468, 372), (640, 372), (662, 300), (640, 270)], "#ffd650", 6, 3, 2); dash([(226, 372), (232, 300), (226, 262)], "#ffd650", 6, 3, 2)
for x, y in ((182, 560), (226, 372), (170, 378), (640, 372), (226, 262)): d.rectangle([x - 4, y - 4, x + 4, y + 3], fill=(20, 12, 20)); d.rectangle([x - 3, y - 3, x + 3, y + 2], fill=(255, 214, 80)); d.rectangle([x - 2, y - 2, x + 2, y], fill=(30, 20, 30))
go = "#ff8a5a"; dash([(262, 124), (262, 146), (244, 170), (150, 180), (118, 224)], go); head(116, 232, go)
dash([(606, 236), (630, 240)], go); dash([(648, 268), (640, 284), (612, 308)], go); head(606, 314, go, -.6, .8); dash([(254, 384), (246, 410), (252, 438)], go); head(253, 442, go); dash([(338, 512), (345, 536), (344, 562)], go); head(344, 566, go); dash([(610, 590), (690, 600), (726, 592)], go); head(734, 592, go, 1, 0)
sec = "#8af0f0"; dash([(548, 388), (538, 412), (540, 438)], sec, 3, 4); head(540, 442, sec); dash([(524, 480), (500, 490), (468, 484)], sec, 3, 4); head(464, 483, sec, -1, 0); dash([(110, 388), (120, 420), (160, 440), (200, 452)], sec, 3, 4); head(204, 454, sec, 1, 0)
# les noms
def name(x, y, s, c, sub=None): text(im, (x, y), s, c, "Jersey10", 26, back="#0a0612"); text(im, (x + 1, y + 23), sub, "#fff6e4", "Jersey10", 13, back="#0a0612") if sub else None
name(338, 26, "DESKTOP", "#ffc8a0", "l'écran"); name(464, 176, "THREAD FOREST", "#a0ffd8", "le processeur"); name(408, 288, "METROCITY", "#ffc0f0", "la carte mère"); name(60, 270, "LEGACY", "#ffd890", "les vieux ports d'extension"); name(556, 402, "MEMORY LEAK", "#a0ffff", "la mémoire vive, noyée"); name(392, 500, "DATA MINE", "#ffc8a8", "le disque dur"); name(250, 620 - 78, "HELL BIOS", "#ffb090", "la puce du démarrage"); name(56, 480, "LOST+FOUND", "#ffe8a0", "le fond de la corbeille"); name(846, 484, "THE PORT", "#fff0d0", "le modem"); text(im, (606, 186), "SOCKET 4", "#ffb0a0", "Jersey10", 18, back="#0a0612")
# la légende
x, y = 724, 20; text(im, (x, y - 8), "ROGUE/MODE", "#ffffff", "Jersey10", 36); text(im, (x + 162, y + 6), "la machine en coupe", "#b0a8d0"); y += 36
for n, c, t in (("THREAD FOREST", "#a0ffd8", "Arrêter un programme : son ombre s'en va avec lui."), ("METROCITY", "#ffc0f0", "Le Bus passe : marcher dans son ombre, régler les aiguillages."), ("DATA MINE", "#ffc8a8", "Aligner des wagons : leurs ombres font un chemin."), ("HELL BIOS", "#ffb090", "Rien ne se déplace plus. Il ne reste que ses angles morts."), ("MEMORY LEAK", "#a0ffff", "Monter l'eau : on passe partout, mais sans ombre."), ("LEGACY", "#ffd890", "Tourner le soleil. À midi, plus une ombre nulle part."), ("LOST+FOUND", "#ffe8a0", "Le foyer. Il se remplit de ce que le joueur a jeté."), ("THE PORT", "#fff0d0", "La lumière du matin ne brûle pas.")):
    text(im, (x, y), n, c, "Jersey10", 18)
    for t_ in wrap(t, 340): y += 16; text(im, (x, y), t_, "#c8c0e0")
    y += 21
y += 2; d = ImageDraw.Draw(im); xx = x
for c, on, off, t in ((go, 5, 4, "la descente"), (sec, 3, 4, "détours"), ("#ffd650", 6, 3, "le Bus")): dash([(xx, y + 9), (xx + 26, y + 9)], c, on, off); text(im, (xx + 32, y), t, "#e8e4f4"); d = ImageDraw.Draw(im); xx += 48 + int(width(t))
xx = x; y += 20; d.line([(xx, y + 6), (xx + 26, y + 6)], fill=rgbt(chute)); d.line([(xx, y + 12), (xx + 26, y + 12)], fill=rgbt(chute, .6)); text(im, (xx + 32, y), "la corbeille : tout ce qu'on y jette tombe au foyer", "#e8e4f4")
im = im.resize((W * 2, H * 2), 0); im.save(os.path.join(ROOT, "docs", "monde", "coupe.png")); print(im.size)
