# 역 맞추기 흉내 시험 — YeokMatchum.swift / .kt 와 같은 셈을 옮겨 2026-12-26 새벽 옥수→양재 기록으로 돌려 봄
import math,re
Y=[('압구정', 37.526136, 127.02847), ('신사', 37.516171, 127.019631), ('잠원', 37.512749, 127.011089), ('고속터미널', 37.505038, 127.004902), ('교대', 37.492881, 127.013806), ('남부터미널', 37.484972, 127.01629), ('양재', 37.484543, 127.034317)]
O=(37.5405,127.0177)
def ge(a,b,c,d): return math.hypot((c-a)*111195,(d-b)*111195*math.cos(math.radians((a+c)/2)))
J=[(a,b) for _,a,b in Y]; P=[O]+J
CHO=[60*(1+ge(*P[k],*P[k+1])/900) for k in range(7)]
class M:
    def __init__(s,now): s.h=-1;s.ht=now;s.hb=None;s.j=None
    def ok(s,i,now): s.h=i;s.ht=now;s.hb=None
    def wichi(s,la,lo,now,i,kk):
        s.j=(la,lo,now);k=-1;m=300
        for q,(a,b) in enumerate(J):
            d=ge(la,lo,a,b)
            if d<=m:m=d;k=q
        if k<0 or k<s.h or k>kk:return None
        if s.h>=0 and k>s.h and now-s.ht<sum(CHO[s.h+1:k+1])*.45:return None
        if k==i: s.hb=None;return k
        if s.hb and s.hb[0]==k and 3<=now-s.hb[1]<=90: s.hb=None;return k
        if not s.hb or s.hb[0]!=k or now-s.hb[1]>90: s.hb=(k,now)
        return None
    def neom(s,n,jin,now):
        c=CHO[n]
        if jin<c*((.75 if c>=160 else .5) if n==0 else .75):return False   # 2.516.9 첫 역이 먼 구간이면 0.75
        if s.j and now-s.j[2]<=30 and ge(s.j[0],s.j[1],*J[n])>600 and jin<c*1.8:return False
        return True
def T(x): h,m,s=map(int,x.split(':'));return h*3600+m*60+s
def F(t): return '%02d:%02d:%02d'%(t//3600,t//60%60,t%60)
# 기록에 남은 폰 자리(어느 역에서 몇 미터) — 같은 자리는 그 사이 8초마다 이어진 것으로 봄
G=[('06:49:04','06:50:28',0,143),('06:51:22','06:52:18',1,69),('06:52:38','06:52:38',1,127),('06:55:32','06:55:32',3,118),('06:58:03','06:59:11',4,110),('07:02:40','07:03:34',6,56)]
def run(wichiSseum,heun=50,jageum=True):
    ev={}
    if wichiSseum:
        for a,b,k,m in G:
            t=T(a)
            while t<=max(T(b),T(a)+(8 if jageum else 0)): ev[t]=(J[k][0]+m/111195,J[k][1]);t+=8
    t0=T('06:46:04');m=M(t0);i=-1;maj=t0;out=[];kk=False
    for t in range(t0,T('07:03:34')+1):
        if t in ev and not kk:
            k=m.wichi(*ev[t],t,i,6)
            if k is not None:
                if k!=i or (k==6): out.append((F(t),Y[k][0],'확인' if k>=i else '되돌림'));maj=t
                i=k;m.ok(k,t);kk=(k==6)
        jin=t-maj
        if not kk and i<6 and (((t-t0)%heun==0 and m.neom(i+1,jin,t)) or (jin>CHO[i+1]*1.35 and m.neom(i+1,jin,t))):
            i+=1;maj=t;out.append((F(t),Y[i][0],'짐작'))
    return out
for nm,a in (('위치 씀',(True,50)),('위치 씀, 흔들림 잦음',(True,20)),('자리가 드묾',(True,50,False)),('위치 전혀 없음',(False,50))):
    print('==',nm)
    for o in run(*a): print('  ',*o)
print('역 사이 초',[round(c) for c in CHO])
P1="^(?:지금여기는|지금여기가|여기는|여기가|여긴|여기|지금역은|지금역이|지금은|지금이(?!대역|촌역|매역|수역|천역|태원역|문역)|지금|이번역은|이번역이|이번역)(.+?)역(?:이야|야|이라고|라고|이라니까|라니까|입니다|이에요|예요|에요|이다|다|이거든|거든)?$"
def sok(z,l):
    if z in l:return z
    if '역' not in z:return None
    b=[(z.rfind(y)+len(y),len(y),y) for y in l if len(y)>=2 and y in z];return max(b)[2] if b else None
l=['옥수']+[y[0] for y in Y]
for q in ('지금이 교대역이야','지금이 잠원 교대역이야 교대역','여기는 교대역이야','지금 이대역이야','지금이 이대역이야','여긴 신사역이야'):
    r=re.match(P1,q.replace(' ',''));n=r and r.group(1);print(q,'->',n,'->',n and sok(n,l))
