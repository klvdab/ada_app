# 시험 전용 — 안드로이드 자봉 걸음 나눔 신고하기·보지 않기, 회원 탈퇴 (할일장 대클 203)
# 진짜 자료를 건드리지 않음: 신고는 묻는 창에서 그만두기만, 탈퇴는 없는 자봉 번호로 서버가 거절하는지만, 보지 않기는 이 흉내 폰 안에만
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
    jul(f'못 찾음|{t}|화면 {" / ".join(x[0] for x in nodes() if x[0])[:600]}'); return None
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
nure('나눔'); nure('걸음 나눔 — 봉사'); time.sleep(5); boim('걸음 나눔')
b=nure('신고하기·보지 않기 펼치기',0); boim('첫 글 펼침')
nure('이 글 신고하기'); boim('신고 묻는 창'); nure('그만두기',mil_su=1) or nure('그만두기'.upper(),mil_su=1); boim('그만둔 뒤')
nure('신고하기·보지 않기 접기'); boim('접은 뒤')
# 둘째 글 — 커서가 첫 글이 아니라 누른 글에 있는지
b2=nure('신고하기·보지 않기 펼치기',1); L=nodes(); jul('둘째 글|커서 '+str([(x[0],x[2]) for x in L if x[3]])+'|접기 단추 '+str([x[2] for x in L if x[0].startswith('신고하기·보지 않기 접기')])); boim('둘째 글 펼침')
byeol=[]
for _ in range(6):
    byeol=[x[0] for x in nodes() if x[0].endswith('님 글 보지 않기')]
    if byeol: break
    mil(0.65,0.45)
jul('보지 않기 단추 '+str(byeol))
if byeol:
    nure(byeol[0]); time.sleep(6); mil(0.3,0.8); mil(0.3,0.8); boim('보지 않기 뒤')
    jul('같은 별명 남음 '+str(sum(x[0].startswith(byeol[0].replace(' 님 글 보지 않기','')+' ·') for x in nodes())))
    jul('폰 저장 '+re.sub(r'\s+',' ',adb('shell','run-as',P,'sh','-c','"grep -A3 -h nanumBojiAneum shared_prefs/*.xml"'))[:300])
adb('shell','input','keyevent','4'); time.sleep(2)
nure('알림·설정'); nure('더 보기 펼치기'); boim('더 보기')
nure('회원 탈퇴'); boim('탈퇴 묻는 창'); nure('그만두기',mil_su=1) or nure('그만두기'.upper(),mil_su=1); boim('탈퇴 그만둔 뒤')
nure('회원 탈퇴'); nure('탈퇴하기',mil_su=1); boim('숫자 없이 탈퇴 — 등록이 그대로여야 함')
for x in nodes():
    if x[4]=='EditText': adb('shell','input','tap',str((x[2][0]+x[2][2])//2),str((x[2][1]+x[2][3])//2)); time.sleep(1); adb('shell','input','text','0000'); adb('shell','input','keyevent','111'); time.sleep(1); break
nure('회원 탈퇴'); nure('탈퇴하기',mil_su=1); time.sleep(5); boim('없는 번호로 탈퇴 — 서버가 거절하고 등록이 그대로여야 함')
jul('폰 등록 '+re.sub(r'\s+',' ',adb('shell','run-as',P,'cat','shared_prefs/jabong.xml'))[:600])
jul('앱 멈춤 '+str(len(re.findall('FATAL EXCEPTION',adb('logcat','-d','-b','crash')))))
