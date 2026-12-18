#!/usr/bin/env python3
# 점지도 갈래 붙이기 1.0 (대클 261218-40, 이사장님 승인 2026-12-18 16시 34분)
#   그린 분은 길 이름을 모를 수 있으므로, 길목을 지도에서 찾아 방향마다 길 이름과 랜드마크를 붙임. 걷는 거리·방향에는 손대지 않음.
#   랜드마크는 그 길로 걸었을 때 정말 나오는 것만(걷기 길찾기로 확인). 없으면 길 이름만.
import json,math,re,sys,time,urllib.parse,urllib.request
B='https://lvd.ada.or.kr'; CACHE={}
def mut(p,**q):
    u=B+'/jeom/'+p+'?'+urllib.parse.urlencode(q)
    if u in CACHE: return CACHE[u]
    r=None
    for k in range(3):
        try:
            r=json.loads(urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'Gilnun-gallae/1.0'}),timeout=25).read()); break
        except Exception as e: time.sleep(1+k)
    CACHE[u]=r if isinstance(r,dict) else {}
    return CACHE[u]
def geori(a,b,c,d): return math.hypot((a-c)*110950,(b-d)*111320*math.cos(math.radians((a+c)/2)))
def bang(a,b,c,d): return math.degrees(math.atan2((d-b)*math.cos(math.radians((a+c)/2)),c-a))%360
def cha(a,b): return (b-a+540)%360-180
MUGE={'지하철역':9,'시장':8,'네거리':7.5,'학교':6,'공공기관':6,'문화시설':5,'관광명소':5,'병원':4}
BBAEM=re.compile('우편취급국|문고|연구원|소극장|의원|치과|한의원|주차장|협회|조합|사무소$|산부인과|치안센터')
DEOHAL=[('경동시장','시장',37.579031,127.0391)]   # 지도 자료에 자리가 어긋난 이름난 곳 — 주소(고산자로36길 3)로 바로잡음
def raendeu(la,lo):   # 길목 둘레에서 떠올릴 수 있는 곳
    c={}
    for dx,dy in [(0,0)]+[(250*math.cos(k*math.pi/4),250*math.sin(k*math.pi/4)) for k in range(8)]:
        a=round(la+dx/110950,5); o=round(lo+dy/(111320*math.cos(math.radians(la))),5)
        for r in mut('ganpan.php',lat=a,lon=o,m=300).get('rows') or []:
            g=r.get('gal'); n=(r.get('ireum') or '').strip()
            if g not in MUGE or BBAEM.search(n) or g=='지하철역': continue
            c[n.replace(' ','')]=(n,g,float(r['lat']),float(r['lon']))
    for r in mut('yeok.php',a='gakkaun',lat=round(la,5),lon=round(lo,5)).get('rows') or []:
        if float(r.get('m') or 9e9)<=1200: c[r['ireum']]=(r['ireum'],'지하철역',float(r['lat']),float(r['lon']))
    for r in mut('jeom.php',a='jangso',q='사거리',lat=round(la,5),lon=round(lo,5)).get('rows') or []:
        n=r['ireum'].replace(' ','')
        if re.fullmatch(r'[가-힣]{2,10}사거리',n): c[n]=(n,'네거리',float(r['lat']),float(r['lon']))
    for n,g,a,o in DEOHAL: c[n]=(n,g,a,o)
    l=[(n,g,a,o,geori(la,lo,a,o)) for n,g,a,o in c.values()]
    # 같은 이름이 겹치면(박물관 둘) 하나로 — 한 이름이 다른 이름을 품으면 긴 쪽만
    l=[x for x in l if not any(x is not y and x[0].replace(' ','') in y[0].replace(' ','') and geori(x[2],x[3],y[2],y[3])<80 for y in l)]
    return [x for x in l if 45<=x[4]<=(1200 if x[1]=='지하철역' else 750 if x[1]=='네거리' else 450)]
def gil_bang(la,lo,a,o):   # 걷는 길의 첫 방향과 길이 — 길이 이어지는지
    r=mut('gilchatgi.php',slat=round(la,6),slon=round(lo,6),mlat=round(a,6),mlon=round(o,6))
    p=r.get('pts') or []
    if not r.get('ok') or len(p)<2: return None
    s=0; k=p[-1]
    for i in range(1,len(p)):
        d=geori(*p[i-1],*p[i])
        if s+d>=35: f=(35-s)/d if d else 0; k=[p[i-1][0]+(p[i][0]-p[i-1][0])*f,p[i-1][1]+(p[i][1]-p[i-1][1])*f]; break
        s+=d
    if geori(la,lo,*k)<12: return None
    return bang(la,lo,*k),float(r.get('geori') or 0),geori(*p[-1],a,o)
def butyeo(g,mal=lambda *a:None):
    P=[p for p in g['pts'] if p.get('lat') and p.get('lon')]
    nu=[0]
    for i in range(1,len(P)): nu.append(nu[-1]+geori(P[i-1]['lat'],P[i-1]['lon'],P[i]['lat'],P[i]['lon']))
    J={}; la_=-99
    for i,p in enumerate(P):
        if nu[i]-la_<30 and i<len(P)-1: continue
        la_=nu[i]
        for r in mut('neagori.php',lat=round(p['lat'],5),lon=round(p['lon'],5),head=1).get('rows') or []: J[(r['lat'],r['lon'])]=r
    L=[]
    for (a,o),r in J.items():
        i=min(range(len(P)),key=lambda k:geori(P[k]['lat'],P[k]['lon'],a,o)); d=geori(P[i]['lat'],P[i]['lon'],a,o)
        if d<=16.5 and int(r.get('galae') or 0)>=3: L.append([d,i,a,o,r])
    L.sort(key=lambda x:x[0]); N=[]
    for x in L:
        if all(abs(nu[x[1]]-nu[y[1]])>25 for y in N): N.append(x)
    N.sort(key=lambda x:x[1]); kk=[m['st'] for m in g['marks'] if '꺾임' in m.get('name','')]; out=[]
    def gil0(i):   # 길눈이 세는 것과 똑같이 — 4미터쯤 앞에서 그 자리까지
        k=i-1
        while k>0 and geori(P[k]['lat'],P[k]['lon'],P[i]['lat'],P[i]['lon'])<4: k-=1
        return bang(P[k]['lat'],P[k]['lon'],P[i]['lat'],P[i]['lon']) if k>=0 and geori(P[k]['lat'],P[k]['lon'],P[i]['lat'],P[i]['lon'])>=1 else None
    for d,i,a,o,r in N:
        for s in kk:   # 꺾는 자리와 겹치면 그 앞 여덟 걸음에서 — 꺾으라는 말을 막지 않게
            if abs(P[i]['st']-s)<=12:
                i=min(range(len(P)),key=lambda k:abs(P[k]['st']-(s-8)))
        c=[]   # 자취가 흔들린 점을 피해 앞뒤 여섯 점 안에서 가장 고른 자리
        for k in range(max(2,i-6),min(len(P)-1,i+7)):
            q=max(0,k-12); h=gil0(k)
            if h is None or P[k]['st']==P[k-1]['st']: continue
            c.append((abs(cha(h,bang(P[q]['lat'],P[q]['lon'],P[k]['lat'],P[k]['lon'])))//12+abs(k-i)*0.1,k,h))
        if not c: continue
        _,i,h=min(c)
        m=(mut('ppyeodae.php',a='gakkaun',lat=a,lon=o,head=int(round(h))%360 or 1).get('mal') or '').split('그 길목에서')
        ga=[{'si':int(x),'gil':y.strip()} for x,y in re.findall(r'(\d+)시 방향 ([^,]+?)(?=,|입니다)',m[-1])] if len(m)>1 else []
        if len(ga)<3: mal('건너뜀',P[i]['st'],r.get('mal')); continue
        cd=sorted(raendeu(a,o),key=lambda x:(-MUGE[x[1]],x[4]))[:14]; best={}
        for n,gg,la,lo,jik in cd:
            b=gil_bang(a,o,la,lo)
            if not b or b[1]>max(jik*1.45,jik+100) or b[2]>70: continue
            k=min(range(len(ga)),key=lambda q:abs(cha((h+ga[q]['si']*30)%360,b[0]))); e=abs(cha((h+ga[k]['si']*30)%360,b[0]))
            if e>40 or abs(cha((h+ga[k]['si']*30)%360,bang(a,o,la,lo)))>40: continue   # 그 길 쪽에 정말 있는 것만
            if re.search(r'\d+(번|가)?길$',ga[k]['gil']) and b[1]>(400 if gg=='지하철역' else 550): continue   # 좁은 골목에 먼 곳을 붙이지 않음
            if any(n[:3] in (g.get(w) or '') and geori(a,o,P[z]['lat'],P[z]['lon'])<45 for w,z in (('from',0),('to',-1))): continue   # 이미 와 있는 곳
            jum=MUGE[gg]-b[1]/(250 if gg=='네거리' else 150)
            if k not in best or jum>best[k][0]: best[k]=(jum,n,round(b[1]),gg)
        for k,b in best.items(): ga[k]['raen']=b[1]; ga[k]['m']=b[2]
        for x in ga:
            x['gal']=x['gil']+(', '+x['raen']+' 쪽' if x.get('raen') and x['si'] not in (5,6,7) else '')
        ga.sort(key=lambda x:x['si']%12)
        p=P[i]; out.append({'t':p['t'],'st':p['st'],'name':'점자블록 갈림','lat':p['lat'],'lon':p['lon'],'acc':p.get('acc'),'garaeMok':ga,
            'garae':', '.join(f"{x['si']}시 쪽 {x['gal']}" for x in ga),'seobeo':'gallae-1.0','gilmok':(r.get('mal') or '')})
        mal(f"{p['st']}걸음 길목까지 {d:.0f}m 향 {h:.0f} |",out[-1]['garae'],'| 거리',[(x.get('raen'),x.get('m')) for x in ga if x.get('raen')])
    return out
if __name__=='__main__':
    for i in sys.argv[1:]:
        g=mut('jeom.php',a='get',id=i); print('==',g.get('title'),flush=True)
        o=butyeo(g,lambda *a:print(*a,flush=True)); print('GALLAE',i,json.dumps(o,ensure_ascii=False,separators=(',',':')))
