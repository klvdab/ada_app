#!/usr/bin/env python3
# 점지도 길목 일꾼 1.0 (대클 261218-46) — 새 점지도가 올라오면 길목의 길 이름·랜드마크와 다른 점지도와의 만남점을 저절로 붙임.
#   그린 분의 자취·걸음·보폭·표시는 바꾸지 않음. 붙인 것은 seobeo 표로 가려 언제든 걷어낼 수 있음. 한 번에 하나만 돎.
#   쓰는 법: ilkkun.py <자료 뿌리> [--hae]   --hae 가 없으면 무엇을 붙일지 말만 함. --web 은 바깥 공개 자료로 말만 함
import sys,os,json,glob,hashlib,fcntl,time,shutil,urllib.request
import gallae
gallae.B=os.environ.get('JEOM_B',gallae.B); MIRUM=[]   # 다음에 다시 볼 길
from gallae import geori as gr,bang,cha
from mannam import mannam
import hwagin,tong
PAN='gallae-1.1'; GEOMSA=os.environ.get('JEOM_GEOMSA','http://127.0.0.1:9490/geomsa')
def seo(m): return str(m.get('seobeo','')).startswith('gallae')
def jimun(g): return hashlib.sha256(json.dumps([PAN,[(p['st'],p.get('lat'),p.get('lon')) for p in g['pts']],g.get('stride'),g.get('from'),g.get('to'),[m for m in g['marks'] if not seo(m)]],sort_keys=True).encode()).hexdigest()
def mijeum(g):   # 자취나 보폭이 미덥지 않으면 손대지 않음
    P=[p for p in g['pts'] if p.get('lat') and p.get('lon')]
    if len(P)<30: return '자취가 짧음'
    L=gallae_giri(P); W=(P[-1]['st']-P[0]['st'])*float(g.get('stride') or 0)
    return None if L>0 and 0.7<=W/L<=1.35 else f'걸음으로 {W:.0f}미터, 자취로 {L:.0f}미터라 맞지 않음(보폭 {g.get("stride")})'
def gallae_giri(P):
    s=0; a=P[0]
    for p in P:
        d=gr(a['lat'],a['lon'],p['lat'],p['lon'])
        if d>=8: s+=d; a=p
    return s+gr(a['lat'],a['lon'],P[-1]['lat'],P[-1]['lon'])
def gil0(P,i):   # 길눈이 세는 것과 똑같이
    k=i-1
    while k>0 and gr(P[k]['lat'],P[k]['lon'],P[i]['lat'],P[i]['lon'])<4: k-=1
    return bang(P[k]['lat'],P[k]['lon'],P[i]['lat'],P[i]['lon']) if k>=0 and gr(P[k]['lat'],P[k]['lon'],P[i]['lat'],P[i]['lon'])>=1 else None
def hapchi(g,gm,of):   # 길목 갈래(gm)에 만남점(of)을 더함
    gm=json.loads(json.dumps(gm)); P=g['pts']; nu=[0]
    for p,q in zip(P,P[1:]): nu.append(nu[-1]+(gr(p['lat'],p['lon'],q['lat'],q['lon']) if q['st']!=p['st'] else 0))
    J={p['st']:i for i,p in reversed(list(enumerate(P)))}; kk=[m['st'] for m in g['marks'] if '꺾임' in m.get('name','')]; ga=float(g['stride'])
    for x in sorted(of,key=lambda x:x['i']):
        if x['kkeut'] or x['si'] in(5,6,7): continue   # 길 끝과 뒤쪽은 갈림길 말로 하지 않음
        st=P[x['i']]['st']; m=min(gm,key=lambda m:abs(m['st']-st),default=None)
        if m is None or abs(m['st']-st)*ga>18:
            i=x['i']
            for s in kk:
                if abs(st-s)<=12: i=min(range(len(P)),key=lambda k:abs(P[k]['st']-(s-8)))
            c=[(abs(cha(h,x['hyang']))//12+abs(k-i)*0.1,k) for k in range(max(2,i-8),min(len(P)-1,i+5)) if P[k]['st']!=P[k-1]['st'] and (h:=gil0(P,k)) is not None]
            if not c or min(c)[0]>=4: continue   # 길 방향이 고르지 않은 자리에서는 말하지 않음
            p=P[min(c)[1]]
            m={'t':p['t'],'st':p['st'],'name':'점자블록 갈림','lat':p['lat'],'lon':p['lon'],'acc':p.get('acc'),'garaeMok':[{'si':12,'gil':'가시던 길','gal':'가시던 길'}],'seobeo':PAN,'gilmok':'점지도끼리 만나는 곳'}
            gm.append(m)
        h=gil0(P,J[m['st']])
        if h is None: continue
        G=m['garaeMok']; jj=[y for y in G if y['gil']!='가시던 길']
        y=min(jj,key=lambda y:abs(cha((h+y['si']*30)%360,x['do'])),default=None)
        if y is None or abs(cha((h+y['si']*30)%360,x['do']))>40: 
            y={'si':round(cha(h,x['do'])/30)%12 or 12,'gil':'','gal':''}
            if y['si'] in(5,6,7) or any(z['si']==y['si'] for z in G): continue
            G.append(y)
        n=x['goro'].strip() if x['goro'] else ''
        if n and n not in y.setdefault('jeom',[]) and len(y['jeom'])<3: y['jeom'].append(n); y.setdefault('jeomId',[]).append(x['id'])
    for m in gm:
        for y in m['garaeMok']:
            if not y.get('jeom'): continue
            d=', '.join(y['jeom'])+' 가는 점지도 길'; r=y.get('raen')
            y['raen']=d+(f', {r}' if r else ''); y['gal']=(y['gil']+', ' if y['gil'] else '')+y['raen']+' 쪽'
            if not y['gil']: y['gil']=d
        m['garaeMok'].sort(key=lambda y:y['si']%12); m['garae']=', '.join(f"{y['si']}시 쪽 {y['gal']}" for y in m['garaeMok'])
    return sorted([m for m in gm if len(m['garaeMok'])>=2],key=lambda m:m['st'])
def mandeulgi(GS,jeojang):   # GS: 번호→점지도. jeojang: 번호→{jimun,gm} (길목 찾기는 바뀐 길만)
    ok={}; o={}
    for i,g in GS.items():
        e=mijeum(g)
        if e: print('손대지 않음',i,g.get('title'),e); continue
        ok[i]=g; j=jimun(g); c=jeojang.get(i)
        if not c or c['jimun']!=j:
            gallae.CACHE.clear(); b=gallae.butyeo({**g,'marks':[m for m in g['marks'] if not seo(m)]})
            if any(not v for v in gallae.CACHE.values()) and not b: print('지도 창구가 답하지 않아 다음에',i); MIRUM.append(i); continue
            for m in b: m['seobeo']=PAN
            jeojang[i]={'jimun':j,'gm':b}
    for i,g in ok.items():
        if i not in jeojang: continue
        of=[]
        for k,q in ok.items():
            if k!=i and {q.get('from'),q.get('to')}!={g.get('from'),g.get('to')}: of+=mannam(g,q)   # 같은 두 곳을 잇는 길은 이미 같은 목적지
        o[i]=hapchi(g,jeojang[i]['gm'],of)
    return o
def geomsa(g):
    r=json.load(urllib.request.urlopen(urllib.request.Request(GEOMSA,json.dumps({k:g.get(k) or [] for k in('pts','marks','stride','from','to','sori')}).encode(),{'Content-Type':'application/json'}),timeout=25))
    return r.get('ok') and sum(x.get('saek')=='빨강' for x in r['heum'])
def main():
    if sys.argv[1]=='--web':
        GS={}
        for q in sys.argv[2:]:
            a,b=q.split(',')
            for r in gallae.mut('jeom.php',a='find',lat=a,lon=b).get('rows') or []: GS[r['id']]=gallae.mut('jeom.php',a='get',id=r['id'])
        for i,ms in mandeulgi(GS,{}).items():
            print('==',i,GS[i].get('title'),'그린 표시',sum(not seo(m) for m in GS[i]['marks']),'붙인 것',sum(seo(m) for m in GS[i]['marks']),'→',len(ms))
            for m in ms: print('  ',m['st'],m['garae'])
        return
    R=sys.argv[1]; hae='--hae' in sys.argv; D=R+'/jeomjido'; S=R+'/jeom_gallae'; os.makedirs(S,exist_ok=True)
    lk=open(S+'/jamgeum','w')
    try: fcntl.flock(lk,fcntl.LOCK_EX|fcntl.LOCK_NB)
    except OSError: return
    F={os.path.basename(f)[:-5]:f for f in glob.glob(D+'/*.json')}; ttae=json.dumps(sorted((i,os.stat(f).st_mtime_ns) for i,f in F.items()))+PAN
    sf=S+'/sangtae.json'; s=json.load(open(sf)) if os.path.exists(sf) else {'ttae':'','jeo':{}}
    if s['ttae']==ttae: return   # 바뀐 것이 없으면 아무 일도 안 함
    GS={}; MO={}
    for i,f in F.items():
        if time.time()-os.stat(f).st_mtime<60: return   # 막 올라오는 중
        g=json.load(open(f))
        if isinstance(g.get('pts'),list) and isinstance(g.get('marks'),list) : MO[i]=g
    print(time.strftime('%F %T'),'점지도',len(MO)); GS=tong.hagi(D,MO,hae,mijeum,geomsa); F={i:D+'/'+i+'.json' for i in {**F,**GS}}; print('보이는 것',len(GS)); hwagin.jeokgi(S,{i:g for i,g in GS.items() if not mijeum(g)}); W=R+'/jeom_wonbon/gochim'
    for i,ms in mandeulgi(GS,s['jeo']).items():
        g=GS[i]; bon=[m for m in g['marks'] if not seo(m)]; old=[m for m in g['marks'] if seo(m)]
        if sorted(old,key=lambda m:m['st'])==ms: continue
        print('붙임' if hae else '붙일 것',i,g.get('title'),len(old),'→',len(ms)); [print('   ',m['st'],m['garae']) for m in ms]
        if not hae: continue
        n={**g,'marks':sorted(bon+ms,key=lambda m:(m['st'],m.get('t') or 0,0 if seo(m) else 1))}
        a,b=geomsa({**g,'marks':bon}),geomsa(n)
        if a is False or b is False or b>a: print('  점검에서 걸려 그만둠',a,b); continue
        f=F[i]
        if json.load(open(f))!=g: print('  그 사이 바뀌어 다음에'); MIRUM.append(i); continue
        os.makedirs(W,exist_ok=True); shutil.copy2(f,f'{W}/{i}.{time.strftime("%y%m%d_%H%M%S")}.json')
        t=f+'.sae'; st=os.stat(f); json.dump(n,open(t,'w'),ensure_ascii=False,separators=(',',':')); os.chmod(t,st.st_mode&0o777)
        try: os.chown(t,st.st_uid,st.st_gid)
        except PermissionError: pass
        os.replace(t,f)
    if hae:
        s['jeo']={i:c for i,c in s['jeo'].items() if i in GS}
        s['ttae']='' if MIRUM else json.dumps(sorted((i,os.stat(f).st_mtime_ns) for i,f in F.items() if os.path.exists(f)))+PAN; json.dump(s,open(sf+'.sae','w'),ensure_ascii=False); os.replace(sf+'.sae',sf)
if __name__=='__main__': main()
