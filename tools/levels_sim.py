"""Design model of machine levels (docs/POZIOMY.md). Not used by the game yet.

  python tools/levels_sim.py    proposed purchase and level prices, then six kinds of buyers
Columns: minutes / buying moments in 10 min / purchases in 10 min / longest wait for a purchase s / share of time with 3+ options.
"""
import json, math, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
with open(os.path.join(ROOT, "src", "shared", "Purchases.json"), encoding="utf-8") as f:
    D = json.load(f)
# Target wait (s) before each of the 24 purchases for an active player.
W=[5,10,12,15,20,25,25,35,40,45,55,60,75,80,95,100,110,120,125,130,140,145,150,160]

def marks(L, M):
    return sum(L >= m for m in M)

def nice(x):
    if x<1:return max(1,round(x))
    if x<100:return int(round(x))
    u=10**(int(math.log10(x))-1);return int(round(x/u)*u)
class Base:
    def __init__(s,I,c,boost,start=0):
        s.I,s.c,s.b=I,c,boost;s.n=start;s.L=[1]*len(I)
    def gain(s,i,L):
        st=s.c["step"] if s.I[i]["kind"]=="machine" else s.c["gate"]
        if s.I[i]["kind"]=="machine":return (1+st*(L-1))*2**marks(L,s.c["marks"])
        return st*(L-1)*2**marks(L,s.c["marks"])
    def rate(s):
        b=0;m=1;pool=0
        for i in range(s.n):
            p=s.I[i]
            if p["kind"]=="machine":b+=p["value"]*s.gain(i,s.L[i])
            else:m*=p["value"];pool+=s.gain(i,s.L[i])
        return b*m*(1+pool)*s.b
    def cost(s,i):return math.ceil(s.I[i]["level"]*s.c["growth"][s.I[i]["kind"]]**(s.L[i]-1))
def show(s,ev,t,opt,verbose=True):
    pads=[e for e in ev if e[1]=="P"]
    if verbose:
        pr=0
        for e in pads:
            n=sum(1 for x in ev if pr<=x[0]<e[0] and x[1]=="L");pr=e[0]
            p=s.I[e[2]];print("%2d %-18s %6.1f min wait %4.0f price %.3g level %.3g rate %.3g lv %d"%(e[2]+1,p["id"],e[0]/60,e[3],p["price"],p["level"],e[4],n))
        print("L",s.L)
    A=sorted({(e[0]) for e in ev});g=max(b-a for a,b in zip(A,A[1:]))
    return dict(min=round(t/60,1),ten=sum(e[0]<=600 for e in ev),act10=sum(a<=600 for a in A),pads10=sum(e[0]<=600 for e in pads),padgap=max(e[3] for e in pads),gap=g,opt3=round(sum(o>=3 for o in opt)/max(1,len(opt)),2),total=len(ev))
W=[5,10,12,15,20,25,25,35,40,45,55,60,75,80,95,100,110,120,125,130,140,145,150,160]
class S(Base):
    def cap(s,i):return max(s.c["per"],min(100,s.c["per"]*(s.n-i)))
def opts(s,coins,c):
    r=s.rate();out=[]
    for i in range(s.n):
        L=s.L[i]
        if L>=s.cap(i):continue
        k=s.cost(i);s.L[i]+=1;d=s.rate()-r;p=k/d
        nm=[m for m in c["marks"] if m>L]
        if nm and nm[0]-L<=6 and nm[0]<=s.cap(i):
            s.L[i]=L;K=0
            for _ in range(nm[0]-L):K+=s.cost(i);s.L[i]+=1
            p=min(p,K/(s.rate()-r))
        s.L[i]=L;out.append((p,i,k))
    return out
def play(I,c,boost,policy="spender",visit=4,walk=5.0,targets=None,limit=4*3600,pm=1.0,per=99):
    s=S(I,c,boost);t=0.0;coins=0.0;last=0.0;ev=[];opt=[];nextact=walk;capped=0
    while s.n<len(I) and t<limit:
        r=s.rate();t+=1;coins+=r
        if t<nextact:continue
        pad=I[s.n]
        if targets:
            ok=t-last>=targets[s.n]
            if ok and s.n:pad["price"]=max(s.n*8,nice(coins));
            if ok:coins=0
        else:
            ok=coins>=pad["price"]*pm
            if ok:coins-=pad["price"]*pm
        o=opts(s,coins,c) if s.n else []
        if t>180: opt.append(sum(x[2]<=coins+15*r for x in o)+(0 if targets else (pad["price"]<=coins+15*r))); capped+=not o
        if ok:
            s.n+=1;ev.append((t,"P",s.n-1,t-last,s.rate()));last=t
            if targets:pad["level"]=max(4,nice(s.rate()/boost*c["sec"][pad["kind"]]))
            nextact=t+walk;continue
        n=0
        while policy!="saver" and o:
            pay=1e18
            if policy=="smart":pay=1.5*max(0,(pad["price"]*pm-coins)/s.rate())+20
            o=[x for x in o if x[0]<=pay and (x[2]<=coins)]
            if not o:break
            b=min(o,key=(lambda x:x[2]) if policy=="greedy" else (lambda x:x[0]))
            i=b[1];k=0
            while k<5 and s.L[i]<s.cap(i) and s.cost(i)<=coins:
                coins-=s.cost(i);s.L[i]+=1;k+=1;ev.append((t,"L",i,0,0))
            n+=1
            if n>=per:break
            o=opts(s,coins,c)
        nextact=t+max(1,visit if (n or visit>5) else 1)
    s.capped=capped/max(1,len(opt))
    return s,ev,t,opt
def build(c,boost,W,**k):
    I=[dict(p,level=1) for p in D["purchases"]]
    return I,play(I,c,boost,targets=W,**k)
def line(I,c,only=None):
    out=[]
    for pol,b,v,per in (("smart",1.8,4,1),("spender",1.8,4,1),("greedy",1.8,4,1),("smart",1.4,30,99),("spender",1.4,30,99),("spender",4,4,1),("saver",1.8,4,1)):
        R=play(I,c,b,pol,visit=v,per=per);r=show(*R,verbose=False);out.append("%s%d %5.1f/%3d/%2d/%4d/%.2f"%(pol[:2],v,r["min"],r["act10"],r["pads10"],r["padgap"],r["opt3"]))
    return " | ".join(out)
def cfg(g,sec,step,gate,per):return dict(marks=(10,25,50,100),step=step,gate=gate,growth=dict(machine=g[0],boost=g[1]),sec=dict(machine=sec[0],boost=sec[1]),per=per)

if __name__ == "__main__":
    c = cfg((1.17, 1.17), (3, 2), 0.1, 0.02, 5)
    I, r = build(c, 1.8, W, visit=4, per=1)
    show(*r)
    print(line(I, c).replace(" | ", "\n"))
