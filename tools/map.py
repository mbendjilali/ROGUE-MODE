# Construit game/threads.json, la carte de Thread Forest : python tools/map.py [graine]
# Les puzzles (« noeuds ») viennent de tools/knots.json, trouves par « node tools/knots.js gen ». Le reste est pose ici :
# clotures, racines, points d'arret, fenetres, chemins de l'oeil et des patrouilles, programmes, traces, dossiers relies, fusibles,
# puis des composants au hasard la ou il y a la place.
# Enfin la vie de la foret (swarm.gd) : ateliers et pistes, calcules apres tout le reste pour n'en rien deplacer.
# Ensuite : node tools/knots.js verifie les puzzles dans la carte, et le test « world » les joue a la souris.
import json, random, math, sys, re, os, heapq
HERE=os.path.dirname(os.path.abspath(__file__)); GAME=os.path.join(HERE,"..","game")
random.seed(int(sys.argv[1]) if len(sys.argv)>1 else 4)
k0,k1,k2=json.load(open(os.path.join(HERE,"knots.json")))
walls=[]; props=[]; lamps=[]; knots=[]
def wall(*p,r=24): walls.append({"r":r,"p":[list(q) for q in p]})
def put(k,name,at,entry,goal,mouths,en,par,files,piece=None):
    ox,oy=at
    for w in k["walls"]: walls.append({"r":w["r"],"p":[[x+ox,y+oy] for x,y in w["p"]]})
    for p in k["props"]: props.append({"kind":p["kind"],"x":p["x"]+ox,"y":p["y"]+oy,"r":p["r"]})
    for l in k["lamps"]: lamps.append({"x":l["x"]+ox,"y":l["y"]+oy,"r":l["r"]})
    z={"name":name,"at":at,"entry":[entry[0]+ox,entry[1]+oy],"goal":[goal[0]+ox,goal[1]+oy],"mouths":mouths,"en":en,"par":par,"wins":[{"file":f,"x":w["x"]+ox,"y":w["y"]+oy,"w":w["w"],"h":w["h"]} for f,w in zip(files,k["wins"])],"solution":[[i,x+ox,y+oy] for i,x,y in k["sol"]]}
    if piece: z["piece"]=piece
    knots.append(z)
put(k0,"boot",[0,1800],[230,460],[1540,440],[[1600,2130,1600,2350]],3,1,["notes"])
put(k1,"scheduler",[3200,900],[50,450],[1480,450],[[3200,1240,3200,1460]],5,4,["scheduler","trace","backup"],"host")
put(k2,"recall",[0,0],[790,850],[170,190],[[680,900,900,900]],5,4,["recall","diff","config"],"tail")
# clotures des noeuds
wall([0,1800],[1500,1800],[1600,1900],[1600,2130]); wall([1600,2350],[1600,2700])
wall([3200,1240],[3200,1000],[3300,900],[4800,900]); wall([3200,1460],[3200,1700],[3300,1800],[4800,1800])
wall([0,900],[680,900]); wall([900,900],[1500,900],[1600,800],[1600,0])
# racines, dans le terrain ouvert
roots=[[(1560,1240),(1560,1430),(1680,1550),(1960,1550)],[(2060,560),(2060,820),(2200,960),(2520,960)],[(2420,1720),(2640,1940),(2640,2260)],[(3480,300),(3660,480),(4020,480)],
 [(3600,2140),(3900,2140),(4040,2280),(4800,2280)],[(4340,2280),(4340,2385)],[(4340,2665),(4340,2700)],[(620,1330),(900,1330),(1010,1440)],[(2820,200),(2820,480),(2960,620),(2960,780)],
 [(1600,330),(1960,330),(1960,0)]]
for q in roots: wall(*q,r=21)
saves=[[230,2260],[1790,2240],[2980,1350],[790,1040],[3330,170],[3040,2560]]
exit_=[4700,300,100,170]
# programmes : des arbres qui ont un nom (Texts.PROGRAMS). Le joueur peut les arreter.
programs=[("idle_0",1995,2385,108),("counter",1190,1530,112),("wait_17",3080,890,142),("zombie_9",3860,1985,104),("shade_d",4330,250,134),("lock_4",4340,2525,122)]
for n,x,y,r in programs: props.append({"kind":"tree","x":x,"y":y,"r":r,"name":n})
# pieces fermees : on n'y entre que par un dossier, ou en arretant ce programme
rooms=[{"box":[1600,0,360,330],"by":""},{"box":[4340,2280,460,420],"by":"lock_4"}]
lamps+=[{"x":2080,"y":1880,"r":225},{"x":165,"y":1575,"r":240}]                   # deux ilots de lumiere dans le terrain ouvert
breakers=[{"at":[720,1500],"lamp":len(lamps)-1}]
traces=[{"id":"mode1","at":[2165,1795]},{"id":"todo","at":[105,1670]},{"id":"chat","at":[4640,2480]},{"id":"card","at":[1865,130]}]      # la cinquieme est portee par une patrouille
links=[{"a":[110,1010],"b":[3480,2620]},{"a":[3570,100],"b":[1715,235]}]
patrols=[{"p":[[2180,1120],[2700,1090],[2760,1450],[2480,1580],[2170,1500]],"loop":1},{"p":[[1440,1060],[1010,1060],[1010,1240],[760,1240]]},
 {"p":[[3560,720],[4080,700],[4130,400],[4570,420]],"carry":"session"},{"p":[[2900,2420],[3420,2430],[4120,2420]]}]
wins=[{"file":"ticket","x":1700,"y":1880,"w":290,"h":170},{"file":"log","x":2430,"y":1200,"w":250,"h":190},{"file":"photo","x":1130,"y":1180,"w":250,"h":220},{"file":"brochure","x":2280,"y":300,"w":290,"h":170},
 {"file":"whoever","x":380,"y":1100,"w":290,"h":170},{"file":"core","x":3820,"y":150,"w":290,"h":150},{"file":"memo","x":3560,"y":2460,"w":300,"h":190},{"file":"config2","x":3120,"y":2230,"w":290,"h":150}]
glades=[[1690,1650,2360,2055]]       # rien au hasard ici : la fenetre "ticket" doit pouvoir glisser jusqu'a la premiere trace
nodes=[[2300,2350],[2330,1420],[900,1560],[2660,560],[3950,300],[4050,2470],[1480,1180]]
roads=[[0,1],[1,2],[1,3],[3,4],[0,5],[2,6],[6,1]]
def seg(px,py,a,b):
    vx,vy=b[0]-a[0],b[1]-a[1]; n=vx*vx+vy*vy; u=0 if n==0 else max(0,min(1,((px-a[0])*vx+(py-a[1])*vy)/n)); return math.hypot(px-a[0]-vx*u,py-a[1]-vy*u)
def inknot(x,y,r): return any(x>k["at"][0]-r and x<k["at"][0]+1600+r and y>k["at"][1]-r and y<k["at"][1]+900+r for k in knots)
signs=[(t,int(a),int(b),int(c)) for t,a,b,c in re.findall(r'\["([^"]+)", (\d+), (\d+), (\d+)\]',open(os.path.join(GAME,"texts.gd"),encoding="utf8").read().split("const SIGNS")[1])]
def ok(x,y,r):
    if any(math.hypot(max(a-x,x-a-len(t)*c*1.25,0),max(b-c*1.8-y,y-b,0))<r+16 for t,a,b,c in signs): return False
    if x<r+30 or y<r+66 or x>4800-r-30 or y>2700-r-30 or inknot(x,y,r+34): return False
    if any(math.hypot(x-p["x"],y-p["y"])<r+p["r"]+74 for p in props): return False
    if any(seg(x,y,w["p"][i],w["p"][i+1])<r+w["r"]+66 for w in walls for i in range(len(w["p"])-1)): return False
    if any(math.hypot(x-s[0],y-s[1])<r+90 for s in saves+[t["at"] for t in traces]+[b["at"] for b in breakers]+[q for l in links for q in (l["a"],l["b"])]): return False
    if any(math.hypot(x-l["x"],y-l["y"])<r+l["r"]+20 for l in lamps): return False
    if any(seg(x,y,a,b)<r+58 for q in patrols for a,b in zip(q["p"],q["p"][1:]+(q["p"][:1] if q.get("loop") else []))): return False
    if any(math.hypot(max(w["x"]-x,x-w["x"]-w["w"],0),max(w["y"]-y,y-w["y"]-w["h"],0))<r+30 for w in wins): return False
    if any(math.hypot(max(a-x,x-c,0),max(b-y,y-e,0))<r+12 for a,b,c,e in glades): return False
    for k in knots:
        for m in k["mouths"]:
            if seg(x,y,m[:2],m[2:])<r+130: return False
    return math.hypot(max(exit_[0]-x,0),max(exit_[1]-y,y-exit_[1]-exit_[3],0))>r+140
arena=[4090,430,4560,860]                # devant la sortie : de la place devant la porte, enleve apres coup pour ne pas deplacer le reste
n0=len(props)
for r0,n in [(150,3),(130,8),(110,10),(90,12),(66,10),(54,10),(46,10)]:
    done=0
    for t in range(4000):
        if done>=n: break
        r=r0+random.randint(-6,6); x,y=random.randint(0,4800),random.randint(0,2700)
        if ok(x,y,r): props.append({"kind":"tree" if r>80 else random.choice(["cap","coil","cap"]),"x":x,"y":y,"r":r}); done+=1
props=[p for i,p in enumerate(props) if i<n0 or math.hypot(max(arena[0]-p["x"],p["x"]-arena[2],0),max(arena[1]-p["y"],p["y"]-arena[3],0))>p["r"]]
d={"size":[4800,2700],"walls":walls,"props":props,"lamps":lamps,"wins":wins,"knots":knots,"saves":saves,"traces":traces,"links":links,"breakers":breakers,"patrols":patrols,"rooms":rooms,"exit":exit_,"eye":{"nodes":nodes,"roads":roads}}
# --- la vie de la foret. by : le programme qui fait travailler cette piste ; l'arreter l'arrete aussi.
# trieuses : x, y, largeur, hauteur
sorters=[[1650,2400,196,100],[2130,1530,280,100],[3630,560,280,100]]
def clear(x,y,r):                        # loin de tout obstacle ?
    if x<r+14 or y<r+40 or x>4786-r or y>2686-r: return False
    if any(math.hypot(x-p["x"],y-p["y"])<r+p["r"] for p in props): return False
    return not any(seg(x,y,w["p"][i],w["p"][i+1])<r+w["r"] for w in walls for i in range(len(w["p"])-1))
lanes=[]
# autour de chaque programme, une ronde ; la ou elle ne passe pas, un arc parcouru dans les deux sens
for name,x,y,r in programs:
    ring=[(round(x+(r+24)*math.cos(a*math.tau/48)),round(y+(r+24)*math.sin(a*math.tau/48))) for a in range(48)]
    free=[clear(*q,9) for q in ring]
    if all(free): lanes.append({"by":name,"loop":1,"p":ring}); continue
    best=[]
    for i in range(48):
        run=[]
        while len(run)<48 and free[(i+len(run))%48]: run.append(ring[(i+len(run))%48])
        if len(run)>len(best): best=run
    lanes.append({"by":name,"p":best[1:-1]})
G=30; W,H=4800//G,2700//G
def shut_(i,j):
    x,y=i*G+15,j*G+15
    if not clear(x,y,24): return True
    if any(math.hypot(x-q[0],y-q[1])<70 for q in saves+[t["at"] for t in traces]+[q for l in links for q in (l["a"],l["b"])]+[b["at"] for b in breakers]): return True
    if any(b[0]-20<x<b[0]+b[2]+20 and b[1]-20<y<b[1]+b[3]+20 for b in [q["box"] for q in rooms]): return True
    if any(s[0]-26<x<s[0]+s[2]+26 and s[1]-26<y<s[1]+s[3]+34 for s in sorters): return True
    return any(k["name"]!="boot" and k["at"][0]-30<x<k["at"][0]+1630 and k["at"][1]-30<y<k["at"][1]+930 for k in knots)
closed=[[shut_(i,j) for j in range(H)] for i in range(W)]
cost=[[1+2*any(math.hypot(i*G+15-l["x"],j*G+15-l["y"])<l["r"]+20 for l in lamps[-2:])+1.2*any(math.hypot(i*G+15-x,j*G+15-y)<r+44 for n,x,y,r in programs) for j in range(H)] for i in range(W)]
WAYS=[(1,0),(1,1),(0,1),(-1,1),(-1,0),(-1,-1),(0,-1),(1,-1)]
def lane(by,a,b):                        # une piste : droite, coudee a 45 degres, comme les autres pistes du circuit
    s,e=[min(((i,j) for i in range(W) for j in range(H) if not closed[i][j]),key=lambda c:math.hypot(c[0]*G+15-q[0],c[1]*G+15-q[1])) for q in (a,b)]
    best={}; came={}; todo=[(0,s[0],s[1],-1)]; best[(s[0],s[1],-1)]=0; end=None
    while todo:
        c,i,j,d=heapq.heappop(todo)
        if c>best[(i,j,d)]: continue
        if (i,j)==e: end=(i,j,d); break
        for n,(u,v) in enumerate(WAYS):
            t=0 if d<0 else min((n-d)%8,(d-n)%8)
            if t>1: continue
            x,y=i+u,j+v
            if not(0<=x<W and 0<=y<H) or closed[x][y] or u and v and (closed[i+u][j] or closed[i][j+v]): continue
            k=c+math.hypot(u,v)*cost[x][y]+t*2.2
            if k<best.get((x,y,n),1e9): best[(x,y,n)]=k; came[(x,y,n)]=(i,j,d); heapq.heappush(todo,(k,x,y,n))
    assert end,(by,"aucun passage")
    q=[end]
    while q[-1] in came: q.append(came[q[-1]])
    q=[(i*G+15,j*G+15) for i,j,d in q[::-1]]
    p=[q[0]]+[q[i] for i in range(1,len(q)-1) if (q[i][0]-q[i-1][0],q[i][1]-q[i-1][1])!=(q[i+1][0]-q[i][0],q[i+1][1]-q[i][1])]+[q[-1]]
    for i,j in [(int(x//G),int(y//G)) for x,y in q]:      # la suivante evite de se poser dessus
        for u in (-1,0,1):
            for v in (-1,0,1):
                if 0<=i+u<W and 0<=j+v<H: cost[i+u][j+v]+=1.5
    lanes.append({"by":by,"p":p})
for by,a,b in [("",(90,2440),(1605,2310)),("",(1905,2500),(2090,1605)),("counter",(1350,1600),(2090,1545)),("counter",(1040,1650),(300,1350)),("wait_17",(2900,960),(2460,1590)),("wait_17",(3210,740),(3585,645)),
  ("shade_d",(4180,330),(3960,585)),("zombie_9",(3700,2050),(2150,2480)),("lock_4",(4190,2480),(3300,2350)),("",(2460,1530),(2120,250)),("",(1700,2250),(1690,420)),("",(3940,640),(4480,830)),("",(3990,1880),(4480,2210)),("",(3560,560),(3010,330)),("",(2960,2560),(2560,1560))]: lane(by,a,b)
d["lanes"]=lanes; d["sorters"]=sorters
s=json.dumps(d); 
out="{\n"+",\n".join('"%s":%s'%(k,("[\n"+",\n".join(json.dumps(e,separators=(",",":")) for e in v)+"\n]") if isinstance(v,list) and v and isinstance(v[0],dict) else json.dumps(v,separators=(",",":"))) for k,v in d.items())+"\n}\n"
open(os.path.join(GAME,"threads.json"),"w",newline="\n").write(out)
print(len(props)-n0,"composants dans le terrain ouvert,",len(props),"en tout")
# densite : combien de composants au plus dans l'ecran agrandi de 350
print("au plus",max(sum(1 for p in props if cx-350-p["r"]<p["x"]<cx+1950+p["r"] and cy-350-p["r"]<p["y"]<cy+1250+p["r"]) for cx in range(0,3201,200) for cy in range(0,1801,150)),"composants a envoyer")
