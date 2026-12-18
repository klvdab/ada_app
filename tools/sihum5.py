# 열 명이 저마다 보폭이 틀리고, 표시를 빠뜨리고, 엉뚱한 표시도 남긴 것을 하나로
import random,io,contextlib
with contextlib.redirect_stdout(io.StringIO()): import sihum as S
from tonghap import *
JIN=[(20,'횡단보도 건너기 시작'),(32,'횡단보도 건너기 끝'),(100,'버스 정류장'),(150,'3시 방향으로 꺾임'),(190,'볼라드'),(240,'점자블록 끊김'),(252,'점자블록 다시 이어짐'),(290,'문')]
def geurim(r,who,ga0):
    random.seed(r.random()); g=S.g('x','역','회관',[(0,0),(0,150),(150,150)],3); c=0.67/ga0; e=r.gauss(1,.03)
    for p in g['pts']: p['st']=round(p['st']*c*e); p['t']=p['st']
    g.update(stride=ga0,who=who,title='역 → 회관',marks=[{'st':round(d*e/ga0+r.gauss(0,1.5)),'name':n} for d,n in JIN if r.random()>.2]+([{'st':round(r.uniform(5,290)/ga0),'name':'쉴 곳'}] if r.random()<.3 else []))
    g['marks'].sort(key=lambda m:m['st']); return g
r=random.Random(5)
for n in(1,2,3,5,10,30):
    a=[];b=[];no=0;deo=0;T=60 if n<30 else 15
    for _ in range(T):
        L=[(str(i),geurim(r,f'봉사자{i}',r.uniform(.55,.78))) for i in range(n)]; g,m=tonghap(L); a+=[abs(x-300) for x in m['거리']]; b.append(abs(g['dist']-300))
        na=[((x['st']-g['pts'][0]['st'])*g['stride'],x['name']) for x in g['marks']]; no+=sum(not any(y==q and abs(x-d)<12 for x,y in na) for d,q in JIN); deo+=sum(y=='쉴 곳' for _,y in na)
        s=[p['st'] for p in g['pts']]; assert s==sorted(s)
    print(f'{n:2d}번 그림: 한 장 어긋남 {sum(a)/len(a):.1f} → 통합 {sum(b)/T:.1f}미터, 빠진 표시 {no/T:.2f}개(여덟 가운데), 엉뚱한 표시 {deo/T:.2f}개')
G={'a':geurim(r,'가',.6),'b':geurim(r,'나',.7)}; random.seed(1); c=S.g('c','회관','역',[(150,150),(0,150),(0,0)],3); d=S.g('d','역','시장',[(0,0),(0,300)],3)
for x in(c,d): x.update(marks=[],stride=.67)
G.update(c=c,d=d); print('묶음',mukgi(G)); print(tonghap([('a',G['a']),('b',G['b'])])[0]['geurinBun'])
