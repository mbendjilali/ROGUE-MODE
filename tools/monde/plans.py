from carte import *
import foret
def city():
    p = Plan(74, 44, 5, 21); z, l, P = p.zone, p.link, p.port
    p.holes = p.way([(35, 0), (33, 9), (38, 17), (35, 25), (40, 34), (38, 44)], 5.0) | p.blob(37, 21, 4.6, 3.8) | p.way([(38, 21), (50, 22), (54, 19)], 2.6)
    z("term", (8, 8), p.blob(8, 8, 5.2, 3.8)); z("market", (15, 21), p.blob(15, 21, 6.2, 3.8)); z("garage", (9, 35), p.blob(9, 35, 5.4, 4.2)); z("plaza", (26, 34), p.blob(26, 34, 4.8, 3.8)); z("north_w", (24.5, 9), p.blob(24.5, 9, 4.4, 3.4))
    z("north_e", (46, 8), p.blob(46, 8, 4.8, 3.6)); z("south_e", (51, 34), p.blob(51, 34, 5.0, 3.8)); z("tower", (62, 21), p.blob(62, 21, 5.6, 4.6)); z("slum", (66, 36), p.blob(66, 36, 4.6, 3.6)); z("depot", (64, 7), p.blob(64, 7, 5.0, 3.4)); z("mid", (46, 26.5), p.blob(46, 26.5, 3.2, 1.9))
    l("term", "north_w", pts=[(16, 6)]); l("term", "market", pts=[(9, 15)]); l("market", "north_w", pts=[(20, 15)], wide=1.6); l("market", "garage", pts=[(10, 28)]); l("garage", "plaza", pts=[(17, 38)]); l("market", "plaza", pts=[(22, 27)], wide=1.6)
    l("north_w", "north_e", "bridge", wide=3.4); l("plaza", "south_e", "bridge", wide=3.4); l("north_e", "depot", pts=[(55, 10)]); l("depot", "tower", pts=[(66, 13)]); l("tower", "slum", pts=[(68, 29)]); l("slum", "south_e", pts=[(58, 38)]); l("south_e", "mid", wide=1.6); l("mid", "tower", pts=[(54, 27)], wide=1.6); l("north_e", "tower", pts=[(50, 15), (57, 16)], wide=1.6)
    z("roof_w", (19, 14.6), p.blob(19, 14.6, 2.6, 1.9, .1), 1); z("roof_m", (30, 21), p.blob(30, 21, 2.8, 2.2, .1), 1); z("roof_e", (55, 12.6), p.blob(55, 12.6, 2.6, 1.9, .1), 1); z("roof_s", (57, 31.6), p.blob(57, 31.6, 2.4, 1.8, .1), 1)
    l("roof_w", "roof_m", "cable", wide=1.1); l("roof_m", "roof_e", "cable", pts=[(44, 16)], wide=1.1); l("roof_e", "roof_s", "cable", pts=[(59, 22)], wide=1.1); l("roof_m", "roof_s", "cable", pts=[(43, 30.5)], wide=1.1)
    z("quay", (36.4, 26), p.blob(36.4, 26, 1.9, 3.2), -1); z("sub_w", (14, 28.6), p.blob(14, 28.6, 3.0, 1.7), -1); z("sub_e", (60, 40), p.blob(60, 40, 3.2, 1.7), -1); l("sub_w", "quay", "tunnel", pts=[(25, 28)], wide=1.5); l("quay", "sub_e", "tunnel", pts=[(40, 35), (48, 40)], wide=1.5)
    P("market", "roof_w", (18, 18), "ladder", (18.6, 15)); P("plaza", "roof_m", (27, 30), "ladder", (29.6, 22)); P("depot", "roof_e", (60, 8.6), "ladder", (56, 12)); P("slum", "roof_s", (63, 34), "lock", (58, 31.6)); P("garage", "sub_w", (12, 32), "ladder", (13.4, 29)); P("mid", "quay", (43.6, 26), "ladder", (37.4, 26)); P("slum", "sub_e", (64, 38.6), "ladder", (61.6, 40))
    P("term", "garage", (5.4, 9.4), "bus", (6, 35)); P("garage", "south_e", (7.4, 37.4), "bus", (51.6, 36)); P("south_e", "depot", (53.6, 33), "bus", (66.6, 6))
    p.bus = [(5.4, 9.4), (4, 22), (6, 35), (8, 41), (28, 41.6), (51.6, 36.4), (60, 26), (70, 20), (71, 9), (66.6, 6), (50, 3), (30, 3), (12, 3.4), (5.4, 9.4)]
    th = dict(out=["#0c0a20", "#120e2a"], around="blocks", trees=["#3a3568", "#2a3f66", "#4a3060", "#2e4a66"], ground=["#4a3f86", "#3a4a88", "#7a68c0"], edge="#c0a8ff", deep=["#0a2038", "#1a1040"], spark=["#ffb04a", "#ff5a9a", "#4ae0f0", "#ffe08a"], wall="#4a3a6a", under="#c07a34", bridge=["#8a90c0", "#6a70a0"], high="#ff8ab8")
    return p, "city", "term", "tower", ("term",), ("garage", "plaza"), th, [("arrivée", 8, 8), ("DRIVE C:", 62, 20), ("NORTH BRIDGE", 35, 9), ("SOUTH BRIDGE", 39, 34)]
def mine():
    p = Plan(66, 48, 5, 33); p.over = 1; z, l, P = p.zone, p.link, p.port; X, Y = 32, 24; p.holes = p.ring(X, Y, 0, 22.6, .03); A = lambda r, t: (X + r * math.cos(math.radians(t)), Y + r * math.sin(math.radians(t)))
    for k, a, b, t0, t1, at in (("r1n", 18.6, 22.6, 200, 318, 262), ("r1e", 18.6, 22.6, 330, 82, 25), ("r1w", 18.6, 22.6, 94, 190, 160), ("r2n", 11.8, 15.4, 236, 48, 322), ("r2s", 11.8, 15.4, 62, 222, 140), ("r3w", 5.8, 8.8, 112, 322, 215), ("r3e", 5.8, 8.8, 334, 100, 40)): z(k, A((a + b) / 2, at), p.arc(X, Y, a, b, t0, t1))
    z("hub", (X, Y), p.ring(X, Y, 0, 2.6)); z("lift", (4.6, 22), p.blob(4.6, 22, 3.6, 3.4)); z("vault", (59, 9), p.blob(59, 9, 4.4, 3.4)); z("bad", (60, 40), p.blob(60, 40, 3.8, 3.2)); z("camp", (12, 5), p.blob(12, 5, 4.4, 2.8)); z("press", (13, 43), p.blob(13, 43, 4.4, 2.8))
    R = lambda a, b, r0, r1, t, k="path", w=1.9: l(a, b, k, pts=[A(r0, t), A(r1, t)], wide=w, only=True)
    R("r1n", "r2n", 19.5, 14.6, 286, "bridge"); R("r1e", "r2n", 19.5, 14.6, 10, "bridge"); R("r1e", "r2s", 19.5, 14.6, 72, "bridge"); R("r1w", "r2s", 19.5, 14.6, 176, "bridge"); R("r2n", "r3w", 12.6, 8, 300, "bridge"); R("r2s", "r3w", 12.6, 8, 170, "bridge"); R("r2n", "r3e", 12.6, 8, 30, "bridge"); R("r3w", "hub", 6.6, 2, 250, "bridge", 1.6); R("r3e", "hub", 6.6, 2, 60, "bridge", 1.6)
    l("r1n", "r1e", "bridge", pts=[A(20.6, 316), A(20.6, 324), A(20.6, 332)], wide=1.8, only=True); l("r2n", "r2s", "bridge", pts=[A(13.6, 46), A(13.6, 55), A(13.6, 64)], wide=1.8, only=True)
    l("lift", "r1w", pts=[(9, 25), A(20.6, 178)], wide=2.4, only=True); l("lift", "camp", pts=[(5, 12)]); l("camp", "r1n", pts=[(18, 5), A(21, 225)]); l("lift", "press", pts=[(4, 34)]); l("press", "r1w", pts=[(18, 41), A(21, 126)]); l("r1e", "vault", pts=[A(21.4, 330), (55, 11)], only=True); l("r1e", "bad", pts=[A(21.4, 36), (56, 38)], only=True)
    z("vein_n", (45, 3), p.blob(45, 3, 3.2, 1.7), -1); z("vein_e", (63, 24), p.blob(62.6, 24, 1.8, 3.4), -1); l("vein_n", "vein_e", "tunnel", pts=[(56, 4), (62, 12)], wide=1.5)
    P("vault", "vein_e", (61, 11), "ladder", (62.4, 21)); P("bad", "vein_e", (62, 38), "ladder", (62.6, 27)); P("r1n", "vein_n", (39, 5), "ladder", (43, 3)); P("press", "r3w", (17, 42), "lock", A(7.4, 140)); P("camp", "bad", (9, 4), "folder", (61, 41))
    th = dict(out=["#180c14", "#201018"], around="rock", trees=["#4a2c30", "#3a2438", "#54342c"], ground=["#6a4a7a", "#7a4a5a", "#a87a80"], edge="#e8b0a0", deep=["#40100c", "#6a1a0c"], lights=0, spark=["#ffb04a"], wall="#7a4a30", under="#c07a34", bridge=["#c08a50", "#8a5a38"], high="#ffd070")
    return p, "mine", "lift", "hub", ("lift", "hub"), ("vault",), th, [("DRIVE C:", 4.6, 22), ("vers l'enfer", 32, 23)]
def hell():
    p = Plan(60, 40, 5, 44); p.over = 1; z, l, P = p.zone, p.link, p.port; p.holes = p.blob(30, 22, 30, 21, .16)
    for k, x, y, a, b in (("base", 30, 36, 6, 2.8), ("w1", 14, 30, 4.6, 2.8), ("w2", 9, 18, 4.0, 3.2), ("fan", 21, 22.5, 3.4, 3.0), ("m1", 32, 26, 3.8, 2.4), ("m2", 30, 15.5, 3.6, 2.2), ("e1", 47, 30, 4.8, 3.0), ("e2", 51, 18, 4.0, 3.2), ("fin", 41, 21.5, 3.0, 2.6), ("wall_w", 19, 9.6, 4.4, 2.0), ("wall_e", 41, 9.6, 4.4, 2.0), ("gate", 30, 5.4, 4.0, 1.8)): z(k, (x, y), p.blob(x, y, a, b, .3))
    for a, b in (("base", "w1"), ("base", "e1"), ("base", "m1"), ("w1", "w2"), ("w1", "fan"), ("fan", "m2"), ("fan", "m1"), ("m1", "fin"), ("e1", "e2"), ("e1", "fin"), ("fin", "m2"), ("w2", "wall_w"), ("e2", "wall_e"), ("m2", "wall_w"), ("m2", "wall_e"), ("wall_w", "gate"), ("wall_e", "gate")): l(a, b, "bridge", wide=1.5)
    z("pipe_w", (12, 24), p.blob(12, 24, 2.2, 1.6), -1); z("pipe_e", (49, 24), p.blob(49, 24, 2.2, 1.6), -1); l("pipe_w", "pipe_e", "ledge", pts=[(22, 32), (38, 31)], wide=1.2); P("w1", "pipe_w", (12, 28.6), "ladder", (12, 25)); P("e2", "pipe_e", (50, 20.4), "ladder", (49.4, 23.4)); P("wall_w", "base", (17, 9), "lock", (27, 36.6))
    th = dict(out=["#10060c", "#180810"], around="rock", trees=["#3a1420", "#2c1020", "#46181c"], ground=["#6a3a4c", "#5a3450", "#9a5a60"], edge="#ff9a70", deep=["#c8300c", "#ff8a1c"], lights=0, spark=["#ffb04a"], wall="#6a2018", under="#b06a5a", bridge=["#a08090", "#6a5060"], high="#ffd070")
    return p, "hell", "base", "gate", ("gate",), (), th, [("arrivée", 30, 36), ("FIREWALL", 30, 4.6)]
def leak():
    p = Plan(48, 34, 5, 55); z, l, P = p.zone, p.link, p.port; p.holes = p.way([(48, 4), (41, 9), (38, 18), (41, 27), (36, 34)], 5.0)
    for k, x, y, a, b in (("beach", 6, 6, 4.6, 3.6), ("bank1", 9, 18, 3.2, 5.0), ("bank2", 17.5, 11, 2.8, 4.6), ("wreck", 24.5, 20, 4.6, 3.8), ("bank3", 27, 7, 3.0, 4.2), ("grotto", 13, 29, 4.6, 2.8), ("bank4", 31, 29, 4.4, 2.6), ("valve", 44, 17, 2.6, 4.0)): z(k, (x, y), p.blob(x, y, a, b))
    for a, b, q in (("beach", "bank1", [(5, 12)]), ("beach", "bank2", [(13, 5)]), ("bank1", "grotto", []), ("bank1", "wreck", [(17, 21)]), ("bank2", "wreck", [(20, 15)]), ("bank2", "bank3", [(22, 5)]), ("bank3", "wreck", [(30, 14)]), ("grotto", "bank4", [(22, 31)]), ("wreck", "bank4", [])): l(a, b, pts=q, wide=1.7)
    l("wreck", "valve", "bridge", pts=[(34, 19)], wide=1.5); z("float1", (12.6, 23), p.blob(12.6, 23, 1.8, 1.4, .1), 1); z("float2", (34, 11.6), p.blob(34, 11.6, 1.8, 1.4, .1), 1); l("float1", "float2", "cable", pts=[(22, 26), (30, 22)], wide=1.0); P("bank1", "float1", (10.6, 21), "ladder", (12, 23)); P("bank3", "float2", (29.6, 9), "ladder", (33.4, 11.4))
    z("trench", (39.4, 23), p.blob(39.4, 23, 1.6, 3.6), -1); P("valve", "trench", (42.6, 20), "ladder", (40, 22)); P("bank4", "trench", (35, 29), "ladder", (39, 26))
    th = dict(out=["#06202c", "#082834"], around="waves", trees=["#0e4a5a", "#12586a", "#0c3c50"], ground=["#2a7a8a", "#2a6a90", "#60c0c0"], edge="#a0fff0", deep=["#061430", "#0a1c40"], spark=["#ffb04a", "#4ae0f0"], wall="#1a4a5a", under="#4a90a0", bridge=["#5ab090", "#3a8078"], high="#e0f0ff")
    return p, "leak", "beach", "trench", ("beach",), ("valve",), th, [("ligne noyée", 6, 6), ("vers la mine", 40, 23), ("MODE 2", 24.5, 19)]
def west():
    p = Plan(44, 30, 5, 66); z, l, P = p.zone, p.link, p.port; p.holes = p.way([(28, 30), (30, 22), (35, 16), (33, 8), (37, 0)], 4.6)
    for k, x, y, a, b in (("stop", 5, 14, 3.6, 3.2), ("street", 16, 11.5, 6.6, 2.6), ("alley", 15, 4, 5.4, 1.7), ("square", 24, 17, 3.8, 3.4), ("yard", 11, 23, 5.0, 3.0), ("mesa", 40, 21, 3.0, 4.2), ("tunnel", 40, 7, 2.8, 3.0)): z(k, (x, y), p.blob(x, y, a, b))
    l("stop", "street"); l("stop", "alley", pts=[(6, 6)], wide=1.6); l("alley", "street", pts=[(20.6, 5), (21.4, 9)], wide=1.6); l("street", "square"); l("stop", "yard", pts=[(5, 20)]); l("yard", "square", pts=[(19, 23)]); l("square", "mesa", "bridge", pts=[(31, 20)], wide=1.6); l("mesa", "tunnel", pts=[(41, 14)]); l("street", "tunnel", "bridge", pts=[(26, 9)], wide=1.6)
    z("roof", (16.4, 7.6), p.blob(16.4, 7.6, 4.4, 1.0, .1), 1); P("alley", "roof", (12.6, 4.6), "ladder", (13.4, 7.6)); P("square", "roof", (22, 14.6), "lock", (20, 7.8))
    th = dict(out=["#2a140e", "#341a10"], around="rock", trees=["#7a3a20", "#6a3020", "#8a4a28"], ground=["#c8783a", "#b8642e", "#e8a060"], edge="#ffe0a0", deep=["#0e4a50", "#126068"], lights=0, spark=["#ffb04a"], wall="#8a4a28", under="#c07a34", bridge=["#a06a3a", "#7a4a28"], high="#e0c090")
    return p, "west", "stop", "tunnel", ("stop",), (), th, [("Bus", 5, 13.6), ("tunnel de la mine", 37.4, 6)]
def port():
    p = Plan(30, 18, 5, 77); z, l, P = p.zone, p.link, p.port; p.holes = p.box(0, 0, 0, 0)
    for k, x, y, a, b in (("door", 4, 14, 3.0, 2.2), ("quay", 14, 14, 5.6, 1.9), ("modem", 24, 12, 3.6, 2.6), ("pier", 14, 5, 3.2, 1.3), ("beach", 4, 7, 2.6, 2.4)): z(k, (x, y), p.blob(x, y, a, b, .3))
    l("door", "quay"); l("quay", "modem"); l("quay", "pier", wide=1.6); l("door", "beach", wide=1.6); l("beach", "pier", pts=[(8, 5)], wide=1.2); l("modem", "pier", pts=[(21, 6)], wide=1.2)
    th = dict(out=["#4a4a90", "#5a5298"], around="waves", trees=["#7a78c0", "#e0a0b0", "#6a6cb0", "#ffd0a0"], ground=["#b08088", "#a87880", "#d8b0a0"], edge="#ffe8c0", deep=["#4a4a90", "#5a5298"], lights=0, spark=["#ffb04a"], wall="#7a5a70", under="#c07a34", bridge=["#c08a50"], high="#ffd070")
    return p, "port", "door", "pier", (), (), th, [("firewall", 4, 14), ("le départ", 14, 4.6)]
def home():
    p = Plan(22, 16, 5, 88); z, l, P = p.zone, p.link, p.port; p.holes = p.box(0, 0, 0, 0)
    for k, x, y, a, b in (("camp", 11, 8.4, 4.2, 3.2), ("bench", 18, 5, 2.2, 1.8), ("shelf", 4.4, 5, 2.4, 1.8), ("bus", 11, 14, 2.4, 1.4), ("heap", 17.6, 12, 2.4, 1.7)): z(k, (x, y), p.blob(x, y, a, b, .3))
    l("camp", "bench", wide=1.6); l("camp", "shelf", wide=1.6); l("camp", "bus", wide=1.8); l("camp", "heap", wide=1.6); l("bench", "heap", pts=[(20, 8.4)], wide=1.2); l("shelf", "bus", pts=[(4.4, 11)], wide=1.2)
    th = dict(out=["#1a1428", "#221a34"], around="blocks", trees=["#5a5478", "#6a6088", "#4a4468"], ground=["#a07860", "#8a6a70", "#c8a080"], edge="#ffe0b0", deep=["#1a1428", "#221a34"], spark=["#ffd257", "#6de08a", "#5ad0ff"], wall="#5a4a50", under="#c07a34", bridge=["#c08a50"], high="#ffd070")
    return p, "home", "camp", "bus", (), (), th, [("le feu", 11, 7.6), ("le Bus", 11, 14)]
def draw(q):
    p, name, start, end, ends, tour, th, words = q; p.solid(); f = p.check(name, start, end, ends, tour); a = paint(p, th, p.seed); px = p.px; H, W = p.H, p.W
    if name == "mine": glow(a, 32 * px, 24 * px, 62, "#ff4a18", .7)
    if name == "hell":
        n = noise(H, W, 5, 9); G = p.floor[0]; m = p.holes & ~G; a[m & (n > .62)] = rgb("#ffd050"); a[m & (n < .36)] = rgb("#8a1c10"); x, y = 30 * px, 1.6 * px; glow(a, x, y + 4, 46, "#ff3010", 1.0)
        for i in range(17): t = i / 17 * math.tau; [disc(a, x + math.cos(t) * k, y + 6 + math.sin(t) * k * .6, 2.4 - k * .1, "#f02028") for k in np.arange(4, 19 - 5 * (i % 2), 1)]
        disc(a, x, y + 6, 9, "#f02028"); a[int(y):int(y) + 13, int(x) - 1:int(x) + 2] = rgb("#14040a")
        for t in (118, 90, 62):
            Y, X = np.mgrid[0:H, 0:W]; g = np.degrees(np.arctan2(Y - y - 6, X - x)); d = np.hypot(X - x, Y - y); m = (abs(g - t) < 5) & (d > 22) & (d < 150) & (bayer(H, W) < .62); a[m] = a[m] * .55 + rgb("#ff4028") * .45
    if name == "leak": disc(a, 24.5 * px, 18.6 * px, 11, "#0a1c30"); disc(a, 24.5 * px, 18 * px, 10, "#2a5a9a"); a[int(17 * px):int(18.6 * px), int(23.7 * px)] = 230; a[int(17 * px):int(18.6 * px), int(25.3 * px)] = 230
    if name == "west":
        for i, c in enumerate(["#c84a30", "#7a5ab0", "#4a90a0", "#d8a040"]): x = int((10.4 + i * 3.4) * px); a[int(6.4 * px):int(9.4 * px), x:x + 14] = rgb(c) * .8; a[int(6.4 * px):int(6.8 * px), x:x + 14] = rgb(c) * 1.3
        disc(a, 24 * px, 18 * px, 7, "#3a1c14"); disc(a, 24 * px, 17.4 * px, 6, "#c8a878"); a[int(17.4 * px), int(24 * px):int(24 * px) + 5] = rgb("#3a1c14"); a[int(16.6 * px):int(17.4 * px), int(24 * px)] = rgb("#3a1c14")
    if name == "port": a[int(5 * px):int(14 * px), int(13.2 * px):int(14.8 * px)] *= .9; disc(a, 25 * px, 11 * px, 7, "#d8594a"); disc(a, 25 * px, 11 * px, 4, "#fff0c0"); glow(a, 14 * px, 0, 60, "#ffc070", .8)
    if name == "home":
        for r, c in ((14, "#3c4a86"), (11, "#8a6ab0"), (8, "#3c4a86")): disc(a, 11 * px, 9 * px, r, c)
        disc(a, 11 * px, 9 * px, 4, "#ffb040"); glow(a, 11 * px, 9 * px, 50, "#ff9a40", .7)
        for i in range(16): t = i / 16 * math.tau; disc(a, 11 * px + math.cos(t) * 40, 8 * px + math.sin(t) * 30, 1.2, ["#ff6b5a", "#ffd257", "#6de08a", "#5ad0ff"][i % 4])
    if name == "city":
        disc(a, 63 * px, 21 * px, 15, "#1a1430"); disc(a, 63 * px, 20 * px, 14, "#8a94c8"); disc(a, 63 * px, 20 * px, 11, "#aab4e4"); [disc(a, (62.3 + k) * px, 20 * px, 1.4, "#182060") for k in (0, 1.4)]
    canopy(p, a, th); im = Image.fromarray(np.clip(a, 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
    if hasattr(p, "bus"):
        b = [(x * px, y * px) for x, y in p.bus]; d.line([(x + 1, y + 3) for x, y in b], fill=(8, 6, 20), width=4); d.line(b, fill=(255, 214, 80), width=3); d.line(b, fill=(120, 80, 40), width=1)
    for k in p.ports: passage(im, k, px); passage(im, {**k, "at": k["to"]}, px) if k["kind"] != "drop" and math.dist(k["at"], k["to"]) > 1.8 else None
    for s, x, y in words: w = width(s, "Jersey10", 13); text(im, (min(max(2, x * px - w / 2), W - w - 2), y * px - 6), s, "#fff6dc", "Jersey10", 13, back="#100a18")
    d = ImageDraw.Draw(im); d.rectangle([0, 0, W - 1, H - 1], outline=(70, 62, 100)); return im, f
WORDS = {"city": ("METROCITY", "#c0a8ff", "Deux rives, deux ponts : NORTH BRIDGE et SOUTH BRIDGE, les vrais noms des puces d'une carte mère. Des toits, des rues, une ligne noyée. Le Bus (en jaune) en fait le tour : elle marche dans son ombre."),
 "mine": ("DATA MINE", "#ffb890", "Des anneaux autour du phare, cassés, reliés de travers. On aligne les wagons pour que leur ombre fasse un chemin jusqu'au puits."),
 "hell": ("HELL BIOS", "#ff7a5a", "Des îles sur le feu, et son œil au bout de toutes les routes. Il y en a trois : ses rayons tournent, on change de route."), "leak": ("MEMORY LEAK", "#8af0f0", "Le niveau de l'eau change la carte. Haute, on nage par-dessus tout. Basse, il y a des murs, donc de l'ombre."),
 "west": ("LEGACY", "#ffc880", "Une rue, sa ruelle, ses toits, un canyon. On tourne le soleil avec l'horloge."), "port": ("THE PORT", "#ffd8c0", "Très court. Plus rien ne brûle."), "home": ("LOST+FOUND", "#ffe08a", "Le foyer, tout autour du feu.")}
def sheet():
    I = {}
    for g in (city, mine, hell, leak, west, port, home): q = g(); I[q[1]] = draw(q)
    W_, H_ = 1100, 716; im = Image.new("RGB", (W_, H_), (10, 9, 20)); T = lambda *a, **k: text(im, *a, **k)
    T((16, 6), "LES AUTRES PLANS", "#e8e4f4", "Jersey10", 36); T((270, 20), "même échelle pour tous", "#a8a4c4")
    for k, x, y, w in (("city", 16, 52, 370), ("mine", 408, 52, 330), ("hell", 762, 52, 322), ("leak", 16, 400, 240), ("west", 280, 400, 220), ("port", 524, 400, 160), ("home", 708, 400, 128)):
        i, f = I[k]; im.paste(i, (x, y)); n, c, l = WORDS[k]; yy = y + i.height + 3; T((x, yy), n, c, "Jersey10", 26); r = round(f["area"]); s = f"{r} écrans" if r > 1 else "1 écran"
        if k == "home": T((x, yy + 24), s, "#fff0c8"); yy += 18
        else: T((x + width(n, "Jersey10", 26) + 8, yy + 7), s, "#fff0c8")
        for j, t in enumerate(wrap(l, w)): T((x, yy + 27 + j * 18), t, "#c8c4dc")
    x, y = 862, 400; screen_(im, x, y, 5, "un écran"); y += 58
    for k, t in (("ladder", "monter, descendre"), ("lock", "raccourci, à ouvrir d'en face"), ("folder", "dossiers jumeaux"), ("bus", "arrêt du Bus")): passage(im, dict(kind=k, at=((x + 6) / 5, (y + 10) / 5)), 5); T((x + 20, y), t, "#e8e4f4"); y += 20
    y += 8
    for t in wrap("Au-dessus du sol : les passerelles claires. En dessous : l'orange hachuré.", 220) + [""] + wrap("Calculé sur ces plans : on peut aller partout, et il y a toujours deux chemins différents entre deux lieux, sauf vers l'arrivée et la sortie.", 220): T((x, y), t, "#a8a4c4"); y += 18
    im = im.resize((W_ * 2, H_ * 2), 0); im.save(os.path.join(ROOT, "docs", "monde", "plans.png")); print("total", sum(f["area"] for i, f in I.values()))
if __name__ == "__main__": sheet()
