# 만남점 확인 목록 만들기 (대클 261218-47, 이사장님 승인 12-18 18시 30분) — 두 길이 갈라지는 자리마다 「어느 표시에 서서 시작해, 어디서 갈라져, 어느 표시까지」를 만듦.
import json,os,hashlib,time
from mannam import mannam
SSEUL=('꺾임','건너기 시작','건너기 끝','계단 시작','계단 끝','문','버스 정류장','엘리베이터','지하철 출입구','볼라드','오름턱','내림턱')
def pyo(g,a,n,kkeut):   # a 걸음에서 n 쪽으로 처음 나오는 표시(없으면 길 끝) — (걸음, 말)
    c=[(m['st'],m['name']) for m in g['marks'] if not str(m.get('seobeo','')).startswith('gallae') and any(x in m.get('name','') for x in SSEUL) and n*(m['st']-a)>=6]
    if c: s,nm=min(c,key=lambda x:abs(x[0]-a)); return s,nm
    s=g['pts'][-1 if n>0 else 0]['st']; return (s,(g['to'] if n>0 else g['from'])) if n*(s-a)>=6 else None
def geon(g,u,v):   # 걷는 동안 건널목의 시작과 끝이 둘 다 들어 있나
    n=[m.get('name','') for m in g['marks'] if min(u,v)-3<=m['st']<=max(u,v)+3]
    return any('건너기 시작' in x for x in n) and any('건너기 끝' in x for x in n)
def mandeulgi(GS):
    o={}
    for i,A in GS.items():
        for j,B in GS.items():
            if i==j or {A.get('from'),A.get('to')}=={B.get('from'),B.get('to')}: continue
            for x in mannam(A,B):
                a=A['pts'][x['i']]['st']; b=B['pts'][x['j']]['st']; ga,gb=float(A['stride']),float(B['stride']); K=[]
                z=pyo(B,b,x['n'],1)
                if not z or abs(z[0]-b)*gb>120: continue
                for n in(1,-1):   # A 를 어느 쪽으로 걸어 오나
                    s=pyo(A,a,-n,0); si=x['si'] if n>0 else (x['si']+6-1)%12+1
                    if s and abs(a-s[0])*ga<=150 and si not in(5,6,7): K.append((abs(a-s[0])*ga,n,s,si))
                if not K: continue
                d,n,s,si=min(K); p=min(A['pts'],key=lambda p:abs(p['st']-s[0])); gi=abs(s[0]-A['pts'][0]['st'])*ga
                w=A['from'] if s[0]<=A['pts'][0]['st']+3 else A['to'] if s[0]>=A['pts'][-1]['st']-3 else f"{A['from']}에서 {gi:.0f}미터 온 자리의 「{s[1]}」 표시"
                k=hashlib.sha256(json.dumps([i,n,s[0],j,x['n'],z[0]]).encode()).hexdigest()[:16]
                o[k]={'id':k,'gilA':(A['to'] if n>0 else A['from'])+' 가는','gilB':(B['to'] if x['n']>0 else B['from'])+' 가는','sijakMal':w,'georeum':round(d/0.67),'geori':round(d,1),'si':si,
                    'kkeutMal':z[1] if z[1] in(B['from'],B['to']) else f'「{z[1]}」 표시','geori2':round(abs(z[0]-b)*gb,1),'lat':p['lat'],'lon':p['lon'],
                    'sok':{'a':i,'an':n,'as':s[0],'ga':ga,'b':j,'bn':x['n'],'bs':z[0],'gb':gb,
                           'geon':geon(A,a,s[0]) or geon(B,b,z[0])}}
    return o
def jeokgi(S,GS):
    o=mandeulgi(GS); f=S+'/mannamjeom.json'; json.dump({'ttae':time.strftime('%F %T'),'mok':o},open(f+'.sae','w'),ensure_ascii=False); os.chmod(f+'.sae',0o660); os.replace(f+'.sae',f); print('확인할 만남점',len(o))
