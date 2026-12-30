# 시험 전용 — 안드로이드 자봉 걸음 나눔 그리기 흐름 (할일장 대클 182 ②, 211 고친 뒤)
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
import json
def geot(m,cho):
    adb('logcat','-c'); subprocess.run(['adb','shell',"am broadcast -a SIHUM_GEOTGI -p "+P+" --es m '"+m+"'"],capture_output=True); time.sleep(cho)
    for l in adb('logcat','-d','-s','SIHUMG:I').splitlines():
        if 'SIHUMG' in l: jul('걸음|'+l.split('SIHUMG')[-1][:260])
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
nure('점지도 그리기'); boim('그리기 첫 화면')
nure('걷기 시작'); time.sleep(3); boim('걷기 시작 뒤')
if not pail('jabong_geurigi_jigeum.json'): jul('그리기가 시작되지 않아 그만둠'); raise SystemExit
geot('G30;D90;G24',36); gil(pail('jabong_geurigi_jigeum.json'),'중간 저장')
nure('계단 시작'); boim('계단 시작 뒤'); geot('G10',8); nure('계단 끝'); boim('계단 끝 뒤')
geot('G20;M횡단보도 건너기 시작;G16;M횡단보도 건너기 끝;G10;M볼라드;G4;M아니야;G10;M점자블록 끊김;G6;M오늘 점심 뭐 먹지;G4',60); boim('말로 표시 뒤')
nure('다른 표시와 도구'); boim('다른 표시와 도구')
adb('shell','am','start','-a','kr.or.ada.app.jabong.JAMKKAN','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(2); boim('멈춘 뒤'); geot('G10',8)
nure('다시 걷기'); time.sleep(2); geot('G15;D-90;G20',24); gil(pail('jabong_geurigi_jigeum.json'),'앱 끄기 전')
adb('shell','am','force-stop',P); time.sleep(3); adb('shell','am','start','-n',P+'/kr.or.ada.app.jabong.JabongActivity'); time.sleep(20)
for _ in range(4): dat()
boim('다시 켠 첫 화면'); nure('점지도 그리기'); boim('다시 켠 뒤'); gil(pail('jabong_geurigi_jigeum.json'),'다시 켠 뒤 기록')
nure('다시 걷기'); time.sleep(2); geot('G10',8)
nure('다 걸었습니다'); time.sleep(4); boim('마친 뒤')
m=pail('jabong_geurin_gil.json') or []; jul('그린 길 수 '+str(len(m))); gil(m[0] if m else None,'마친 길')
time.sleep(70); m=pail('jabong_geurin_gil.json') or []; jul('1분 뒤 올림 '+str([g.get('olim') for g in m])); boim('1분 뒤')
mil(0.3,0.8); nure('그린 길'); nure('1',mil_su=1) if False else None; boim('그린 길 펼침')
jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash')))))
