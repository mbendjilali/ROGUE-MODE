from carte import *
ENDS = ("boot", "socket", "roots", "look")
def forest(px=8):
    p = Plan(104, 66, px, 5); C = (51, 33)
    # la Chute et ses bras
    p.holes = p.blob(51, 33, 7.4, 6.6, .5) | p.way([(51, 38), (53, 44), (50, 50), (53, 56), (50, 66)], 3.4) | p.way([(55, 29), (61, 23), (60, 17), (64, 9), (62, 0)], 3.2) | p.way([(45, 31), (39, 27), (37, 21), (31, 22), (22, 24), (12, 21), (0, 24)], 3.0) | p.way([(57, 35), (66, 37), (74, 38), (78, 36)], 2.4)
    z = p.zone
    z("boot", (12, 42), p.box(4, 38, 16, 9)); z("clearing", (27, 43), p.blob(27, 43, 5.4, 4.6)); z("west", (24, 32), p.blob(24, 32, 5.4, 3.8)); z("rim_w", (41, 38), p.blob(40, 37, 4.4, 4.2))
    z("low", (36, 54), p.blob(35, 54, 6.8, 4.2)); z("rim_s", (45, 45), p.blob(45, 45, 3.6, 3.2)); z("lock", (61, 58), p.blob(61, 58, 5.2, 3.6)); z("shade", (69, 49), p.blob(69, 49, 6.0, 4.3)); z("rim_e", (62, 42), p.blob(61, 42, 3.8, 2.8))
    z("sill", (65, 29), p.blob(65, 29, 3.8, 4.6)); z("scheduler", (80, 28.5), p.box(72, 24, 16, 9)); z("sag", (87, 45), p.blob(87, 45, 6.2, 5.0))
    z("gate_r", (25.5, 18), p.blob(25.5, 17.8, 4.0, 2.4)); z("recall", (26, 10.5), p.box(18, 6, 16, 9)); z("north", (47, 13), p.blob(47, 13, 6.6, 4.6)); z("rim_n", (49, 24), p.blob(49, 23.5, 4.6, 2.6))
    z("hollow", (71, 13), p.blob(71, 13, 5.2, 4.8)); z("socket", (91, 12), p.blob(91, 12, 6.4, 5.0))
    p.link("boot", "clearing", pts=[(20, 42.4)], wide=2.2); p.link("clearing", "west", pts=[(25, 37)]); p.link("clearing", "rim_w", pts=[(33, 41)]); p.link("clearing", "low", pts=[(29, 49)]); p.link("rim_w", "rim_s", pts=[(42, 42)], wide=2.4)
    p.link("low", "rim_s", pts=[(42, 50)]); p.link("rim_s", "rim_e", "bridge", wide=1.9); p.link("rim_e", "shade", pts=[(65, 46)]); p.link("low", "lock", "bridge", pts=[(45, 57), (54, 58)], wide=1.7); p.link("lock", "shade", pts=[(66, 54)])
    p.link("rim_e", "sill", "bridge", pts=[(63.5, 37)], wide=1.7); p.link("sill", "scheduler", pts=[(71, 28.5)]); p.link("shade", "sag", pts=[(78, 50)]); p.link("sill", "hollow", pts=[(68, 21)]); p.link("west", "gate_r", "bridge", pts=[(25, 24)], wide=1.7)
    p.link("gate_r", "recall", pts=[(25.9, 15)]); p.link("gate_r", "north", pts=[(36, 16.6)]); p.link("north", "rim_n", pts=[(48, 19)]); p.link("hollow", "socket", "door", pts=[(80, 14)], wide=2.0); p.link("north", "hollow", "bridge", pts=[(59, 12)], wide=1.7)
    # quatre culs-de-sac, avec chacun quelque chose au fond ; deux dossiers les relient par paires
    z("nook_w", (13.5, 30), p.blob(13.5, 30, 2.4, 2.0)); z("nook_s", (31, 61.4), p.blob(31, 61.4, 2.6, 1.9)); z("nook_e", (96.5, 51), p.blob(96.5, 51, 2.6, 2.2)); z("nook_n", (55.5, 6), p.blob(55.5, 6, 2.2, 1.9))
    p.link("west", "nook_w", pts=[(18, 32)], wide=1.6); p.link("low", "nook_s", pts=[(35, 58.6)], wide=1.6); p.link("sag", "nook_e", pts=[(92, 50)], wide=1.6); p.link("north", "nook_n", pts=[(53, 9)], wide=1.6)
    p.port("nook_w", "nook_e", (13.0, 29.6), "folder", (97, 51)); p.port("nook_s", "nook_n", (30.5, 61.6), "folder", (55.8, 5.6))
    # dessous : les corniches des soudeurs
    z("ledge", (51, 38.6), p.ring(51, 33, 4.6, 6.2) & p.holes, -1); z("camp_s", (52, 49), p.blob(52, 48.6, 2.4, 3.4) , -1); z("camp_n", (60.6, 17), p.blob(60.6, 17, 2.0, 4.0), -1); z("camp_w", (33, 22), p.blob(33, 21.8, 4.2, 1.9), -1); z("cellar", (76, 40), p.blob(76, 39.6, 4.0, 2.4), -1); z("roots", (51, 33), p.blob(51, 33, 2.6, 2.4), -1)
    p.link("ledge", "camp_s", "ledge", pts=[(53, 43.5)], wide=1.6); p.link("ledge", "camp_n", "ledge", pts=[(56, 28), (61, 23)], wide=1.5); p.link("ledge", "camp_w", "ledge", pts=[(45, 31), (39, 27), (37, 22)], wide=1.5); p.link("ledge", "cellar", "ledge", pts=[(57, 35), (66, 37)], wide=1.5); p.link("ledge", "roots", "ledge", wide=1.2)
    p.link("camp_s", "cellar", "tunnel", pts=[(60, 50), (72, 45)], wide=1.4)
    P = p.port; P("rim_w", "ledge", (45.6, 36), "ladder"); P("low", "camp_s", (43.5, 52), "ladder", (51, 51)); P("hollow", "camp_n", (66, 15), "ladder", (61.6, 16)); P("gate_r", "camp_w", (29, 19), "ladder", (31, 21.4)); P("sag", "cellar", (81, 42), "ladder", (79, 40)); P("rim_n", "ledge", (50, 25.6), "lock", (50, 28)); P("scheduler", "sag", (87, 28.5), "drop", (87, 40))
    # la cime
    z("crown", (51, 28.6), p.ring(51, 33, 2.9, 4.6, .05), 1); z("high_n", (43, 9.5), p.blob(43, 9.5, 2.6, 2.2, .2), 1); z("high_w", (31, 37.5), p.blob(31, 37.5, 2.4, 2.0, .2), 1); z("high_e", (77, 19.5), p.blob(77, 19.5, 2.4, 2.0, .2), 1); z("high_r", (20, 8), p.blob(20, 8, 1.6, 1.5, .2), 1); z("look", (87.5, 17.8), p.blob(87.5, 17.8, 1.8, 1.4, .2), 1)
    p.link("high_n", "crown", "cable", pts=[(46, 19)], wide=1.0); p.link("crown", "high_w", "cable", wide=1.0); p.link("crown", "high_e", "cable", pts=[(66, 25)], wide=1.0); p.link("high_n", "high_r", "cable", pts=[(31, 4.4)], wide=1.0); p.link("high_e", "look", "cable", wide=1.0)
    P("north", "high_n", (43, 10), "ladder"); P("clearing", "high_w", (30, 40), "lock", (31, 38)); P("recall", "high_r", (20, 8.4), "ladder"); P("hollow", "high_e", (74, 17), "ladder", (76.4, 19))
    p.solid(); return p

TH = dict(out=["#07131c", "#0a1a24"], trees=["#1c5456", "#22406e", "#3a2f6a", "#24583e", "#1c4a5e"], ground=["#1d6470", "#235a78", "#2f8590"], edge="#7fe0d0", deep=["#241046", "#122a5a"], spark=["#ffb04a", "#ff5a9a", "#4ae0f0", "#ffe08a", "#ffb04a"], wall="#6a4a38", under="#c07a34", bridge=["#d06a4a", "#d8a850", "#5a9ad0", "#7ac080", "#a070d0"], high="#86d060")
def draw(p, a, im_scale=1):
    px = p.px; T = json.load(open(os.path.join(ROOT, "game", "threads.json"))); K = {k["name"]: k["at"] for k in T["knots"]}
    here = {"boot": (4, 38), "scheduler": (72, 24), "recall": (18, 6)}
    for n, (ox, oy) in here.items():                   # les trois puzzles, tels qu'ils sont dans le jeu
        kx, ky = K[n]; at = lambda x, y: ((x - kx) / 100 * px + ox * px, (y - ky) / 100 * px + oy * px); inside = lambda q: kx - 5 <= q["x"] <= kx + 1605 and ky - 5 <= q["y"] <= ky + 905
        m = p.zones[n]["mask"]; mix(a, "#123c4c", m, .55)
        for l in filter(inside, T["lamps"]): x, y = at(l["x"], l["y"]); r = l["r"] / 100 * px; q = a.copy(); disc(a, x, y, r, "#e0a040", .42); disc(a, x, y, 2, "#fff0c0"); a[~m] = q[~m]
        for q in filter(inside, T["props"]):
            x, y = at(q["x"], q["y"]); r = q["r"] / 100 * px
            if q["kind"] == "tree": crown(a, x, y, r * 1.1, [rgb("#5ad0c0"), rgb("#4a90d0")], int(x * 7 + y))
            else: disc(a, x + 1, y + 1, r, "#0a1420"); disc(a, x, y, r, "#c89a60" if q["kind"] == "coil" else "#8a90b8"); disc(a, x, y, r * .5, "#5a4030" if q["kind"] == "coil" else "#c0c8e8")
        im = Image.fromarray(np.clip(a, 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
        for w in T["walls"]:
            q = [at(*v) for v in w["p"]]
            if all(kx - 5 <= v[0] <= kx + 1605 and ky - 5 <= v[1] <= ky + 905 for v in w["p"]): d.line(q, fill=(16, 10, 24), width=5); d.line(q, fill=(240, 210, 160), width=2)
        x0, y0 = ox * px, oy * px; d.rectangle([x0, y0, x0 + 16 * px - 1, y0 + 9 * px - 1], outline=(255, 226, 150)); a = np.array(im).astype(float)
    # la porte : ce qu'on cherche ; et l'arène derrière
    x, y = 84.2 * px, 13 * px
    for r, c in ((34, "#2a1426"), (30, "#5a2436"), (24, "#a03a34"), (17, "#5a2436"), (12, "#ffb060"), (6, "#fff0c0")): disc(a, 91.4 * px, 11.6 * px, r, c, .85)
    # init, le plus vieil arbre : son tronc, et ses racines qui pendent dans la ville
    cx, cy = 51 * px, 33 * px; rr = np.random.default_rng(1)
    for i in range(26):
        t = i / 26 * math.tau; l = 26 + rr.random() * 26; c = rgb(["#e08a4a", "#8a6ad0", "#4a90b0", "#d8b070", "#a05a40"][i % 5])
        for k in np.arange(16, l, .6): X, Y = int(cx + math.cos(t + math.sin(k * .16 + i) * .16) * k), int(cy + math.sin(t + math.sin(k * .16 + i) * .16) * k * .9); a[Y:Y + 2, X:X + 2] = c * (1.15 - k / l * .7)
    disc(a, cx, cy, 21, "#0a0610", .8); Y, X = np.mgrid[0:p.H, 0:p.W]; m = np.hypot(X - cx, Y - cy) < 19; g = np.hypot(X - cx, Y - cy); t = np.arctan2(Y - cy, X - cx)
    for i, c in enumerate(["#e08a4a", "#8a6ad0", "#4a90b0", "#d8b070", "#a05a40"]): mm = m & (((t * 5 / math.tau * 3 + g * .02).astype(int) + 20) % 5 == i); a[mm] = rgb(c) * .8
    mix(a, "#1a1018", m & ((g.astype(int) % 5) == 0), .5); mix(a, "#ffe8b0", m & (g < 4))
    for q in ((87, 43.4), (33.6, 53.4), (24.6, 31.6), (69, 12)): glow(a, q[0] * px, q[1] * px, 26, "#c08030", .8); disc(a, q[0] * px, q[1] * px, 2, "#fff4c8")
    for x, y, r, c in ((26.4, 41.6, 1.7, ["#60e0b0", "#40b0a0"]), (47, 14.4, 2.2, ["#c08af0", "#8a60d0"]), (69.6, 50.4, 1.8, ["#8a90ff", "#5a60d0"]), (72.6, 11.6, 1.7, ["#e0a060", "#b07040"]), (62.4, 57.6, 1.8, ["#ff80a0", "#c05080"]), (88.6, 46.6, 1.9, ["#f0d060", "#a0a040"])): crown(a, x * px, y * px, r * px, [rgb(v) for v in c], int(x * 9))
    canopy(p, a, TH); return a
def final():
    p = forest(8); f = p.check("forest", "boot", "socket", ENDS, ("recall", "scheduler")); a = draw(p, paint(p, TH)); px = p.px
    PW = 350; im = Image.new("RGB", (p.W + PW, p.H + 74), (10, 9, 20)); im.paste(Image.fromarray(np.clip(a, 0, 255).astype("uint8")), (0, 0)); d = ImageDraw.Draw(im)
    for q in p.ports:
        passage(im, q, px)
        if q["kind"] in ("folder", "drop") or math.dist(q["at"], q["to"]) > 1.2: passage(im, {**q, "at": q["to"], "kind": q["kind"] if q["kind"] != "drop" else "drop"}, px) if q["kind"] != "drop" else None
    her(im, 6.3 * px, 42.6 * px); screen_(im, 8, p.H - 9 * px - 10, px)
    d.rectangle([81.3 * px, 11.6 * px, 83.2 * px, 15.4 * px], fill=(20, 8, 16)); d.rectangle([81.7 * px, 12 * px, 82.8 * px, 15 * px], fill=(255, 80, 60)); d.line([(82.2 * px, 12 * px), (82.2 * px, 15 * px)], fill=(255, 220, 160))
    spots = [(9, 40, "1"), (40.4, 36, "2"), (51, 33, "3"), (22, 13, "4"), (76, 26, "5"), (82.2, 10.2, "6"), (52, 47.4, "7"), (47.4, 28.2, "8"), (61, 60.6, "9"), (13.5, 31.8, "10"), (96.5, 52.8, "10"), (31, 63, "11"), (55.5, 3.8, "11"), (87.5, 15.4, "12")]
    for x, y, s in spots: tag(im, x * px, y * px, s, "#ffe08a")
    X = p.W + 16; y = 10; text(im, (X, y), "THREAD FOREST", "#8ff0d8", "Jersey10", 40); y += 36; text(im, (X, y), "le plan proposé, sur trois étages", "#b8c0e0"); y += 24
    for n, t in (("1", "BOOT : l'arrivée, puzzle inchangé"), ("2", "THE RIM : premier regard dans le trou"), ("3", "INIT, l'arbre numéro 1 : le repère"), ("4", "RECALL : puzzle inchangé, 1re moitié"), ("5", "SCHEDULER : puzzle inchangé, 2e moitié"), ("6", "SOCKET 4 : la porte, puis l'arène"), ("7", "THE WELDERS : leur camp, en dessous"), ("8", "THE CROWN : on voit toute la forêt"), ("9", "LOCK_4 : île fermée par ce programme"), ("10", "dossiers jumeaux : on entre là, on sort ici"), ("11", "dossiers jumeaux, l'autre paire"), ("12", "le balcon : la sortie, vue trop tôt")):
        tag(im, X + 9, y + 9, n, "#ffe08a"); text(im, (X + 24, y), t, "#e8e4f4"); y += 18
    y += 7
    for k, t in (("ladder", "échelle : monter, descendre"), ("lock", "raccourci : s'ouvre de l'autre côté"), ("drop", "saut : sans retour"), ("folder", "dossier")): passage(im, dict(kind=k, at=((X + 9) / px, (y + 9) / px)), px); text(im, (X + 24, y), t, "#c8c4dc"); y += 17
    # les trois étages, décollés
    y += 4; k = .30; dy = 46; W0, H0 = p.W, p.H
    for f_, n, sub, c, j in ((-1, "DESSOUS", "corniches des soudeurs", TH["under"], 2), (0, "SOL", "la forêt", "#2f8a94", 1), (1, "CIME", "les câbles", TH["high"], 0)):
        oy = y + j * dy; Q = np.zeros((78, 290), bool); m = p.floor[f_]; m = grow(m, 2) if f_ else m; Y_, X_ = np.mgrid[0:78, 0:290]; v = (Y_ / .115).astype(int); u = ((X_ - (78 - Y_) * .35) / k).astype(int); ok = (u >= 0) & (u < W0) & (v >= 0) & (v < H0); Q[ok] = m[v[ok], u[ok]]
        arr = np.array(im); part = arr[oy:oy + 78, X:X + 290]; sh = np.roll(Q, 2, 0) & ~Q; part[: Q.shape[0]][sh] = (rgb(c) * .35).astype("uint8"); part[Q] = (rgb(c) * (1.0 if f_ else .9)).astype("uint8"); e = Q & ~np.roll(Q, 1, 0); part[e] = np.minimum(255, rgb(c) * 1.4).astype("uint8"); im = Image.fromarray(arr); text(im, (X + 252, oy + 34), n, c, "Jersey10", 20, back="#0a0914")
    d = ImageDraw.Draw(im); d.line([(0, p.H), (p.W + PW, p.H)], fill=(60, 54, 90)); d.line([(p.W, 0), (p.W, p.H)], fill=(60, 54, 90))
    cur = 9.0; s1 = f"Calculé sur ce plan : {f['area']:.0f} écrans où marcher (9 aujourd'hui), tout est accessible. De l'arrivée à la porte en passant par les deux puzzles : {f['trip']:.0f} écrans."
    s2 = "Entre deux lieux, il y a toujours au moins deux chemins sans passage commun. Exceptions voulues : l'arrivée, l'entrée de SCHEDULER, la porte, le balcon, les racines."
    text(im, (12, p.H + 12), s1, "#e8e4f4"); text(im, (12, p.H + 38), s2, "#a8a4c4")
    im = im.resize((im.width * 2, im.height * 2), 0); im.save(os.path.join(ROOT, "docs", "monde", "foret_plan.png")); print(im.size); return f
if __name__ == "__main__": final()
