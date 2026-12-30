# 시험 전용 — 안드로이드 길눈 화면 전수 점검: 탭마다 밀며 uiautomator dump로 보이는 모든 글·단추 이름을 뽑음(누르는 것은 탭뿐)
import subprocess, re, time, xml.etree.ElementTree as ET
def adb(*a): return subprocess.run(['adb']+list(a),capture_output=True,text=True,timeout=60).stdout
def dump():
    adb('shell','uiautomator','dump','/sdcard/u.xml'); x=adb('shell','cat','/sdcard/u.xml')
    try: return ET.fromstring(x[x.index('<?xml'):] if '<?xml' in x else x)
    except Exception: return None
def jul(s): print('UIJUL '+s.replace('\n',' '),flush=True)
def nodes(r):
    for n in r.iter('node'):
        t=(n.get('text') or '').strip(); d=(n.get('content-desc') or '').strip()
        cl=n.get('class','').split('.')[-1]; ck=n.get('clickable')=='true'
        yield t,d,cl,ck,n.get('bounds','')
def mid(b):
    m=re.findall(r'\d+',b); x1,y1,x2,y2=map(int,m); return (x1+x2)//2,(y1+y2)//2
time.sleep(5)
wm=adb('shell','wm','size'); W,H=map(int,re.findall(r'(\d+)x(\d+)',wm)[-1]) if re.findall(r'(\d+)x(\d+)',wm) else (1080,2400)
def mil_wi(): adb('shell','input','swipe',str(W//2),str(int(H*0.8)),str(W//2),str(int(H*0.25)),'300'); time.sleep(1)
def mil_arae(): adb('shell','input','swipe',str(W//2),str(int(H*0.25)),str(W//2),str(int(H*0.8)),'150')
r=dump()
for _ in range(4):
    if r is None: time.sleep(3); r=dump(); continue
    hit=False
    for t,d,cl,ck,b in nodes(r):
        if (t or d) in ('허용','앱 사용 중에만 허용','확인','닫기','나중에','Allow','While using the app','OK'):
            x,y=mid(b); adb('shell','input','tap',str(x),str(y)); hit=True; time.sleep(2); break
    if not hit: break
    r=dump()
r=dump()
if r is not None:
    for t,d,cl,ck,b in nodes(r): jul(f'첫화면|0|{"단추" if ck else "글"}:{cl}|{t}|{d}|{b}')
for _ in range(15):
    r=dump(); hit=False
    for t,d,cl,ck,b in (nodes(r) if r is not None else []):
        if t in ('시작하기',) or d in ('시작하기',): x,y=mid(b); adb('shell','input','tap',str(x),str(y)); time.sleep(3); hit=True; break
    if hit: break
    mil_wi()
r=dump()
if r is not None:
    for t,d,cl,ck,b in nodes(r):
        if t or d: jul(f'닫은뒤|0|{"단추" if ck else "글"}:{cl}|{t}|{d}|{b}')
tabs=['길 찾기','둘러보기','음악·방송','나눔','설정']
for tab in tabs:
    r=dump(); pos=None
    if r is not None:
        for t,d,cl,ck,b in nodes(r):
            if (t==tab or d==tab or d.startswith(tab)): pos=mid(b)
    if not pos: jul(f'{tab}|없음|탭을 못 찾음'); continue
    adb('shell','input','tap',str(pos[0]),str(pos[1])); time.sleep(3)
    bon=set(); gaman=0
    for jang in range(30):
        r=dump(); sae=0
        if r is None: time.sleep(2); continue
        for t,d,cl,ck,b in nodes(r):
            for l in (t,d):
                if not l: continue
                k=cl+'|'+l
                if k in bon: continue
                bon.add(k); sae+=1; jul(f'{tab}|{jang}|{"단추" if ck else "글"}:{cl}|{l}')
        if sae==0:
            gaman+=1
            if gaman>=2: break
        else: gaman=0
        mil_wi()
    jul(f'{tab}|끝|모두 {len(bon)}')
    for _ in range(12): mil_arae()
