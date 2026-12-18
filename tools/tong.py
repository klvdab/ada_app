# 통합 점지도 일 (대클 261218-49, 이사장님 12-18 21시 정의) — 같은 길이 둘이면 더 정확한 하나만 보이고, 세 번부터는 종합한 통합본 하나를 보임. 한 분이 거듭 그린 것은 새것 세 번까지만 셈에 넣음(12-18 18시 53분).
#   가린 것은 garim='tonghap' 한 칸만 더함(지우지 않음, 번호로 받은 주소는 그대로 열림). 사람이 다른 까닭으로 가린 것은 건드리지 않음.
import json,os,time,secrets,copy
from statistics import median
import tonghap as T
from bojeong import pyo,seo
GIJUN=3
def sebeon(X):   # 한 분의 것은 가장 새것 세 번까지
    o=[];su={}
    for i,g in sorted(X,reverse=True):
        j=(g.get('jabong') or '').strip()
        if j and su.get(j,0)>=3: continue
        su[j]=su.get(j,0)+1; o.append((i,g))
    return sorted(o)
def daepyo(L):   # 여럿 가운데 하나 — 길이가 가운데에 가깝고, 조심할 표시가 많은 것
    m=median([pyo(g)[1] for _,g in L])
    def jum(x):
        g=x[1]; P,l=pyo(g); return 2*sum(any(w in n for w in T.WIHEOM) for _,n,_ in P)+0.2*len(P)-200*abs(l-m)/m-{'A':0,'B':4,'C':12}.get(g.get('deunggeup'),0)
    return max(L,key=lambda x:(jum(x),x[0]))[0]
def sseugi(D,i,g):
    f=f'{D}/{i}.json'; t=f+'.sae'; json.dump(g,open(t,'w'),ensure_ascii=False,separators=(',',':')); os.chmod(t,0o660); os.replace(t,f)
def hagi(D,MO,hae,mijeum,geomsa):   # 돌려줌: 길눈에 보이는 것
    G={i:g for i,g in MO.items() if not g.get('tonghap')}; TH={i:g for i,g in MO.items() if g.get('tonghap')}
    sseul={i:g for i,g in G.items() if g.get('garim') in(None,False,'','tonghap')}; jo={i:g for i,g in sseul.items() if not mijeum(g)}; BO={i:g for i,g in sseul.items() if i not in jo}; sseun=set()
    for L in T.mukgi(jo):
        X=[(i,jo[i]) for i in L]; n=len(X); bo=None
        if n>=GIJUN:
            j=next((k for k,g in TH.items() if k not in sseun and set(g['tonghap']['wonbon'])&set(L)),None)
            Y=sebeon(X)
            if j and TH[j]['tonghap']['wonbon']==L: bo=j; BO[j]=TH[j]
            else:
                g,m=T.tonghap(Y); g['tonghap'].update(wonbon=L,beon=n,sseun=[i for i,_ in Y]); g['who']=f'봉사자 {len(g["geurinBun"])}분'; g['jabong']=''; g['deunggeup']='A'; g['app_id']=''; g.pop('garim',None); g['made']=time.strftime('%Y-%m-%d %H:%M')
                a=geomsa({**g}); b=min(x if (x:=geomsa(q)) is not False else 999 for _,q in Y) if hae else 0
                if a is False or a>b: print('  통합본이 점검에서 걸려 대표 하나로',a,b)
                else: bo=j or time.strftime('%y%m%d-%H%M%S-')+secrets.token_hex(2); g['id']=bo; BO[bo]=g; print('통합' if hae else '통합할 것',bo,g['title'],m); hae and sseugi(D,bo,g)
            if bo: sseun.add(bo)
        if bo is None: bo=daepyo(X); BO[bo]=jo[bo]
        if n>1 and bo in jo: print('대표',bo,jo[bo].get('title'),'— 같은 길',n)
        for i,g in X:
            w='tonghap' if i!=bo else None
            if (g.get('garim') or None)!=w:
                print(('가림' if w else '다시 보임') if hae else '바꿀 것',i,g.get('title'))
                if w: g['garim']=w
                else: g.pop('garim',None)
                if hae: sseugi(D,i,g)
    for j in TH:
        if j not in sseun:
            if hae and TH[j].get('garim')!='natda': TH[j]['garim']='natda'; sseugi(D,j,TH[j]); print('쓰지 않는 통합본 가림',j)
    return BO
