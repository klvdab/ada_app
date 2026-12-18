#!/usr/bin/env python3
# 통합 점지도 1.0 (대클, 이사장님 12-18 21시 정의) — 같은 길을 여러 분이(여러 번) 그린 것을 모아 가장 정확한 하나로.
#   같은 길: 가는 쪽이 같고, 출발·도착이 40미터 안, 길이 차 15퍼센트 안, 자취가 서로 12미터 안(가운데 값). 오는 길은 따로 하나 — 그래서 한 길에 많아야 둘.
#   거리: 같은 표시끼리 짝지어 가운데 값. 표시: 절반 넘게 남긴 것은 넣음. 위험·건널목·계단·턱은 한 분만 남겼어도 넣고 「확인 필요」로 가려 둠(빠뜨리는 것이 더 위험).
#   원본은 그대로 두고 통합본만 새로 만듦. 그린 분 이름은 모두 geurinBun 에.
import copy
from statistics import median
from mannam import go,geori
from bojeong import pyo,jjak,jong,seo
WIHEOM=('볼라드','조심','낙상','차 드나드는','건너기','계단','턱','막다른','에스컬레이터','공사')
def gateun(a,b):
    A,B=go(a),go(b)
    if len(A)<5 or len(B)<5 or geori(A[0],B[0])>40 or geori(A[-1],B[-1])>40: return False
    la,lb=pyo(a)[1],pyo(b)[1]
    if min(la,lb)<0.85*max(la,lb): return False
    return all(median(min(geori(p,q) for q in Y) for p in X[::max(1,len(X)//40)])<=12 for X,Y in((A,B),(B,A)))
def mukgi(GS):   # 번호→점지도 를 같은 길 묶음으로
    o=[]
    for i in sorted(GS):
        for m in o:
            if gateun(GS[m[0]],GS[i]): m.append(i); break
        else: o.append([i])
    return o
def tonghap(L):   # L: (번호, 점지도) 들 → (통합본, 설명)
    GS=[g for _,g in L]; n=len(GS); P=[pyo(g) for g in GS]; J={(a,b):dict(jjak(P[a][0],P[b][0],P[a][1],P[b][1])) for a in range(n) for b in range(n) if a!=b}
    z=median([p[1] for p in P]); k=max(range(n),key=lambda a:(sum(len(J[a,b]) for b in range(n) if b!=a),-abs(P[a][1]-z))); A,La=P[k]; R=[b for b in range(n) if b!=k]
    V=[]   # 바탕의 표시마다: (바탕 거리, 가운데 값, 몇 명)
    for i,(d,*_) in enumerate(A): v=[d]+[P[b][0][J[k,b][i]][0] for b in R if i in J[k,b]]; V.append((d,median(v),len(v)))
    def gop(pa,L0):   # 거리 d → 통합 거리(짝 사이는 고르게)
        D=[(0,0)]
        for d,v in pa:
            if d>D[-1][0]+1 and v>D[-1][1]+.5 and d<L0-1 and v<z-.5: D.append((d,v))
        D.append((L0,z))
        def f(d):
            for (a,x),(b,y) in zip(D,D[1:]):
                if d<=b: return x+(y-x)*(d-a)/(b-a)
            return z
        return f
    f=gop([(d,v) for d,v,c in V if c>1],La); g=copy.deepcopy(GS[k]); s=g['pts'][0]['st']; ga=float(g['stride']); st=lambda m:s+round(m/ga)
    M=[]
    for (d,nm,m),(_,_,c) in zip(A,V): M.append([f(d),c,copy.deepcopy(next(x for x in g['marks'] if x==m))])
    deo=[]   # 바탕에 없는 표시를 같은 것끼리 모음
    for b in R:
        fb=gop([(P[b][0][j][0],V[i][1]) for i,j in sorted(J[k,b].items())],P[b][1]); y=set(J[k,b].values())
        for q,(d,nm,m) in enumerate(P[b][0]):
            if q in y: continue
            e=fb(d); t=next((t for t in deo if jong(t[1])==jong(nm) and abs(median(t[0])-e)<=8 and b not in t[2]),None)
            if t: t[0].append(e); t[2].add(b)
            else: deo.append([[e],nm,{b},m])
    for p in g['pts']: p['st']=st(f((p['st']-s)*ga))
    for o in g.get('sori') or []:
        if isinstance(o.get('st'),(int,float)): o['st']=st(f((o['st']-s)*ga))   # 목소리 토막 자리도 함께
    if g.get('gochil_st'): g['gochil_st']=[st(f((x-s)*ga)) for x in g['gochil_st']]
    def jari(x): p=min(g['pts'],key=lambda p:abs(p['st']-x)); return {q:p[q] for q in('t','lat','lon','acc') if q in p}
    for e,nm,bb,m in deo: x=copy.deepcopy(m); x.update(jari(st(median(e)))); M.append([median(e),len(bb),x])
    O=[];ppae=[]
    for e,c,m in sorted(M,key=lambda x:x[0]):
        w=any(x in m['name'] for x in WIHEOM)
        if c*2<n and not w: ppae.append(f"{m['name']} {e:.0f}미터({c}/{n})"); continue
        m['st']=st(e); m['saram']=c
        if c*2<n: m['hwaginPilyo']=True
        O.append(m)
    g['marks']=O; g['steps']=g['pts'][-1]['st']; g['dist']=round((g['pts'][-1]['st']-s)*ga,1)
    na=[]
    for i,q in L:
        w=(q.get('who') or '').strip() or '이름 없이 그려 주신 분'
        if w not in na: na.append(w)
    g['geurinBun']=na; g['tonghap']={'pan':'1.0','beon':n,'wonbon':[i for i,_ in L],'batang':L[k][0]}; return g,{'거리':[round(p[1],1) for p in P],'통합':g['dist'],'뺀 것':ppae,'확인 필요':[f"{m['name']} {(m['st']-s)*ga:.0f}미터" for m in O if m.get('hwaginPilyo')]}
