# LVD 송출 안드로이드 — 플레이 「포그라운드 서비스(카메라·마이크)」 선언용 실제 사용 화면 녹화 (대클 261207, 이사장님 승인 「그래. 카메라도 만들자」)
# 안드로이드 흉내 기계에서 실제 1.20.0 판을 띄워: 무대 영상 녹화 켜기 → 현장 방송 시작 → 홈으로 나가도 알림과 함께 계속 녹화·방송되는 모습을 찍음.
# 앱 코드는 건드리지 않음. 장면마다 그림·화면 글자를 남겨 대클이 확인함.
import subprocess, time, re, os, sys, xml.etree.ElementTree as ET
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
PKG = 'kr.or.ada.byod'
def sh(c):
    r = subprocess.run(c, shell=True, capture_output=True, text=True); return (r.stdout or '') + (r.stderr or '')
def adb(c): return sh('adb shell ' + c)
log = open(OUT + '/girok.txt', 'w', encoding='utf-8')
def L(*a):
    s = ' '.join(str(x) for x in a); print(s, flush=True); log.write(s + '\n'); log.flush()
n = [0]
def chk(name):
    n[0] += 1; sh(f'adb exec-out screencap -p > {OUT}/{n[0]:02d}_{name}.png')
def dump():
    adb('uiautomator dump /sdcard/ui.xml'); x = sh('adb exec-out cat /sdcard/ui.xml')
    i = x.find('<?xml')
    try: root = ET.fromstring(x[i:] if i >= 0 else x)
    except Exception as e: L('화면 읽기 실패', e); return []
    out = []
    for nd in root.iter('node'):
        b = [int(v) for v in re.findall(r'-?\d+', nd.get('bounds', ''))]
        if len(b) == 4: out.append((nd.get('text') or '', nd.get('content-desc') or '', b))
    return out
def texts(): return [t or d for t, d, b in dump() if (t or d)]
def tap(pat, tries=4, scroll=True):
    dialogs()
    for i in range(tries):
        for t, d, b in dump():
            s = t or d
            if s and re.search(pat, s):
                x, y = (b[0] + b[2]) // 2, (b[1] + b[3]) // 2
                adb(f'input tap {x} {y}'); L('누름:', s[:60], x, y); time.sleep(2); return True
        if scroll: adb('input swipe 540 1700 540 800 400'); time.sleep(1.2)
    L('못 찾음:', pat, '| 화면 글자:', texts()[:50]); return False
def dialogs(_k=[0]):
    if _k[0]: return
    _k[0] = 1
    try: _dialogs()
    finally: _k[0] = 0
def _dialogs():
    for _ in range(5):
        tx = texts(); hit = None
        for p in [r'^Close app$', r'^앱 닫기$', r'^Wait$', r'^앱 사용 중에만 허용$', r'^허용$', r'^While using the app$', r'^Allow$', r'^확인$', r'^OK$', r'^계속$', r'^나중에$', r'^닫기$']:
            if any(re.search(p, s) for s in tx): hit = p; break
        if not hit: return
        L('대화창:', [s for s in tx][:15]); tap(hit, 1, False)
T0 = [0.0]; cap = []
def jamak(en, ko): cap.append((time.time() - T0[0], en, ko)); L('자막', round(time.time() - T0[0], 1), en)

apk = sys.argv[2]
L('root:', sh('adb root'), sh('adb wait-for-device'))
time.sleep(3)
L(sh(f'adb install -r -g {apk}')[-200:])
for p in ['CAMERA', 'RECORD_AUDIO', 'POST_NOTIFICATIONS', 'ACCESS_FINE_LOCATION', 'ACCESS_COARSE_LOCATION', 'NEARBY_WIFI_DEVICES']:
    adb(f'pm grant {PKG} android.permission.{p}')
adb(f'dumpsys deviceidle whitelist +{PKG}')
adb('settings put global hide_error_dialogs 1'); adb('settings put global anr_show_background 0')
adb('input keyevent 3'); time.sleep(20); dialogs(); time.sleep(5); dialogs()   # 흉내 기계가 막 켜져 「응답 없음」 창이 뜨는 것을 먼저 치움
adb(f'monkey -p {PKG} -c android.intent.category.LAUNCHER 1'); time.sleep(8); dialogs()
chk('cheot'); L('첫 화면:', texts()[:60])

rec = subprocess.Popen('adb shell screenrecord --bit-rate 4000000 --time-limit 170 /sdcard/fgs.mp4', shell=True)
T0[0] = time.time(); time.sleep(2)
jamak('LVD Songchul: live audio description broadcast app for blind audiences', 'LVD 송출 — 시각장애인을 위한 현장영상해설 방송 앱')
time.sleep(3)
if not any(re.search('무대 영상 녹화', s) for s in texts()):
    tap(r'^더 보기'); time.sleep(2); chk('deobogi'); L('더 보기:', texts()[:60])
jamak('Turn ON "Stage video recording" (back camera records the stage)', '무대 영상 녹화 켜기 — 뒤 카메라로 무대를 녹화')
tap(r'무대 영상 녹화: 꺼짐'); time.sleep(3); dialogs(); chk('mudae_kyeom'); L('켠 뒤:', texts()[:40])
for _ in range(3):
    if any(re.search('현장 방송 시작', s) for s in texts()): break
    adb('input keyevent 4'); time.sleep(2)
jamak('Start the live broadcast: microphone + camera run in a foreground service (test device: venue router check skipped)', '현장 방송 시작 — 마이크와 카메라가 포그라운드 서비스로 동작 (시험 기기라 공유기 확인은 건너뜀)')
# 흉내 기계에는 행사장 공유기(플린트 2)가 없어 화면의 공유기 확인을 지날 수 없음 — 방송 일꾼(ByodService)을 앱이 하는 그대로 직접 시작
L('일꾼 시작:', adb(f'am start-foreground-service -n {PKG}/kr.or.ada.app.byod.ByodService'))
time.sleep(10); dialogs(); time.sleep(4); chk('bangsong'); L('방송 화면:', texts()[:60])
L('서비스:', '\n'.join([l for l in adb(f'dumpsys activity services {PKG}').splitlines() if re.search(r'ServiceRecord|isForeground|foregroundServiceType|types=', l)][:12]))
time.sleep(8)
jamak('Leave the app: recording and broadcasting continue in the background', '앱 밖으로 나가도 녹화와 방송은 계속됨')
adb('input keyevent 3'); time.sleep(6); chk('home')
jamak('The ongoing notification "LVD 송출 중" shows the user that camera and microphone are in use', '알림 「LVD 송출 중」으로 카메라·마이크 사용을 알림')
adb('cmd statusbar expand-notifications'); time.sleep(8); chk('allim'); L('알림:', texts()[:30])
adb('cmd statusbar collapse'); time.sleep(2)
time.sleep(1)
cam = adb('dumpsys media.camera')
L('카메라 사용:', '\n'.join([l for l in cam.splitlines() if re.search(r'Client|Package|PID|open', l, re.I)][:15]))
if 'kr.or.ada.byod' not in cam:
    L('실패: 카메라를 송출 앱이 쓰고 있지 않음 — 동영상을 올리지 않음'); open(OUT + '/SILPAE', 'w').write('camera'); sys.exit(1)
mic = adb('dumpsys audio')
L('마이크 사용:', '\n'.join([l for l in mic.splitlines() if re.search(r'kr\.or\.ada\.byod|RecordActivityMonitor|rec', l)][:10]))
jamak('Back to the app: the stage video and audio description kept running', '앱으로 돌아오면 무대 영상과 해설이 그대로 이어짐')
adb(f'monkey -p {PKG} -c android.intent.category.LAUNCHER 1'); time.sleep(8); dialogs(); chk('dolaom'); L('돌아옴:', texts()[:40])
jamak('Stop the broadcast: camera and microphone are released', '방송을 마치면 카메라와 마이크를 놓음')
tap(r'현장 방송 멈추기', 2, False); adb('input tap 540 136'); time.sleep(1); tap(r'한 번 더 누르면|현장 방송 멈추기', 1, False); time.sleep(4); dialogs(); time.sleep(3); chk('kkeut'); L('끝:', texts()[:30])
time.sleep(2)
adb('pkill -INT screenrecord'); time.sleep(4); rec.wait(timeout=20)
L(sh(f'adb pull /sdcard/fgs.mp4 {OUT}/won.mp4'))
ln = time.time() - T0[0]
def ts(s):
    s = max(0, s); return '%d:%02d:%02d.%02d' % (s // 3600, (s % 3600) // 60, int(s % 60), int((s * 100) % 100))
with open(OUT + '/jamak.ass', 'w', encoding='utf-8') as f:
    f.write('[Script Info]\nScriptType: v4.00+\nPlayResX: 1080\nPlayResY: 2400\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n')
    f.write('Style: J,Noto Sans CJK KR,62,&H00FFFFFF,&H00FFFFFF,&H00000000,&HB0000000,0,0,0,0,100,100,0,0,3,2,0,2,40,40,120,1\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n')
    for i, (t, en, ko) in enumerate(cap):
        e = cap[i + 1][0] if i + 1 < len(cap) else ln
        f.write(f'Dialogue: 0,{ts(t)},{ts(e)},J,,0,0,0,,{en}\\N{ko}\n')
import json
json.dump({'cap': cap, 'gil': ln}, open(OUT + '/sigan.json', 'w', encoding='utf-8'), ensure_ascii=False)
L('끝, 길이', round(ln, 1))
