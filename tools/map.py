# Construit game/threads.json, la carte de Thread Forest : python tools/map.py    (demande numpy)
# Le plan est celui du level designer (docs/monde/foret_plan.png, tools/monde/foret.py) : une fleur autour d'un trou. Une unité du plan vaut 100.
# L'ouest a été joué par Moussa : ses abris, ses sentiers et ses arbres sont figés dans tools/west.json, seul l'est est tiré au hasard. Les puzzles (« noeuds ») viennent de tools/knots.json, trouvés par « node tools/knots.js gen ».
# Ensuite : node tools/knots.js vérifie les puzzles dans la carte, et le test « knots » les joue à la souris.
import json, random, math, os, heapq, collections
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,"..","game")
random.seed(7)
W,H=10400,6600; SEAM=5700; G=20; NX,NY=W//G,H//G; M=20       # une case de 20 ; M : ce qui déborde de la carte, pour que les crevasses y finissent
STEP=110; WEST=json.load(open(os.path.join(HERE,"west.json")))
Y,X=(np.mgrid[-M:NY+M,-M:NX+M]+.5)*G/100

# ---------- la forme : des taches et des chemins au bord irrégulier ----------
def noise(step,seed):                    # les 350 premières colonnes sont celles de l'ouest : la forme de ce qui est joué ne bouge pas
    h,w=X.shape; old=350//step+3; r=np.random.default_rng(seed).random((h//step+3,old)); r=np.hstack([r,np.random.default_rng(seed+50).random((h//step+3,w//step+3-old))]); y,x=np.mgrid[0:h,0:w]/step; i,j=y.astype(int),x.astype(int); f,g=y-i,x-j; f=f*f*(3-2*f); g=g*g*(3-2*g)
    return (r[i,j]*(1-g)+r[i,j+1]*g)*(1-f)+(r[i+1,j]*(1-g)+r[i+1,j+1]*g)*f
N=noise(11,1)*.65+noise(5,2)*.35
def blob(x,y,rx,ry,rough=.5): return np.sqrt(((X-x)/rx)**2+((Y-y)/ry)**2)<1+(N-.5)*rough
def box(x,y,w,h): return (X>=x)&(X<x+w)&(Y>=y)&(Y<y+h)
def way(p,wide,rough=.9):
    d=np.full(X.shape,1e9)
    for a,b in zip(p,p[1:]):
        vx,vy=b[0]-a[0],b[1]-a[1]; u=np.clip(((X-a[0])*vx+(Y-a[1])*vy)/(vx*vx+vy*vy),0,1); d=np.minimum(d,np.hypot(X-a[0]-vx*u,Y-a[1]-vy*u))
    return d<wide/2+(N-.5)*rough
hole=blob(51,33,7.4,6.6)|way([(51,38),(53,44),(50,50),(53,56),(50,68)],3.4)|way([(55,29),(61,23),(60,17),(64,9),(62,-3)],3.2)|way([(45,31),(39,27),(37,23),(31,23.6),(22,25),(12,22.5),(-3,25)],3.0)|way([(56,35),(66,37.2),(74,38),(77,36.8)],2.5)
at=dict(clearing=(27,43),west=(24,32),rim_w=(40,37),rim_s=(45,43.6),low=(35,54.6),gate_r=(25.5,17.8),north=(47,11.4),rim_n=(49,24.0),nook_w=(13.5,30),nook_s=(31,61.6),nook_n=(55,5.6),
        rim_e=(61,42),sill=(65,29),hollow=(71,12.6),shade=(69,46),lock=(61,57.4),cell=(67,62.8),sag=(87,46.6),nook_e=(96.5,51))
size=dict(clearing=(5.4,4.4),west=(5.4,3.6),rim_w=(5.0,4.2),rim_s=(4.2,4.2),low=(6.8,4.0),gate_r=(4.0,2.2),north=(6.6,4.2),rim_n=(4.8,3.4),nook_w=(2.4,2.0),nook_s=(2.6,1.9),nook_n=(2.2,1.9),
          rim_e=(3.8,2.8),sill=(3.8,4.6),hollow=(5.4,4.6),shade=(6.0,3.6),lock=(5.2,3.3),cell=(2.4,1.6),sag=(6.2,4.2),nook_e=(2.6,2.0))
land=np.zeros(X.shape,bool)
for k in at: land|=blob(*at[k],*size[k])
for p,w in [([(20,42.4),(23,42.6)],2.2),([(27,43),(25,37),(24,32)],2.4),([(27,43),(33,41),(40,37)],2.6),([(28.6,45),(28.65,51.4),(31,54)],1.7),([(40,37),(42,41),(45,43.6)],2.6),([(43.2,45),(43.15,51.4),(39,54)],1.7),
            ([(24,32),(25,28)],2.2),([(25,22),(25.5,18)],2.2),([(25.5,18),(34,18.4),(41.6,18.4)],1.7),([(41.65,18.4),(41.65,14)],1.6),([(47.65,14),(47.65,18.4),(48.4,23)],1.7),([(47,11),(52,8.6),(55,5.6)],1.7),([(24,32),(18,32.2),(13.5,30)],1.7),([(35,55),(35,58.6),(31,61.6)],1.8),
            ([(35,55),(43,57),(49.6,57.6)],1.9),([(45,43.6),(50.6,43.6)],2.0),([(47,11.4),(58.6,12.4)],2.0),([(25.9,14.5),(25.6,18)],2.0),
            ([(55.4,43.65),(59,43)],2.0),([(63.5,39),(63.5,42)],2.0),([(63.5,34.6),(63.5,32)],2.0),([(61,42),(65,44),(69,46)],2.4),([(63.4,12.45),(68,12.6)],2.0),([(69.65,14),(69.65,19),(67,23),(65,28)],1.8),([(65,29),(72,28.5)],2.0),([(71,12.6),(79,13.6),(83,13.6)],2.1),([(78.5,14.4),(82,14.4)],2.6),([(79,15.6),(84,15.7)],1.3),
            ([(66.25,47),(66.25,51),(65,54),(62,57)],1.8),([(55,57.65),(59,57.6)],1.9),([(63,57),(70,57),(78,53.6),(84,48)],1.8),([(70,45),(74,40.6),(84.65,40.4)],1.8),([(84.65,40.4),(84.65,45)],1.7),([(90,47),(94,49.5),(96.5,51)],1.7),([(63.4,59),(66,62)],1.9)]: land|=way(p,w,.35)
puzzles=[("boot",4,38),("recall",18,6),("scheduler",72,24)]
for _,x,y in puzzles: land=(land&~box(x-1.3,y-1.3,18.6,11.6))|box(x,y,16,9)
land|=way([(19.5,42.4),(23,42.6)],2.0,0)|way([(25.9,14.6),(25.6,18)],2.0,0)|way([(68,28.5),(72,28.5)],2.0,0)
# les hauteurs : le bord d'une falaise fait face au bas de l'écran, ou à un côté. Les puzzles restent à 0, où l'image et la règle se superposent.
tiers=[{"z":STEP,"edge":[[3550,-400],[3550,1500],[3640,1660],[10800,1660]],"back":[[10800,-400]]},
       {"z":-STEP,"edge":[[-400,4920],[7700,4920],[7700,4230],[10800,4230]],"back":[[10800,7000],[-400,7000]]}]
ramps=[{"box":[4100,1660,130,120],"z":0},{"box":[4700,1660,130,120],"z":0},{"box":[2800,4920,130,120],"z":-STEP},{"box":[4250,4920,130,120],"z":-STEP},{"box":[6900,1660,130,120],"z":0},{"box":[6560,4920,130,120],"z":-STEP},{"box":[8400,4230,130,120],"z":-STEP}]
# les ponts : x, y, largeur, profondeur, hauteur
bridges=[{"box":[2410,2210,180,620],"z":0},{"box":[5000,4280,600,170],"z":0},{"box":[4940,5680,620,170],"z":-STEP},{"box":[5820,1160,660,170],"z":STEP},{"box":[6260,3420,180,520],"z":0}]

# ---------- ce qui est posé ----------
k0,k1,k2=json.load(open(os.path.join(HERE,"knots.json")))
walls=[]; props=[]; lamps=[]; knots=[]
def wall(*p,r=24): walls.append({"r":r,"p":[list(q) for q in p]})
def put(k,name,at,entry,goal,mouths,en,par,files,piece=None):
    ox,oy=at
    for w in k["walls"]: walls.append({"r":w["r"],"p":[[x+ox,y+oy] for x,y in w["p"]]})
    for p in k["props"]: props.append({"kind":p["kind"],"x":p["x"]+ox,"y":p["y"]+oy,"r":p["r"]})
    for l in k["lamps"]: lamps.append({"x":l["x"]+ox,"y":l["y"]+oy,"r":l["r"]})
    z={"name":name,"at":at,"entry":[entry[0]+ox,entry[1]+oy],"goal":[goal[0]+ox,goal[1]+oy],"mouths":[[m[0]+ox,m[1]+oy,m[2]+ox,m[3]+oy] for m in mouths],"en":en,"par":par,"wins":[{"file":f,"x":w["x"]+ox,"y":w["y"]+oy,"w":w["w"],"h":w["h"]} for f,w in zip(files,k["wins"])],"solution":[[i,x+ox,y+oy] for i,x,y in k["sol"]]}
    if piece: z["piece"]=piece
    knots.append(z)
put(k0,"boot",[400,3800],[230,460],[1540,440],[[1600,330,1600,550]],3,1,["notes"])
put(k2,"recall",[1800,600],[790,850],[170,190],[[680,900,900,900]],5,4,["recall","diff","config"],"tail")
put(k1,"scheduler",[7200,2400],[50,450],[1480,450],[[0,340,0,560]],5,4,["scheduler","trace","backup"],"host")
wall([400,4700],[400,3800],[1900,3800],[2000,3900],[2000,4130]); wall([2000,4350],[2000,4700],[400,4700])
wall([2480,1500],[1800,1500],[1800,600],[3400,600],[3400,1400],[3300,1500],[2700,1500])
wall([7200,2740],[7200,2500],[7300,2400],[8800,2400],[8800,3300],[7300,3300],[7200,3200],[7200,2960])
saves=[[630,4260],[2560,4560],[4330,3540],[2800,1800],[5130,1060],[3700,5250],[6420,2560],[7300,1130],[7330,4560],[8280,4640]]
programs=[("idle_0",2870,4170,108),("counter",4560,1000,118),("wait_17",3320,5620,130),("shade_d",7020,4520,130),("zombie_9",8740,4770,104),("lock_4",6480,6045,122)]
for n,x,y,r in programs: props.append({"kind":"tree","x":x,"y":y,"r":r,"name":n})
lamps+=[{"x":2300,"y":3290,"r":235},{"x":3790,"y":5560,"r":225},{"x":4960,"y":2260,"r":200},{"x":5120,"y":1290,"r":190}]
lamps+=[{"x":6640,"y":4520,"r":185},{"x":9080,"y":4560,"r":205},{"x":6260,"y":5560,"r":165},{"x":7080,"y":1040,"r":190},{"x":6430,"y":2960,"r":185}]
breakers=[{"at":[2020,3120],"lamp":len(lamps)-9}]
traces=[{"id":"todo","at":[1290,2990]},{"id":"mode1","at":[3180,6230]},{"id":"card","at":[5560,520]},{"id":"chat","at":[6770,6290]}]      # chacune au fond d'un cul-de-sac
links=[{"a":[2990,6130],"b":[5400,640]},{"a":[1410,2950],"b":[9700,5110]}]
patrols=[{"p":[[2160,3330],[2560,3360],[2700,3080],[2280,3010]],"loop":1},{"p":[[3780,3560],[3900,3880],[4300,4120],[4560,4560]],"carry":"session"},{"p":[[4320,1240],[4900,1200],[5250,1230]]},{"p":[[3060,5320],[3560,5330],[3980,5400],[4500,5700]]},
 {"p":[[5950,4250],[6350,4250],[6800,4760],[7230,4760]]},{"p":[[6660,3150],[6660,2600],[6960,1960]]},{"p":[[6500,1290],[7150,1420],[7800,1370]]},{"p":[[5800,5760],[6250,5840],[7000,5700],[7780,5380]]},{"p":[[8420,4480],[8850,4480],[8960,4920],[8500,4940]],"loop":1}]
wins=[{"file":"ticket","x":2350,"y":4060,"w":290,"h":170},{"file":"photo","x":2390,"y":3030,"w":250,"h":220},{"file":"brochure","x":3800,"y":3840,"w":290,"h":170},{"file":"log","x":3560,"y":5290,"w":250,"h":190},
 {"file":"whoever","x":4800,"y":880,"w":290,"h":170},{"file":"memo","x":2230,"y":1660,"w":300,"h":190},{"file":"core","x":4720,"y":2390,"w":290,"h":150},{"file":"config2","x":4330,"y":4080,"w":290,"h":150},
 {"file":"night","x":7000,"y":4700,"w":290,"h":170},{"file":"birthday","x":6540,"y":2700,"w":290,"h":170},{"file":"support","x":7250,"y":1330,"w":290,"h":170},{"file":"uptime","x":5880,"y":5830,"w":270,"h":170}]
nodes=[[2700,4350],[2400,3200],[2600,1800],[4700,1200],[4900,2350],[4000,3700],[3500,5450],[4450,4400],[6100,4250],[6900,4650],[6550,2950],[7100,1350],[6150,5750],[8600,4650]]
roads=[[0,1],[1,2],[2,3],[3,4],[4,5],[5,0],[0,6],[6,7],[7,5],[7,8],[8,9],[8,10],[10,11],[11,3],[9,12],[12,6],[9,13],[12,13]]
exit_=[8200,1275,82,170]                 # la porte du Gatekeeper. Derrière elle, son colisée, vu du dehors
ring=[8960,1140,600]                     # x, y, rayon : rien n'y pousse

# ---------- la place qui reste ----------
def seg(px,py,a,b):
    vx,vy=b[0]-a[0],b[1]-a[1]; n=vx*vx+vy*vy; u=0 if n==0 else max(0,min(1,((px-a[0])*vx+(py-a[1])*vy)/n)); return math.hypot(px-a[0]-vx*u,py-a[1]-vy*u)
def away(x,y,b): return math.hypot(max(b[0]-x,x-b[0]-b[2],0),max(b[1]-y,y-b[1]-b[3],0))
def distance(mask):                      # à la case vraie la plus proche, en unités
    d=np.where(mask,0,1e6)
    for _ in range(90):
        p=np.pad(d,1,constant_values=1e6); e=np.minimum.reduce([p[:-2,1:-1],p[2:,1:-1],p[1:-1,:-2],p[1:-1,2:]])+G; f=np.minimum.reduce([p[:-2,:-2],p[2:,2:],p[2:,:-2],p[:-2,2:]])+G*1.414; q=np.minimum(d,np.minimum(e,f))
        if (q==d).all(): break
        d=q
    return d
over=np.zeros(X.shape,bool)              # ce qui se traverse d'un pont
for b in bridges:
    x,y,w,h=[v/100 for v in b["box"]]; over|=box(x,y,w,h)
land&=~hole; walk=land|over; dl=distance(walk); dw=distance(~walk); dh=distance(hole)
def look(d,x,y): return d[int(min(max(y//G+M,0),d.shape[0]-1)),int(min(max(x//G+M,0),d.shape[1]-1))]
def inknot(x,y,r): return any(away(x,y,[*k["at"],1600,900])<r for k in knots)
def inring(x,y,r): return math.hypot(x-ring[0],y-ring[1])<ring[2]+r or math.hypot(x-8240,y-1480)<300+r      # et la porte se voit de loin
def edges(): return [(a,b) for t in tiers for a,b in zip(t["edge"],t["edge"][1:])]
def ok(x,y,r):
    if inknot(x,y,r+34) or inring(x,y,r) or look(dw,x,y)<20 or look(dh,x,y)<r+90: return False
    if any(math.hypot(x-p["x"],y-p["y"])<r+p["r"]+80 for p in props) or any(seg(x,y,a,b)<r+30 for a,b in edges()) or any(away(x,y,q["box"])<r+70 for q in ramps+bridges): return False
    if any(math.hypot(x-s[0],y-s[1])<r+90 for s in saves+[t["at"] for t in traces]+[b["at"] for b in breakers]+[q for l in links for q in (l["a"],l["b"])]) or any(math.hypot(x-l["x"],y-l["y"])<r+100 for l in lamps): return False
    if any(seg(x,y,a,b)<r+58 for q in patrols for a,b in zip(q["p"],q["p"][1:]+(q["p"][:1] if q.get("loop") else []))) or any(away(x,y,[w["x"],w["y"],w["w"],w["h"]])<r+30 for w in wins): return False
    return True

n0=len(props); props+=WEST["props"]
# ---------- les sentiers, avant les arbres : chaque lieu rejoint le réseau par le plus court chemin ----------
def spare(i,j):
    x,y=(i+.5)*30,(j+.5)*30; m=min(look(dw,x,y),*(math.hypot(x-p["x"],y-p["y"])-p["r"] for p in props))
    if inknot(x,y,0): return -1
    if not any(away(x,y,[q["box"][0]+25,q["box"][1]-60,q["box"][2]-50,q["box"][3]+120])==0 for q in ramps): m=min([m]+[seg(x,y,a,b)-20 for a,b in edges()])
    return m
gw,gh=W//30,H//30; room=[[spare(i,j) for i in range(gw)] for j in range(gh)]
def cell(p):
    i,j=int(p[0]//30),int(p[1]//30); return min(((a,b) for a in range(max(0,i-6),min(gw,i+7)) for b in range(max(0,j-6),min(gh,j+7)) if room[b][a]>12),key=lambda c:(c[0]-i)**2+(c[1]-j)**2)
goals=saves[6:]+[links[1]["b"],[6625,5090],[6625,4870],[6965,1830],[6965,1610],[8465,4400],[8465,4180],[6350,3380],[6350,3980],[5650,4365],[5610,5765],[6430,1245],[7130,2850],[8130,1360]]
trails=WEST["trails"][:]; net={cell(p) for t in trails for p in t[::4]}; left={cell(g) for g in goals}-net
while left:
    dist={c:0 for c in net}; back={}; heap=[(0,c) for c in net]; hit=None
    while heap:
        q,c=heapq.heappop(heap)
        if q>dist[c]: continue
        if c in left: hit=c; break
        for a in (-1,0,1):
            for b in (-1,0,1):
                n=(c[0]+a,c[1]+b)
                if n==c or not(0<=n[0]<gw and 0<=n[1]<gh) or room[n[1]][n[0]]<12: continue
                e=q+math.hypot(a,b)*(1+max(0,70-room[n[1]][n[0]])/18)
                if e<dist.get(n,1e9): dist[n]=e; back[n]=c; heapq.heappush(heap,(e,n))
    if hit is None: print("hors d'atteinte :",[(a*30,b*30) for a,b in left]); break
    left.discard(hit); line=[hit]
    while line[-1] in back: line.append(back[line[-1]])
    net|=set(line); p=[(a*30+15,b*30+15) for a,b in line]
    for _ in range(3): p=[p[0]]+[tuple((p[i-1][k]+2*p[i][k]+p[i+1][k])/4 for k in (0,1)) for i in range(1,len(p)-1)]+[p[-1]]
    p=p[::3]+([p[-1]] if (len(p)-1)%3 else [])
    if len(p)>1: trails.append([[round(a),round(b)] for a,b in p])
def route(a,b):
    a,b=cell(a),cell(b); dist={a:0}; back={}; heap=[(0,a)]
    while heap:
        q,c=heapq.heappop(heap)
        if c==b: break
        if q>dist[c]: continue
        for i in (-1,0,1):
            for j in (-1,0,1):
                n=(c[0]+i,c[1]+j)
                if n==c or not(0<=n[0]<gw and 0<=n[1]<gh) or room[n[1]][n[0]]<12: continue
                e=q+math.hypot(i,j)*(1+max(0,70-room[n[1]][n[0]])/18)
                if e<dist.get(n,1e9): dist[n]=e; back[n]=c; heapq.heappush(heap,(e,n))
    line=[b]
    while line[-1]!=a: line.append(back[line[-1]])
    p=[(i*30+15,j*30+15) for i,j in line]
    for _ in range(3): p=[p[0]]+[tuple((p[i-1][k]+2*p[i][k]+p[i+1][k])/4 for k in (0,1)) for i in range(1,len(p)-1)]+[p[-1]]
    trails.append([[round(x),round(y)] for x,y in p[::3]+[p[-1]]])
for a,b in [([6350,4000],[7330,4560]),([7330,4560],[8465,4180]),([5700,5765],[8280,4640]),([6625,5090],[6000,5765])]: route(a,b)      # les boucles
off=lambda x,y,r: all(seg(x,y,a,b)>r+44 for t in trails for a,b in zip(t,t[1:]))

# ---------- les arbres où l'on s'abrite, puis la forêt épaisse tout autour ----------
for r0,n in [(120,7),(100,12),(84,16),(58,18),(46,22)]:
    done=0
    for t in range(6000):
        if done>=n: break
        r=r0+random.randint(-5,5); x,y=random.randint(SEAM,W),random.randint(0,H)
        if ok(x,y,r) and off(x,y,r): props.append({"kind":"tree" if r>80 else random.choice(["cap","coil"]),"x":x,"y":y,"r":r}); done+=1
cells=collections.defaultdict(list)      # x, y, rayon du pied. Personne n'y va : ils n'ont pas de règle, seulement une image
def clear(x,y,r,d): return d>=r+16 and look(dh,x,y)>=r*.7+10 and not inknot(x,y,r+60) and not inring(x,y,r+20) and not any(seg(x,y,a,b)<r+12 for a,b in edges()) and not any(away(x,y,q["box"])<r+30 for q in ramps+bridges)
woods=[t for t in WEST["woods"] if t[0]<6100 and clear(*t,look(dl,*t[:2]))]
for x,y,r in woods: cells[x//250,y//250].append((x,y,r))
for r0,n in [(70,30000),(44,30000),(26,30000)]:
    for t in range(n):
        x,y=random.randint(SEAM,W+250),random.randint(-250,H+350); r=r0*random.uniform(.8,1.2); d=look(dl,x,y)
        if d>1300 or not clear(x,y,r,d): continue
        k=(x//250,y//250); gap=2.3 if d<260 else 2.9
        if any(math.hypot(x-a,y-b)<(r+c)*gap*.5+40 for i in (-1,0,1) for j in (-1,0,1) for a,b,c in cells[k[0]+i,k[1]+j]): continue
        cells[k].append((x,y,r)); woods.append([x,y,round(r)])

# ---------- les lampes libres ----------
# Les arbres viennent d'être tirés autour des anciennes places : les changer plus haut déplacerait toute la forêt.
# Règle : une lampe se pose là où le chemin se resserre, devant quelque chose à gagner, et on n'en fait pas le tour (test « finds »).
FREE=10
lamps[FREE:]=[{"x":1930,"y":3350,"r":180},    # la cachette de l'ouest : la photo, ou le fusible
 {"x":3570,"y":5620,"r":240},                 # celle du sud
 {"x":4940,"y":840,"r":240},                  # celle du nord
 {"x":7490,"y":3980,"r":180},                 # le raccourci vers l'est
 {"x":9400,"y":4950,"r":210},                 # la cachette de l'est : le fusible
 {"x":6700,"y":2940,"r":180}]                 # l'entrée de SCHEDULER
breakers=[{"at":[2020,3120],"lamp":FREE},{"at":[1420,3060],"lamp":FREE},      # un de chaque côté : on ne reste pas enfermé
 {"at":[9240,4730],"lamp":FREE+4},{"at":[9640,5060],"lamp":FREE+4},
 {"at":[3840,5480],"lamp":FREE+1},{"at":[3240,5960],"lamp":FREE+1}]
# Une fenêtre se pose près d'une lampe à couvrir ou sur le chemin d'une ronde : ailleurs elle ne cache rien.
for w in wins:
    w["x"],w["y"]={"uptime":(8900,4640),"birthday":(6360,2660),"memo":(4310,1205),"core":(5955,4175),"whoever":(4775,1080)}.get(w["file"],(w["x"],w["y"]))

# ---------- le contour du trou ----------
def outline(m):
    e={}; h,w=m.shape
    for j in range(h):
        for i in range(w):
            if not m[j,i]: continue
            if j==0 or not m[j-1,i]: e.setdefault((i,j),[]).append((i+1,j))
            if i==w-1 or not m[j,i+1]: e.setdefault((i+1,j),[]).append((i+1,j+1))
            if j==h-1 or not m[j+1,i]: e.setdefault((i+1,j+1),[]).append((i,j+1))
            if i==0 or not m[j,i-1]: e.setdefault((i,j+1),[]).append((i,j))
    out=[]
    while e:
        a=next(iter(e)); p=[a]
        while True:
            b=e[p[-1]].pop()
            if not e[p[-1]]: del e[p[-1]]
            if b==a: break
            p.append(b)
        p=[((x-M)*G,(y-M)*G) for x,y in p]
        for _ in range(3): p=[tuple((p[i-1][k]+2*p[i][k]+p[(i+1)%len(p)][k])/4 for k in (0,1)) for i in range(len(p))]
        if len(p)>40: out.append([[round(x),round(y)] for x,y in p[::3]])
    return out
holes=outline(hole)
rows=[]                                  # où l'on marche : par rangée de 20, début et fin de chaque bande
for j in range(NY):
    r=land[j+M,M:M+NX]|over[j+M,M:M+NX]; c=np.flatnonzero(np.diff(np.concatenate([[0],r.astype(int),[0]]))); rows.append([int(v) for v in c])
# la cime : des feuillages (x, y, rayon, rayon du vide au milieu), des câbles de l'un à l'autre, des cordes (1 : roulée, elle ne s'ouvre que d'en haut).
# À part de saves et de traces : y ajouter quelque chose ne déplace aucun arbre.
sky={"decks":[[4300,950,240,0],[2480,1700,190,0],[7660,1480,230,0],[5100,3300,460,300],[3080,3880,220,0],[8700,1850,180,0],
  [4600,1850,95,0],[4900,2380,90,0],[3500,1660,90,0],[3740,1290,95,0],[4080,3500,90,0],[3580,3650,90,0],[5960,2930,90,0],[6430,2500,95,0],[6930,2080,90,0],[8090,1820,90,0]],
 "lines":[[[4300,950],[4600,1850],[4900,2380],[5010,2920]],[[4300,950],[3740,1290],[3500,1660],[2980,1760],[2480,1700]],[[4730,3380],[4080,3500],[3580,3650],[3080,3880]],[[5430,3120],[5960,2930],[6430,2500],[6930,2080],[7660,1480]],[[7660,1480],[8090,1820],[8700,1850]]],
 "ropes":[[4360,1080,0],[2550,1570,0],[7760,1400,0],[3150,4050,1]],"traces":[{"id":"view","at":[8760,1800]}]}
# sous les ponts : une corniche (une ligne, des niches x, y, rayon), des échelles (prise sur le pont, arrivée dessous), des soudeurs
# (d'où, vers où va l'ombre de leur fenêtre, de quel côté est leur lampe, 1 : elle fait halte à mi-chemin, demi-largeur de l'ombre).
under={"lines":[[[5235,4500],[5215,4600],[5095,4900],[5060,4965],[5050,5035],[5200,5430],[5215,5540]]],
 "niches":[[5232,4530,76],[5062,4965,80],[5212,5495,74]],"ropes":[[5230,4410,5235,4482],[5215,5710,5215,5543]],
 "welds":[[5210,4606,5100,4890,-150,1,70],[5058,5042,5127,5236,-150,0,56],[5200,5424,5127,5236,150,0,56]],"traces":[{"id":"weld","at":[5022,4975]}]}
d={"size":[W,H],"pieces":2,"walls":walls,"props":props,"lamps":lamps,"wins":wins,"knots":knots,"saves":saves,"traces":traces,"links":links,"breakers":breakers,"patrols":patrols,"rooms":[{"box":[6500,6120,420,330],"by":"lock_4"}],"exit":exit_,"eye":{"nodes":nodes,"roads":roads},
 "tiers":tiers,"ramps":ramps,"bridges":bridges,"init":[5100,3300],"post":[8060,1360],"ring":ring,"holes":holes,"land":rows,"trails":trails,"woods":woods,"sky":sky,"under":under,
 "threshold":{"thorns":[2014,4130,2014,4350],"lamp":[2270,4236],"back":[2072,4250],"scout":[2500,4360]}}      # la sortie de la clairière, voir game/threshold.gd
out="{\n"+",\n".join('"%s":%s'%(k,("[\n"+",\n".join(json.dumps(e,separators=(",",":")) for e in v)+"\n]") if isinstance(v,list) and v and isinstance(v[0],dict) else json.dumps(v,separators=(",",":"))) for k,v in d.items())+"\n}\n"
open(os.path.join(GAME,"threads.json"),"w",newline="\n").write(out)
print(len(props)-n0,"abris,",len(woods),"arbres autour,",len(trails),"sentiers,",[len(q) for q in holes],"points de bord ;",round(float(walk[M:-M,M:-M].sum())*G*G/1.44e6,1),"écrans où marcher ;",len(out)//1024,"ko")
# contrôle : tout ce qui est posé est sur du sol, et tout se rejoint à pied sans le dossier
for n,q in [("arrêt",s) for s in saves]+[("trace",t["at"]) for t in traces]+[("dossier",q) for l in links for q in (l["a"],l["b"])]+[("patrouille",q) for p in patrols for q in p["p"]]+[("lampe",[l["x"],l["y"]]) for l in lamps]+[("programme",[x,y]) for _,x,y,_ in programs]+[("carrefour",q) for q in nodes]+[("fusible",b["at"]) for b in breakers]:
    if look(dw,*q)<40: print("mal posé :",n,q,look(dw,*q))
