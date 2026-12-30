# 시험 전용 — 안드로이드 길눈 지금 틀어 보기, 켤 때 밝기 알림, 오래된 판 알림(할일장 대클 207)
import subprocess, re, time, xml.etree.ElementTree as ET
P='kr.or.ada.app'
def adb(*a): return subprocess.run(['adb']+list(a),capture_output=True,text=True,timeout=90).stdout
def jul(s): print('UIGN '+s.replace('\n',' '),flush=True)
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
    jul(f'못 찾음|{t}|화면 {" / ".join(x[0] for x in nodes() if x[0])[:600]}'); return None
def boim(i): jul(f'{i}|'+' / '.join((('▶' if f else '')+('['+t+']' if c else t)) for t,c,b,f,k in nodes() if t)[:1500])
def dat():
    for t in ('Wait','나중에','닫기','시작하기','확인'):
        for x in nodes():
            if x[0]==t and x[1]: adb('shell','input','tap',str((x[2][0]+x[2][2])//2),str((x[2][1]+x[2][3])//2)); time.sleep(2); break
adb('shell','settings','put','global','hide_error_dialogs','1')
adb('shell','am','force-stop','com.google.android.apps.nexuslauncher'); time.sleep(20)
adb('shell','am','start','-n',P+'/kr.or.ada.app.gilnun.GilnunActivity'); time.sleep(25)
import sys
if 'yet' in sys.argv:
    def orae(): return re.sub(r'\s+',' ',adb('shell','run-as',P,'cat','shared_prefs/ada_ollim.xml'))
    jul('길눈 옛 판 '+re.sub(r'\s+',' ',''.join(re.findall(r'versionName=\S+',adb('shell','dumpsys','package',P))))+' '+orae())
    boim('옛 판 앞 창'); jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash'))))); raise SystemExit
for _ in range(10):
    if any(x[0].startswith('나눔') and x[1] for x in nodes()): break
    dat()
    if not any(x[0].startswith('나눔') and x[1] for x in nodes()): mil(0.8,0.3)
boim('첫 화면')
if not any(x[0].startswith('나눔') and x[1] for x in nodes()): jul('첫 화면에서 막힘'); raise SystemExit
def geumanduki():
    c=[x for x in nodes() if x[0].upper()=='그만두기' and x[1]]
    if c: b=c[0][2]; adb('shell','input','tap',str((b[0]+b[2])//2),str((b[1]+b[3])//2)); time.sleep(2)
    jul('그만두기 '+str(bool(c)))
def geul(): return [x for x in nodes() if x[1] and re.search(r' · (자원봉사자|시각장애인) · ',x[0])]
def pref(*w):
    x=adb('shell','run-as',P,'sh','-c','"cat shared_prefs/*.xml"')
    return [l.strip()[:300] for l in x.split('\n') if any(k in l for k in w)]
def dwi(n=1):
    for _ in range(n): adb('shell','input','keyevent','4'); time.sleep(2)
jul('앱 판 '+re.sub(r'\s+',' ',''.join(re.findall(r'versionName=\S+',adb('shell','dumpsys','package',P)))))
jul('오래된 판 자취 '+str(pref('oraedoenNal')))
import sys
if 'yet' in sys.argv:
    b0=pref('oraedoenNal','allim'); adb('shell','am','force-stop',P); time.sleep(2); adb('shell','am','start','-n',P+'/kr.or.ada.app.gilnun.GilnunActivity'); time.sleep(20); boim('옛 판 첫 화면'); jul('둘째 켬 '+str(pref('oraedoenNal'))); jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash'))))); raise SystemExit
def kamera(): return len(re.findall(r'CONNECT device .* client for package '+re.escape(P),adb('shell','dumpsys','media.camera')))
jul('켬: 카메라 연 횟수 '+str(kamera()))
nure('설정'); nure('말하기 설정'); boim('말하기 설정')
nure('켤 때 밝기 알림'); L=[x[0] for x in nodes() if x[0].startswith(('켤 때','걸을 때','카메라 눈 말'))]; jul('끈 뒤 '+str(L)+str(pref('kyeolBalgi')))
a=kamera(); adb('shell','am','force-stop',P); time.sleep(2); adb('shell','am','start','-n',P+'/kr.or.ada.app.gilnun.GilnunActivity'); time.sleep(25); jul(f'끔: 다시 켠 뒤 카메라 연 횟수 {a} → {kamera()}')
for _ in range(6): dat()
nure('설정'); nure('말하기 설정'); nure('켤 때 밝기 알림'); jul('다시 켠 뒤 '+str([x[0] for x in nodes() if x[0].startswith('켤 때')])+str(pref('kyeolBalgi')))
a=kamera(); adb('shell','am','force-stop',P); time.sleep(2); adb('shell','am','start','-n',P+'/kr.or.ada.app.gilnun.GilnunActivity'); time.sleep(25); jul(f'켬: 다시 켠 뒤 카메라 연 횟수 {a} → {kamera()}')
nure('음악·방송'); nure('듣기 예약'); time.sleep(4); nure('새 듣기 예약 만들기 펼치기')
for x in nodes():
    if x[4]=='EditText': adb('shell','input','tap',str((x[2][0]+x[2][2])//2),str((x[2][1]+x[2][3])//2)); time.sleep(1); adb('shell','input','text','0315'); adb('shell','input','keyevent','111'); time.sleep(1); break
nure('이대로 예약하기'); time.sleep(3)
for _ in range(12):
    if any(x[0].startswith('지금 틀어 보기') for x in nodes()): break
    mil(0.65,0.4)
boim('예약 뒤')
nure('지금 틀어 보기'); time.sleep(8); boim('튼 뒤'); jul('소리 '+str(re.findall(r'(?:state:started|state=PLAYING)[^\n]{0,80}',adb('shell','dumpsys','audio'))[:3]))
jul('예약 그대로 '+str(sum('누르면 잠시 끔' in x[0] for x in nodes())))
nure('날마다'); jul('누른 뒤 '+str([x[0] for x in nodes() if x[0].startswith('날마다')])); nure('날마다'); jul('다시 누른 뒤 '+str([x[0] for x in nodes() if x[0].startswith('날마다')]))
nure('이 예약 지우기'); time.sleep(2); boim('지운 뒤'); jul('남은 예약 '+str(sum('이 예약 지우기' in x[0] for x in nodes())))
jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash')))))
