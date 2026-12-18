#!/usr/bin/env python3
# 점지도 보정 1.0 (대클, 이사장님 12-18 18시 53분) — 같은 분이 같은 길을 거듭 그리신 것(가장 새것부터 세 번)을 견주어 거리를 보정.
#   같은 표시끼리 짝을 짓고, 표시마다 세 번 걸은 거리의 가운데 값으로 맞춤. 바탕은 가장 많이 짝지어진 그림. 자취·회전·표시 이름은 그대로, 걸음 자리(st)만 구간마다 늘이거나 줄임.
#   공개된 점지도를 바꾸지 않음 — 견준 말과 보정안만 만듦.
import sys,json,re,copy
from statistics import median
def seo(m): return str(m.get('seobeo','')).startswith('gallae')
def jong(n):
    for k in('꺾임','건너기 시작','건너기 끝','계단 시작','계단 끝','굽은 길 시작','굽은 길 끝','오름턱','내림턱','점자블록','볼라드','차 드나드는','음향신호기','문','정류장','엘리베이터'):
        if k in n: return k+(re.match(r'\d+시',n).group() if k=='꺾임' and re.match(r'\d+시',n) else '')
    return n
def pyo(g):
    s=g['pts'][0]['st']; b=float(g['stride']); return sorted([((m['st']-s)*b,m['name'],m) for m in g['marks'] if not seo(m)],key=lambda x:x[0]),(g['pts'][-1]['st']-s)*b
def jjak(a,b,la,lb,heo=15):   # 차례를 지키며 같은 표시끼리(길이를 맞춘 뒤 15미터 안)
    n,m=len(a),len(b); r=la/lb if lb else 1; T=[[(0,0,None)]*(m+1) for _ in range(n+1)]
    for i in range(n+1):
        for j in range(m+1):
            c=[]
            if i: c.append((T[i-1][j][0],T[i-1][j][1],'a'))
            if j: c.append((T[i][j-1][0],T[i][j-1][1],'b'))
            if i and j and jong(a[i-1][1])==jong(b[j-1][1]) and (d:=abs(a[i-1][0]-b[j-1][0]*r))<=heo: c.append((T[i-1][j-1][0]+1,T[i-1][j-1][1]-d,'j'))
            if c: T[i][j]=max(c,key=lambda x:(x[0],x[1]))
    o=[];i,j=n,m
    while i or j:
        w=T[i][j][2]
        if w=='j': o.append((i-1,j-1)); i-=1;j-=1
        elif w=='a': i-=1
        else: j-=1
    return o[::-1]
def bojeong(GS):
    P=[pyo(g) for g in GS]; J={(a,b):jjak(P[a][0],P[b][0],P[a][1],P[b][1]) for a in range(len(GS)) for b in range(len(GS)) if a!=b}
    k=max(range(len(GS)),key=lambda a:sum(len(J[a,b]) for b in range(len(GS)) if b!=a)); A,L=P[k]; mal=[]; an=[]
    for i,(d,n,_) in enumerate(A):
        v=[d]+[P[b][0][dict(J[k,b])[i]][0] for b in range(len(GS)) if b!=k and i in dict(J[k,b])]
        if len(v)>1: an.append((d,median(v),max(v)-min(v),n,len(v)))
        else: mal.append(f'「{n}」({d:.0f}미터)는 한 번에만 있음')
    for b in range(len(GS)):
        if b!=k:
            y={q for _,q in J[k,b]}; mal+=[f'「{n}」({d:.0f}미터)는 {b+1}번째 그림에만 있음' for q,(d,n,_) in enumerate(P[b][0]) if q not in y]
    z=median([p[1] for p in P]); D=[(0,0)]
    for d,v,*_ in an:
        if d>D[-1][0]+1 and v>D[-1][1]+0.5: D.append((d,v))
    while len(D)>1 and (D[-1][0]>=L-1 or D[-1][1]>=z-0.5): D.pop()
    D.append((L,z))
    def ol(d):
        for (a,x),(b,y) in zip(D,D[1:]):
            if d<=b: return x+(y-x)*(d-a)/(b-a)
        return z
    g=copy.deepcopy(GS[k]); s=g['pts'][0]['st']; b=float(g['stride']); f=lambda st:s+round(ol((st-s)*b)/b)
    for p in g['pts']: p['st']=f(p['st'])
    for m in g['marks']: m['st']=f(m['st'])
    for o in g.get('sori') or []:
        if isinstance(o.get('st'),(int,float)): o['st']=f(o['st'])
    g['marks']=[m for m in g['marks'] if not seo(m)]; g['steps']=g['pts'][-1]['st']; g['dist']=round((g['pts'][-1]['st']-s)*b,1)
    return k,[round(p[1],1) for p in P],round(z,1),an,mal,g
if __name__=='__main__':
    import gallae
    GS=[gallae.mut('jeom.php',a='get',id=i) for i in sys.argv[1:4]]; k,l,z,an,mal,g=bojeong(GS)
    print('바탕',GS[k]['title'],k+1,'번째 / 거리',l,'→',z)
    for d,v,c,n,q in an: print(f'  {d:6.1f} → {v:6.1f} 미터, 벌어짐 {c:4.1f}, {q}번  {n}')
    for m in mal: print('  ★',m)
