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
# 2단계 — 단추마다 눌러 둘째 화면 이름(UIJUL2), 뒤로 가기로 돌아옴
def jul2(s): print('UIJUL2 '+s.replace('\n',' '),flush=True)
ppae=('보아드림','말로 하기','하던 일 멈추기','지금 내 자리 듣기','업데이트','새로고침','위치 허락','마이크 허락')
tabs_2=[]   # 2단계는 52654845572에서 마침
def ireumdeul():
    r=dump(); return [] if r is None else [(t or d) for t,d,cl,ck,b in nodes(r) if (t or d)]
def tab_yeolgi(tab):
    r=dump()
    for t,d,cl,ck,b in (nodes(r) if r is not None else []):
        if t==tab or d==tab: x,y=mid(b); adb('shell','input','tap',str(x),str(y)); time.sleep(2); return True
    return False
for tab in tabs_2:
    if not tab_yeolgi(tab): continue
    gibon=set(ireumdeul())
    danchu=[]
    for _ in range(10):
        r=dump()
        for t,d,cl,ck,b in (nodes(r) if r is not None else []):
            l=t or d
            if ck and l and l not in danchu and not any(l.startswith(x) for x in tabs) and not any(l.startswith(x) for x in ppae): danchu.append(l)
        mil_wi()
    for _ in range(10): mil_arae()
    jul2(f'{tab}|단추 수|{len(danchu)}')
    for dn in danchu:
        found=None
        for _ in range(8):
            r=dump()
            for t,d,cl,ck,b in (nodes(r) if r is not None else []):
                if ck and (t==dn or d==dn): found=b
            if found: break
            mil_wi()
        if not found: jul2(f'{tab}|{dn}|못 찾음'); continue
        x,y=mid(found); adb('shell','input','tap',str(x),str(y)); time.sleep(3)
        sae=0
        for l in ireumdeul():
            if l not in gibon: jul2(f'{tab}|{dn}|{l}'); sae+=1
            if sae>80: break
        if sae==0: jul2(f'{tab}|{dn}|(새로 보이는 것 없음)')
        adb('shell','input','keyevent','4'); time.sleep(2)
        if 'kr.or.ada.app' not in adb('shell','dumpsys','window','|','grep','mCurrentFocus'):
            adb('shell','am','start','-n','kr.or.ada.app/kr.or.ada.app.gilnun.GilnunActivity'); time.sleep(6); jul2(f'{tab}|{dn}|(뒤로 가기로 앱 밖으로 나감)')
        tab_yeolgi(tab)
        for _ in range(8): mil_arae()

# 3단계 — 할일장 190번 ①②③ 가림: 기기 설정, 그 밖에 펼치기, 폰 펼치기, 더 보기 펼치기 (조금씩 밀어 단추를 화면 가운데쯤 두고 누름)
def jul3(x): print('UIJUL3 '+x.replace('\n',' '),flush=True)
def jogeum(): adb('shell','input','swipe',str(W//2),str(int(H*0.6)),str(W//2),str(int(H*0.4)),'600'); time.sleep(1.2)
def chatgi3(dn):
    jeon=None; gat=0; kkeut=False
    for _ in range(40):
        r=dump(); L=list(nodes(r)) if r is not None else []
        for t,d,cl,ck,b in L:
            if ck and (t or d).startswith(dn):
                m=list(map(int,re.findall(r'\d+',b)))
                ty=min([list(map(int,re.findall(r'\d+',bb)))[1] for tt,dd,cc,kk,bb in L if (tt or dd).split(',')[0] in tabs and list(map(int,re.findall(r'\d+',bb)))[1]>H*0.8] or [H])
                if m[1]>H*0.08 and (m[3]<H*0.82 or (kkeut and m[3]<=ty and m[3]-m[1]>40)): return b,(t or d)
        ih=[(t or d) for t,d,cl,ck,b in L if (t or d)]
        gat=gat+1 if ih==jeon else 0
        if gat>=2: kkeut=True
        if gat>=4: return None,ih
        jeon=ih; jogeum() if gat==0 else mil_wi()
    return None,jeon
for tab,dn in [('길 찾기','그 밖에'),('설정','더 보기')]:
    adb('shell','am','force-stop','kr.or.ada.app'); time.sleep(2)
    adb('shell','am','start','-n','kr.or.ada.app/kr.or.ada.app.gilnun.GilnunActivity'); time.sleep(12)
    if not tab_yeolgi(tab): jul3(f'{tab}|{dn}|탭 못 엶'); continue
    b,ir=chatgi3(dn)
    if not b: jul3(f'{tab}|{dn}|못 찾음|마지막 화면 {" / ".join(ir or [])}'); continue
    jeon=set(ireumdeul()); x,y=mid(b); jul3(f'{tab}|{dn}|누름|{ir}|{b}')
    adb('shell','input','tap',str(x),str(y)); time.sleep(3)
    bon=set()
    for k in range(12):
        r=dump(); sae=0
        for t,d,cl,ck,bb in (nodes(r) if r is not None else []):
            l=t or d
            if l and l not in bon:
                bon.add(l); sae+=1
                jul3(f'{tab}|{dn}|{k}|{"새" if l not in jeon else "전"}|{"단추" if ck else "글"}:{cl}|{l}')
        if k and not sae: break
        jogeum()
