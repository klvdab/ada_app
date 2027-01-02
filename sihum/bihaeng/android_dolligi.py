# 안드로이드 흉내 기계에서 비행기 결제 경우를 차례로 돌림 — 쓰는 법: android_dolligi.py apk 몫 모두
import base64, os, re, subprocess, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
from kyeong import K, NEVER
apk, mok, modu = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
P = 'kr.or.ada.app'; silpae = []
def adb(*a, t=120):
    try: return subprocess.run(['adb', *a], capture_output=True, timeout=t).stdout.decode('utf-8', 'replace')
    except subprocess.TimeoutExpired: return ''
b = lambda s: base64.b64encode(s.encode()).decode() or 'IA=='
nuri = open('/tmp/yb.log', 'w'); srv = subprocess.Popen([sys.executable, 'sihum/bihaeng/nuri.py'], stdout=nuri, stderr=subprocess.STDOUT)
print(adb('install', '-r', '-g', apk, t=400)[-200:]); adb('reverse', 'tcp:8124', 'tcp:8124'); adb('logcat', '-G', '8M')
adb('shell', 'settings', 'put', 'secure', 'location_mode', '3'); adb('emu', 'geo', 'fix', '127.0107', '37.5534')
time.sleep(150)   # 갓 켠 흉내 기계는 구글 바탕 프로그램이 스스로 새로 깔리며 앱을 함께 끔(270102 19시 29분 기록으로 확인) — 끝나기를 기다림
MAN = re.findall(r'\[만 ([\d,]+)\]', os.environ.get('GEUL', ''))
ilgi = lambda f: open(f, encoding='utf-8', errors='replace').read()
for i, (ireum, mo, kadeu, bonin, mal, na, an, su) in enumerate(K):
    if i % modu != mok or (MAN and ireum[:2] not in MAN[0].split(',')): continue
    urllib.request.urlopen('http://localhost:8124/kyeong?x=' + mo).read()
    if i // modu < 3: adb('uninstall', P); adb('install', '-r', '-g', apk, t=400)   # 처음 깐 폰처럼
    n0 = len(ilgi('/tmp/yb.log')); adb('shell', 'am', 'force-stop', P); adb('logcat', '-c')
    adb('shell', f"am start -n {P}/{P}.gilnun.GilnunActivity --es mal '{b(mal)}' --es kadeu '{b(kadeu)}' --es bonin '{b(str(bonin))}'")
    kkeut = time.time() + 90 + (mal.count('|') + 1) * 14; t = ''
    while time.time() < kkeut:
        time.sleep(4); t = adb('logcat', '-d', '-v', 'time', '-s', 'SIHUM:I', 'AndroidRuntime:E')
        if re.search(r'SIHUM *\(.*?\): 끝', t) or 'FATAL EXCEPTION' in t: break
    l = [re.sub(r'^\S+ (\S+?)\.\d+ ./SIHUM *\(.*?\): ', r'\1 ', x) for x in t.splitlines() if 'SIHUM' in x or 'AndroidRuntime' in x]
    nl = [x for x in ilgi('/tmp/yb.log')[n0:].splitlines() if x]
    dap = [x for x in l if ' 나: ' not in x]; j, mot = 0, None
    for w in na:
        while j < len(dap) and not re.search(w, dap[j].split(' ', 1)[-1]): j += 1
        if j >= len(dap): mot = w; break
        j += 1
    nappeun = [x for x in dap + nl for w in [v for v in NEVER if '킬로미터' not in v] + an if re.search(w, x)]
    nun = sum('nureum' in x for x in nl); gg = not any(x.endswith(' 끝') for x in l)
    dwem = mot is None and not nappeun and nun == su and not gg
    print(f'GYEOLGWA {"됨" if dwem else "안됨"} {ireum}' + ('' if dwem else f' | 안 나온 것: {mot} | 나오면 안 되는 것: {nappeun[:2]} | 눌린 수 {nun}, 맞는 수 {su}' + (' | 끝까지 가지 않음' if gg else '')), flush=True)
    print('\n'.join('   ' + x[:260] for x in l + nl), flush=True)
    if gg:
        z = adb('logcat', '-d', '-v', 'time'); print('\n'.join('   ! ' + x[:260] for x in z.splitlines() if re.search(r'FATAL|F/DEBUG|F/libc|ANR in|Process kr\.or\.ada|Killing|lowmemory|am_crash|has died|Force finishing', x))[-6000:], flush=True)
    if not dwem:
        silpae.append(ireum); os.makedirs('/tmp/hwa', exist_ok=True)
        open(f'/tmp/hwa/{i:02}.png', 'wb').write(subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True).stdout)
srv.terminate()
print('GYEOLGWA 몫', mok, '안 된 것', len(silpae), silpae); sys.exit(1 if silpae else 0)
