#!/usr/bin/env python3
# 점지도 검토 1.0 (대클, 이사장님 12-18 22시 19분) — 누가 올렸든 묻지 않고, 그려진 길이 지도의 사람 다니는 길과 맞는지 살핌.
#   80미터쯤마다 걷기 길찾기를 시켜 ①길 위에 있나 ②앞뒤가 실제로 이어지나 ③걸음·시간이 사람 걸음인가 를 봄. 위성 자취는 이 검토에만 씀.
import sys,json,math
from statistics import median
import gallae
from gallae import geori as gr
def sunbun(p,a,b):   # 점에서 선분까지
    c=math.cos(math.radians(p[0])); X=lambda q:((q[1]-p[1])*111320*c,(q[0]-p[0])*110950); (x1,y1),(x2,y2)=X(a),X(b); dx,dy=x2-x1,y2-y1; t=0 if dx==dy==0 else max(0,min(1,-(x1*dx+y1*dy)/(dx*dx+dy*dy))); return math.hypot(x1+t*dx,y1+t*dy)
def geomto(g,kan=80):
    P=[p for p in g['pts'] if p.get('lat') and p.get('lon')]; o={'pan':'1.0','mal':[]}
    if len(P)<20: return {**o,'gyeol':'살핌','mal':['자취가 짧아 지도와 견줄 수 없음']}
    T=[(p['lat'],p['lon'],p['st'],p.get('t') or 0) for p in P]; S=[T[0]]; nu=0; L=[0]
    for a,b in zip(T,T[1:]):
        L.append(L[-1]+gr(*a[:2],*b[:2])); 
        if gr(*S[-1][:2],*b[:2])>=kan: S.append(b)
    if len(S)<2 or gr(*S[-1][:2],*T[-1][:2])>25: S.append(T[-1])
    ga=float(g.get('stride') or 0); G=[]; jong={}
    for a,b in zip(S,S[1:]):
        r=gallae.mut('gilchatgi.php',slat=round(a[0],6),slon=round(a[1],6),mlat=round(b[0],6),mlon=round(b[1],6)); q=r.get('pts') or []
        d=gr(*a[:2],*b[:2]); W=(b[2]-a[2])*ga
        if not r.get('ok') or len(q)<2: G.append((a,d,W,None,None,None)); continue
        for x in r.get('gugan') or []: jong[x.get('jong')]=jong.get(x.get('jong'),0)+1
        i,j=next(k for k,t in enumerate(T) if t is a),next(k for k,t in enumerate(T) if t is b); z=[min(sunbun(t[:2],u,v) for u,v in zip(q,q[1:])) for t in T[i:j+1]]
        G.append((a,d,W,max(gr(*a[:2],*q[0]),gr(*b[:2],*q[-1])),float(r.get('geori') or 0),median(z)))
    n=len(G); gil=[x for x in G if x[3] is not None]
    wi=sum(x[3]<=20 and x[5]<=15 for x in gil)/n; kkeun=[x for x in gil if x[4]>2*max(x[1],x[2])+60]; eop=[x for x in G if x[3] is None or x[3]>40]
    ppa=[b for a,b in zip(T,T[10:]) if b[3]>a[3] and gr(*a[:2],*b[:2])/(b[3]-a[3])>(4 if b[3]-a[3]<1000 else 1e9)]
    W=(T[-1][2]-T[0][2])*ga; D=sum(x[1] for x in G)
    o.update(gilWi=round(wi,2),kkeunkim=len(kkeun),gilEopneun=len(eop),gugan=n,georeum=round(W),jachwi=round(D),jong=jong)
    if eop: o['mal'].append(f'둘레 40미터 안에 사람 다니는 길이 지도에 없는 구간 {len(eop)}/{n}')
    if kkeun: o['mal'].append(f'지도에서는 곧장 이어지지 않는 구간 {len(kkeun)}/{n}')
    if not 0.7<=W/max(D,1)<=1.5: o['mal'].append(f'걸음 {W:.0f}미터와 자취 {D:.0f}미터가 맞지 않음')
    if ppa: o['mal'].append(f'사람 걸음보다 빠르게 움직인 때 {len(ppa)}번(탈것이거나 위성 튐)')
    na=(len(eop)+len(kkeun))/n; o['gyeol']='보류' if na>=.34 or (wi<.4 and na>.15) or not .45<=W/max(D,1)<=2.2 else '정상' if wi>=.6 and na<=.1 and len(o['mal'])<=1 else '살핌'
    return o
