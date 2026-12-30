# 시험 전용 — 안드로이드 길눈 나눔 탭 신고하기·보지 않기(할일장 대클 204). 신고·내리기는 묻는 창에서 그만두기만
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
nure('나눔'); nure('걸음 나눔과 게시판'); nure('걸음 나눔 — 걸어'); time.sleep(6); boim('걸음 나눔')
L=geul(); jul('글 수 '+str(len(L)))
nure(L[0][0]); boim('글 화면')
nure('신고하기·보지 않기 펼치기'); boim('펼침')
nure('이 글 신고하기'); boim('신고 묻는 창'); geumanduki(); boim('그만둔 뒤')
nure('신고하기·보지 않기 접기'); boim('접음'); nure('신고하기·보지 않기 펼치기')
b=L[0][0].split(' · ')[0]
nure(b+' 님 글 보지 않기'); time.sleep(6); boim('보지 않기 뒤'); jul('같은 별명 남음 '+str(sum(x[0].startswith(b+' · ') for x in geul())))
nure('한마디 적기 펼치기'); boim('한마디 적기')
adb('shell','input','keyevent','4'); time.sleep(2); adb('shell','input','keyevent','4'); time.sleep(2); boim('나눔 첫 화면')
nure('나눔 마당'); boim('나눔 마당')
for j in ('드립니다','찾습니다'):
    nure(j); time.sleep(5); boim(j)
    c=[x for x in nodes() if x[1] and x[2][3]-x[2][1]>80 and not re.match('뒤로|더 보기|이전|길 찾기|둘러보기|음악|나눔|설정|말로|불러오지',x[0]) and x[2][3]<H*0.85]
    if c:
        q=c[0][2]; X,Y=str((q[0]+q[2])//2),str((q[1]+q[3])//2); adb('shell','input','swipe',X,Y,X,Y,'1500'); time.sleep(2); boim(j+' 길게 누름')
        if any(x[0].startswith('불쾌한') for x in nodes()): nure('불쾌한 글 신고하기',mil_su=1); boim(j+' 신고 묻는 창')
        geumanduki(); break
    adb('shell','input','keyevent','4'); time.sleep(2)
jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash')))))
