import random,math
from mannam import *
random.seed(3)
def g(i,fr,to,xy,h=1.2):   # xy: 동(m),북(m) 꺾인점
    p=[]; e=[0,0]
    for (a,b),(c,d) in zip(xy,xy[1:]):
        L=math.hypot(c-a,d-b)
        for k in range(int(L/0.67)):
            t=k*0.67/L; e=[0.95*e[0]+random.gauss(0,h*.31),0.95*e[1]+random.gauss(0,h*.31)]
            p.append({'lat':37.58+(b+(d-b)*t+e[1])/110950,'lon':127.038+(a+(c-a)*t+e[0])/(111320*math.cos(math.radians(37.58))),'st':len(p)})
    return {'id':i,'from':fr,'to':to,'pts':p}
def s(m): return sorted((round(x['i']*0.67),x['si'],x['goro']) for x in m)
N=g('n','남','북',[(0,0),(0,300)])
def t(nm,b,ba,a=N):
    r=s(mannam(a,b)); ok=len(r)==len(ba) and all(abs(x[0]-y[0])<=16 and x[1:]==y[1:] for x,y in zip(r,sorted(ba))); print('맞음' if ok else '틀림',nm,r,'' if ok else ba); return ok
def all_():
    z=[t('네거리 엇갈림',g('b','서','동',[(-150,150),(150,150)]),[(150,3,'동'),(150,9,'서')]),
    t('같이 걷다 3시로 갈라짐',g('b','남2','동',[(1,0),(1,200),(150,200)]),[(200,3,'동')]),
    t('마주 와서 9시로',g('b','북2','서',[(0,300),(0,100),(-150,100)]),[(100,9,'서')]),
    t('옆에서 들어와 함께 감',g('b','서','북2',[(-150,100),(0,100),(0,300)]),[(100,9,'서')]),
    t('갈라졌다 다시 만남',g('b','남2','북2',[(0,0),(0,80),(60,80),(60,220),(0,220),(0,300)]),[(80,3,'북2'),(220,3,'남2')]),
    t('두 번 엇갈림',g('b','가','나',[(-100,80),(80,80),(80,200),(-100,200)]),[(80,3,'나'),(80,9,'가'),(200,3,'가'),(200,9,'나')]),
    t('길 건너 나란히(20미터)',g('b','가','나',[(20,0),(20,300)]),[]),
    t('거꾸로 같은 길',g('b','북','남',[(0,300),(0,0)]),[]),
    t('비스듬히 갈라짐',g('b','남2','북동',[(0,0),(0,150),(106,256)]),[(150,1,'북동'),(150,2,'북동')][:1]),
    t('서로 먼 길',g('b','가','나',[(500,0),(500,300)]),[])]
    return all(z)
k=0
for q in range(30):
    import io,contextlib
    f=io.StringIO()
    with contextlib.redirect_stdout(f): r=all_()
    k+=r
    if q==0 or (not r and q<6): print(f.getvalue())
print('모두 맞은 판',k,'/30')
