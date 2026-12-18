#!/usr/bin/env python3
# 점지도 거미줄 0.1 (대클 261218-46, 이사장님 12-18 18시 17분 말씀) — 그린 길들을 마디(출발·도착·경유지·만남점·갈림길)와 가닥으로 엮어, 여러 길을 이어 걷는 길을 찾음.
#   원칙: 걷는 거리와 방향은 그린 분의 걸음과 몸이 돈 각도만 씀. 위성 자취는 어디서 만나는지 찾는 데만.
#   만남점 믿음: 2 두 길에 같은 표시(꺾임·건널목·계단·문)가 있어 그 표시로 맞춤 / 1 자취로만 찾음(사람이 걸어 확인하기 전) / 3 걸어서 확인됨
import heapq,math,re
from mannam import go,deongi,apdwi,geori,jul,cha,bang,NEAR
GALJIL=('꺾임','건널목','계단','문','점자블록 시작','에스컬레이터','엘리베이터')
def ireum(s): return re.sub(r'[\s()·,.-]','',s or '')
class Geomi:
    def __init__(s,GS,hwagin=()):
        s.G=GS; s.T={i:go(g) for i,g in GS.items()}; s.K={i:[] for i in GS}; s.hw=set(hwagin); s.nu={i:[g['pts'][t[2]]['st']*float(g['stride']) for t in s.T[i]] for i,g in GS.items()}
        I=sorted(GS)
        for x,a in enumerate(I):
            for b in I[x+1:]:
                A,B=s.T[a],s.T[b]
                if min(p[0] for p in A)>max(p[0] for p in B)+2e-4 or min(p[0] for p in B)>max(p[0] for p in A)+2e-4 or min(p[1] for p in A)>max(p[1] for p in B)+2e-4 or min(p[1] for p in B)>max(p[1] for p in A)+2e-4: continue
                for c in deongi(A,B):   # 겹친 동안의 두 끝이 갈아타는 마디. 네거리 엇갈림이면 하나
                    z=set()
                    for ax,n in((1,1),(1,-1),(0,1),(0,-1)):
                        e=max(n*k[ax] for k in c)*n; l=[k for k in c if abs(k[ax]-e)<=3]; z.add(min(l,key=lambda k:geori(A[k[0]],B[k[1]])))
                    z=sorted(z); m=[]
                    for k in z:
                        if not any(abs(k[0]-j[0])<=7 and abs(k[1]-j[1])<=7 for j in m): m.append(k)
                    for i,j in m:
                        i,j,mi=s.matchu(a,i,b,j); s.K[a].append((i,b,j,mi)); s.K[b].append((j,a,i,mi))
    def matchu(s,a,i,b,j):   # 같은 표시가 양쪽에 하나씩 있으면 그 표시의 걸음 자리로 맞춤
        def pyo(x,k):
            o=[]; T=s.T[x]; su=s.G[x]['pts'][T[k][2]]['st']; ga=float(s.G[x]['stride'])
            for m in s.G[x]['marks']:
                g=next((g for g in GALJIL if g in m.get('name','')),None)
                if g and abs(m['st']-su)*ga<=15: o.append((g,m['st']))
            return o
        P,Q=pyo(a,i),pyo(b,j)
        for g in GALJIL:
            p=[x for x in P if x[0]==g]; q=[x for x in Q if x[0]==g]
            if len(p)==1 and len(q)==1:
                w=lambda x,st:min(range(len(s.T[x])),key=lambda k:abs(s.G[x]['pts'][s.T[x][k][2]]['st']-st)); u,v=w(a,p[0][1]),w(b,q[0][1])
                if geori(s.T[a][u],s.T[b][v])<=NEAR+3: return u,v,2
        return i,j,1
    def madi(s):   # 출발지·목적지와, 다른 길이 곁을 지나는 경유지
        M={}
        for i,g in s.G.items():
            for n,k in((g['from'],0),(g['to'],len(s.T[i])-1)):
                for r,(m,_) in M.items():
                    d=geori(m,s.T[i][k])
                    if d<=12 or (ireum(n)==ireum(r) and d<=60): M[r][1].add((i,k)); break
                else: M[n]=(s.T[i][k],{(i,k)})
        for r,(p,S) in M.items():
            for i,T in s.T.items():
                if any(x==i for x,_ in S): continue
                k=min(range(len(T)),key=lambda k:geori(T[k],p))
                if geori(T[k],p)<=NEAR: S.add((i,k))
        return M
    def gil(s,a,b,hwagin_man=False):   # a 에서 b 까지 — 짧고 덜 갈아타는 길. 돌려줌: 미터, 구간[(번호, 시작, 끝)], 갈아타는 믿음
        M=s.madi(); goal=M[b][1]; Q=[(0,n,(i,k),None,'',0) for n,(i,k) in enumerate(M[a][1])]; heapq.heapify(Q); D={}; n=len(Q)
        while Q:
            d,_,x,pr,how,mi=heapq.heappop(Q)
            if x in D: continue
            D[x]=(pr,how,mi); i,k=x
            if x in goal: return s.pul(D,x,d)
            for j in {q[0] for q in s.K[i]}|{g[1] for g in goal if g[0]==i}:
                if j!=k: n+=1; heapq.heappush(Q,(d+abs(s.nu[i][j]-s.nu[i][k]),n,(i,j),x,'g',0))
            for q,o,v,mi2 in s.K[i]:
                if q==k and (mi2>=2 or not hwagin_man): n+=1; heapq.heappush(Q,(d+(15 if mi2>=2 else 60),n,(o,v),x,'t',mi2))
        return None
    def pul(s,D,x,d):
        o=[];mi=[]
        while x is not None:
            pr,how,m=D[x]
            if how=='g': o.append((x[0],pr[1],x[1]))
            elif how=='t': mi.append(m)
            x=pr
        o.reverse(); h=[]
        for i,a,b in o:
            if h and h[-1][0]==i and h[-1][2]==a: h[-1]=(i,h[-1][1],b)
            else: h.append((i,a,b))
        return sum(abs(s.nu[i][a]-s.nu[i][b]) for i,a,b in h),h,mi[::-1]
    def mureum(s):   # 서로 걸어서 갈 수 있는 무리 — 떨어진 무리 사이가 다음에 그릴 길
        S=set(s.G);o=[]
        while S:
            q=[S.pop()];c=set(q)
            while q:
                for _,b,_,_ in s.K[q.pop()]:
                    if b in S: S.discard(b);c.add(b);q.append(b)
            o.append(c)
        return o
