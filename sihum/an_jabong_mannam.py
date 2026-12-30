# 시험 전용 — 안드로이드 자봉 걸음 나눔 만남점·보아드림 받기 화면 (할일장 대클 182 ②) — 앱을 켜기 전부터 통신을 끊음
# 진짜 자료를 건드리지 않음: 그리기 전에 통신을 끊고, 끊긴 것을 확인한 뒤에만 그림. 앞 시험: 신고는 묻는 창에서 그만두기만, 탈퇴는 없는 자봉 번호로 서버가 거절하는지만, 보지 않기는 이 흉내 폰 안에만
import subprocess, re, time, xml.etree.ElementTree as ET
P='kr.or.ada.jabong'
def adb(*a): return subprocess.run(['adb']+list(a),capture_output=True,text=True,timeout=90).stdout
def jul(s): print('UIJB '+s.replace('\n',' '),flush=True)
def nodes():
    for _ in range(4):
        adb('shell','uiautomator','dump','/sdcard/u.xml'); x=adb('shell','cat','/sdcard/u.xml')
        try:
            r=ET.fromstring(x[x.index('<?xml'):]); return [((n.get('text') or n.get('content-desc') or '').strip(),n.get('clickable')=='true',list(map(int,re.findall(r'\d+',n.get('bounds','[0,0][0,0]')))),n.get('focused')=='true',n.get('class','').split('.')[-1]) for n in r.iter('node')]
        except Exception: time.sleep(2)
    return []
W,H=map(int,re.findall(r'(\d+)x(\d+)',adb('shell','wm','size'))[-1])
def mil(a,b): adb('shell','input','swipe',str(W//2),str(int(H*a)),str(W//2),str(int(H*b)),'500'); time.sleep(1.2)
def nure(t,n=0,mal=True,mil_su=25):
    jeon=None; gat=0
    for _ in range(mil_su):
        L=nodes(); c=[x for x in L if x[1] and x[0].startswith(t) and x[2][3]-x[2][1]>30]
        if len(c)>n:
            b=c[n][2]
            if mal: jul(f'누름|{c[n][0]}|{b}')
            adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(2.5); return b
        ih=[x[0] for x in L]; gat=gat+1 if ih==jeon else 0
        if gat>=2: break
        jeon=ih; mil(0.65,0.4)
    jul(f'못 찾음|{t}|화면 {" / ".join(x[0] for x in nodes() if x[0])[-250:]}'); return None
def boim(i): jul(f'{i}|'+' / '.join((('▶' if f else '')+('['+t+']' if c else t)) for t,c,b,f,k in nodes() if t)[:1500])
def dat():
    for t in ('Wait','나중에','닫기','시작하기','확인'):
        for x in nodes():
            if x[0]==t and x[1]: adb('shell','input','tap',str((x[2][0]+x[2][2])//2),str((x[2][1]+x[2][3])//2)); time.sleep(2); break
import json
MEOM=[0]
def geot(m,cho):
    adb('logcat','-b','main','-c'); subprocess.run(['adb','shell',"am broadcast -a SIHUM_GEOTGI -p "+P+" --es m '"+m+"'"],capture_output=True); time.sleep(cho)
    for l in adb('logcat','-d','-s','SIHUMG:I').splitlines():
        if 'SIHUMG' in l: jul('걸음|'+l.split('SIHUMG')[-1][:260])
def meomchum(i):
    c=adb('logcat','-d','-b','crash','-v','raw')
    n=c.count('FATAL EXCEPTION')
    if n>MEOM[0]:
        MEOM[0]=n; jul('앱이 멈춤|'+i+'|'+' ~ '.join(c.splitlines()[-40:])[:1800])
    return n
def pail(n):
    x=adb('shell','run-as',P,'cat','files/'+n)
    try: return json.loads(x)
    except Exception: return None
def gil(g,i):
    if not g: jul(i+'|기록 없음'); return
    jul(i+'|'+json.dumps({k:g.get(k) for k in ('from','to','georeum','bopok','olim','meomchum','bin')},ensure_ascii=False)+' 자리 '+str(len(g.get('pts',[]))))
    jul(i+' 표시|'+' / '.join(f"{m.get('st')}걸음 {m.get('name')}"+(' 말로' if m.get('malo') else '')+(' 저절로' if m.get('jadong') else '') for m in g.get('marks',[])))
adb('shell','svc','wifi','disable'); adb('shell','svc','data','disable'); time.sleep(6)
if '1 received' in adb('shell','ping','-c','1','-W','3','8.8.8.8') or ' 200' in adb('shell','curl -s -m 5 -o /dev/null -w " %{http_code}" https://lvd.ada.or.kr/sihum/pan.json'): jul('통신이 안 끊겨 그만둠'); raise SystemExit
jul('통신 끊김 확인')
adb('shell','settings','put','global','hide_error_dialogs','1')
adb('shell','am','force-stop','com.google.android.apps.nexuslauncher'); time.sleep(20)
adb('shell','am','start','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(25)
for _ in range(10):
    if any(x[0].startswith('나눔') and x[1] for x in nodes()): break
    dat(); jul('앞 창 '+str([x[0][:30] for x in nodes() if x[0]][:4]))
    if 'jabong' not in adb('shell','dumpsys','window','displays').split('mCurrentFocus')[-1][:200]: adb('shell','am','start','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(8)
    if not any(x[0].startswith('나눔') and x[1] for x in nodes()): mil(0.8,0.3)
boim('첫 화면')
if not any(x[0].startswith('나눔') and x[1] for x in nodes()): jul('첫 화면에서 막힘'); raise SystemExit

def gam(n=700): L=[x[0] for x in nodes() if x[0]]; return ' / '.join(L[:-4])[:n]
geot('N;',5)
if meomchum('만남점 열기') or 'jabong' not in adb('shell','dumpsys','window','displays').split('mCurrentFocus')[-1][:200]:
    jul('앱 밖으로 나감 '+adb('logcat','-d','-t','400').replace('\n',' ~ ')[-1500:]); adb('shell','am','start','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(15); dat()
jul('만남점 첫 화면|'+gam())
if any(x[0].startswith('확인 시작') for x in nodes()):
    nure('확인 시작'); time.sleep(3); jul('시작|'+gam())
    geot('G2',4); nure('여기서 갈라짐'); jul('두 걸음에서 누름(막아야 함)|'+gam(260))
    geot('G16;D45;D45',16); nure('여기서 갈라짐'); jul('갈라짐|'+gam(260))
    nure('갈라짐 자리 다시 남기기'); jul('다시 남기기|'+gam(200)); geot('G2',4); nure('여기서 갈라짐'); jul('다시 갈라짐|'+gam(200))
    geot('G2',4); nure('표시에 닿았습니다'); jul('두 걸음에서 닿음(막아야 함)|'+gam(200))
    geot('G14',10); nure('표시에 닿았습니다'); jul('닿음|'+gam(300))
    nure('찻길을 건너지 않았습니다'); time.sleep(12); jul('통신 없이 보내기|'+gam(300))
    nure('그만두기'); jul('그만둠|'+gam(200)); 
    nure('확인 시작'); time.sleep(2); adb('shell','input','keyevent','4'); time.sleep(3); jul('확인 중 뒤로 가기|'+gam(300))
    geot('G3',4); adb('shell','input','keyevent','4'); time.sleep(2)
    for _ in range(3): 
        if any(x[0].startswith('보아드림 받기') and x[1] for x in nodes()): break
        adb('shell','input','keyevent','4'); time.sleep(2)
def badgi(): jul('폰 저장|'+' '.join(l.strip() for l in adb('shell','run-as',P,'sh','-c','"cat shared_prefs/*.xml"').split('\n') if re.search('kyeojim|yGajok|yHaebong|yHaeseolsa|geobu|gajok|haebong|haeseolsa',l))[:700])
meomchum('만남점 뒤'); badgi()
if not any(x[0].startswith('보아드림 받기') for x in nodes()): adb('shell','am','start','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(12); dat()
nure('보아드림 받기',mil_su=4); time.sleep(3); jul('보아드림 받기|'+gam(900))
nure('가족·지인 —'); nure('자원봉사자 —'); mil(0.65,0.35); jul('두 역할 고름|'+gam(900)); mil(0.65,0.3); jul('더 아래|'+gam(700))
nure('이대로 저장하기'); time.sleep(3)
for x in nodes():
    if x[0] in ('나중에','확인','허용','Allow','While using the app') and x[1]: jul('창|'+x[0])
time.sleep(12); jul('요일 없이 저장|'+gam(400))
mil(0.3,0.75); nure('매일'); nure('이대로 저장하기'); time.sleep(14); mil(0.3,0.8); mil(0.3,0.8); jul('통신 없이 저장|'+gam(700)); badgi()
nure('가족·지인으로 등록하기'); time.sleep(12); mil(0.3,0.8); mil(0.3,0.8); jul('번호 없이 가족 등록|'+gam(400)); badgi()
adb('shell','am','force-stop',P); time.sleep(2); adb('shell','am','start','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(15); dat(); nure('보아드림 받기'); time.sleep(2); jul('다시 켠 뒤|'+gam(500))
jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash')))))
