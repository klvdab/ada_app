#!/usr/bin/env python3
# 점지도 만남점 1.0 (대클 261218-46, 이사장님 12-18 설계) — 다른 점지도와 겹치거나 엇갈리는 자리를 찾아, 어느 시계 방향이 어느 목적지인지 갈래로 만듦.
#   위성 자취는 「어디서 만나는지」를 찾는 데만 씀. 걷는 거리·방향에는 손대지 않음. 시는 A를 걷던 쪽이 12시.
import math
KAN=3.0; NEAR=9.0
def geori(a,b): return math.hypot((a[0]-b[0])*110950,(a[1]-b[1])*111320*math.cos(math.radians((a[0]+b[0])/2)))
def bang(a,b): return math.degrees(math.atan2((b[1]-a[1])*math.cos(math.radians((a[0]+b[0])/2)),b[0]-a[0]))%360
def cha(a,b): return (b-a+540)%360-180
def go(g):   # 자취를 3미터마다 한 점으로(흔들림은 앞뒤 세 점 평균) — (위도, 경도, 원래 점 번호)
    P=[(p['lat'],p['lon'],i) for i,p in enumerate(g['pts']) if p.get('lat') and p.get('lon')]
    S=[(sum(q[0] for q in P[max(0,i-3):i+4])/len(P[max(0,i-3):i+4]),sum(q[1] for q in P[max(0,i-3):i+4])/len(P[max(0,i-3):i+4]),P[i][2]) for i in range(len(P))]
    o=[]
    for s in S:
        if not o or geori(o[-1],s)>=KAN: o.append(s)
    return o
def jul(T,i,n,m=8):   # i 부터 n 쪽으로 m점이 이루는 줄의 방향(모든 점으로 곧은 줄을 맞춤)
    p=T[i:i+m+1] if n>0 else T[max(0,i-m):i+1][::-1]
    if len(p)<4: return None
    co=math.cos(math.radians(p[0][0])); X=[q[1]*111320*co for q in p]; Y=[q[0]*110950 for q in p]; a=sum(X)/len(X); b=sum(Y)/len(Y)
    t=0.5*math.atan2(2*sum((x-a)*(y-b) for x,y in zip(X,Y)),sum((x-a)**2 for x in X)-sum((y-b)**2 for y in Y)); h=(90-math.degrees(t))%360
    return h if abs(cha(h,bang(p[0],p[-1])))<90 else (h+180)%360
def apdwi(T,i,n,d=24):   # i 에서 n(+1 앞, -1 뒤) 쪽으로 d미터 간 곳. 18미터도 못 가면 없음
    k=i; s=0
    while 0<=k+n<len(T) and s<d: s+=geori(T[k],T[k+n]); k+=n
    return (T[k],s) if s>=18 else (None,s)
def deongi(A,B):   # 가까운 짝 (a,b) 을 이어진 덩이로 — 한 덩이가 한 번의 만남(갈라졌다 다시 만나면 따로)
    co=math.cos(math.radians(A[0][0])); X=[(p[0]*110950,p[1]*111320*co) for p in A]; Y=[(p[0]*110950,p[1]*111320*co) for p in B]
    kan={}
    for j,(x,y) in enumerate(Y): kan.setdefault((int(x//NEAR),int(y//NEAR)),[]).append(j)
    N=set()
    for i,(x,y) in enumerate(X):
        for u in(-1,0,1):
            for v in(-1,0,1):
                for j in kan.get((int(x//NEAR)+u,int(y//NEAR)+v),()):
                    if math.hypot(x-Y[j][0],y-Y[j][1])<=NEAR: N.add((i,j))
    o=[]
    while N:
        q=[N.pop()]; c=list(q)
        while q:
            a,b=q.pop()
            for u in range(-4,5):
                for v in range(-4,5):
                    k=(a+u,b+v)
                    if k in N: N.discard(k); q.append(k); c.append(k)
        o.append(c)
    return o
def mannam(ga,gb):   # A 의 걸음 자리마다 B 로 갈 수 있는 쪽
    A,B=go(ga),go(gb); out=[]
    if len(A)<8 or len(B)<8: return out
    for c in deongi(A,B):
        for n,goro in((1,gb.get('to')),(-1,gb.get('from'))):   # B 를 앞으로 / 거꾸로
            e=max(c,key=lambda k:n*k[1])[1]          # B 가 A 곁을 떠나는 끝
            F,_=apdwi(B,e,n)
            if F is None: continue                    # B 가 여기서 끝남
            l=[k for k in c if abs(k[1]-e)<=3]; a,b=min(l,key=lambda k:geori(A[k[0]],B[k[1]]))
            if min(geori(F,p) for p in A[max(0,a-12):a+13])<NEAR+3: continue   # 흔들려 잠깐 벌어진 것뿐
            r=jul(A,a,-1); h=(r+180)%360 if r is not None else jul(A,a,1)   # 걸어온 쪽
            f=jul(B,min(max(b+n,0),len(B)-1),n)
            if h is None or f is None: continue
            d=cha(h,f); si=round(d/30)%12 or 12
            out.append({'i':A[a][2],'j':B[b][2],'n':n,'si':si,'do':f,'hyang':h,'id':gb['id'],'goro':goro,'a':a,'kkeut':a<4 or a>len(A)-5})
    return out
