# 가짜 동네(가로세로 여덟 줄 네거리, 120미터 간격)에 길을 아무렇게나 그려 놓고, 거미줄이 찾은 길을 진짜 짧은 길과 견줌
import random,heapq,time,io,contextlib
with contextlib.redirect_stdout(io.StringIO()): import sihum as S
from geomijul import Geomi
def gil(rnd,n=8):
    while 1:
        x,y=rnd.randrange(n),rnd.randrange(n); P=[(x,y)]; d=rnd.choice([(1,0),(-1,0),(0,1),(0,-1)])
        for _ in range(rnd.randrange(2,7)):
            if rnd.random()<.45: d=rnd.choice([(d[1],d[0]),(-d[1],-d[0])])
            q=(P[-1][0]+d[0],P[-1][1]+d[1])
            if not(0<=q[0]<n and 0<=q[1]<n) or q in P: break
            P.append(q)
        if len(P)>2: return P
def pan(seed,su,h):
    r=random.Random(seed); random.seed(seed); GS={};E={}
    nm=lambda p:f'곳{p[0]}-{p[1]}'
    for k in range(su):
        P=gil(r); g=S.g(str(k),nm(P[0]),nm(P[-1]),[(x*120,y*120) for x,y in P],h); ga=r.uniform(.5,.8); c=0.67/ga
        for p in g['pts']: p['st']=round(p['st']*c)
        g['stride']=ga; g['marks']=[{'name':'오른쪽 꺾임','st':round(i*120/ga)} for i in range(1,len(P)-1) if (P[i][0]-P[i-1][0],P[i][1]-P[i-1][1])!=(P[i+1][0]-P[i][0],P[i+1][1]-P[i][1])]; GS[str(k)]=g
        for a,b in zip(P,P[1:]): E.setdefault(a,set()).add(b);E.setdefault(b,set()).add(a)
    t=time.time(); G=Geomi(GS); t=time.time()-t; M=sorted(G.madi()); ok=ng=mot=0; bi=[]; heo=0
    for _ in range(60):
        a,b=r.sample(M,2); u,v=[tuple(map(int,z[1:].split('-'))) for z in(a,b)]; D={u:0};q=[u]
        for x in q:
            for y in E[x]:
                if y not in D: D[y]=D[x]+120;q.append(y)
        f=G.gil(a,b)
        if (f is None)!=(v not in D): mot+=1; continue
        if f is None: ng+=1; continue
        bi.append(f[0]/D[v]); ok+=1
        for (i,p,q_),(j,s_,w) in zip(f[1],f[1][1:]): heo=max(heo,S.geori(G.T[i][q_],G.T[j][s_]))
    k=[m for l in G.K.values() for *_,m in l]
    return ok,ng,mot,(min(bi),max(bi)) if bi else 0,round(heo,1),f'만남 {len(k)//2}곳, 표시로 맞춤 {sum(m>1 for m in k)//2}',f'무리 {len(G.mureum())}',f'{t:.1f}초'
if __name__=='__main__':
    for h in(1.2,3):
        for su in(5,12,30,60):
            for sd in(1,2): print('흔들림',h,'길',su,'| 찾음/길없음맞음/틀림',*pan(sd,su,h))
