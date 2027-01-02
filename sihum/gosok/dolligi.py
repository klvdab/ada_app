# 경우를 차례로 돌려 앱이 한 말과 맞대어 봄 — 쓰는 법: dolligi.py 기계 앱이름 몫 모두
import datetime, os, re, subprocess, sys, time, urllib.parse, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
from kyeong import K, NEVER
U, BID, mok, modu = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
KAN = 13
d = datetime.date.today() + datetime.timedelta(days=3)
nal = f'{d.year}년 {d.month}월 {d.day}일 오후 2시'
silpae = []
for i, (ireum, mo, mal, na, an) in enumerate(K):
    if i % modu != mok: continue
    urllib.request.urlopen('http://localhost:8123/kyeong?x=' + mo).read()
    mal = mal.replace('[모레]', nal)
    e = dict(os.environ, SIMCTL_CHILD_SIHUM_MAL=mal, SIMCTL_CHILD_SIHUM_KAN=str(KAN), SIMCTL_CHILD_SIHUM_KOBUS='http://localhost:8123/mrs/rotinf.do', SIMCTL_CHILD_SIHUM_DAREUN='http://localhost:8123/dareun.do')
    nuri0 = len(open('/tmp/kobus.log', encoding='utf-8', errors='replace').read())
    kkeom = False
    subprocess.run(['xcrun', 'simctl', 'terminate', U, BID], capture_output=True)
    out = open(f'/tmp/o{i}.log', 'wb')
    p = subprocess.Popen(['xcrun', 'simctl', 'launch', '--console-pty', U, BID, '-AppleLanguages', '(ko)', '-AppleLocale', 'ko_KR'], stdout=out, stderr=subprocess.STDOUT, env=e)
    kkeut = time.time() + 240 + (mal.count('|') + 1) * KAN
    while time.time() < kkeut:
        time.sleep(3)
        t = open(f'/tmp/o{i}.log', encoding='utf-8', errors='replace').read()
        if '나: [화면꺼짐]' in t and not kkeom:   # 폰에 여유가 없어 누리집 화면만 꺼지는 때처럼 그 일꾼만 끔
            kkeom = True; r = subprocess.run(['pkill', '-9', '-f', 'com.apple.WebKit.WebContent'], capture_output=True); print('   화면 끔', r.returncode, flush=True)
        if 'SIHUM 끝' in t: break
    time.sleep(2); p.terminate()
    l = [re.sub(r'^.*?(\d\d:\d\d:\d\d)\.\d+ .*?SIHUM ', r'\1 ', x.strip()) for x in open(f'/tmp/o{i}.log', encoding='utf-8', errors='replace') if 'SIHUM' in x]
    dap = [x for x in l if ' 나: ' not in x and '예매[' not in x and '보이스오버로' not in x]
    nuri = open('/tmp/kobus.log', encoding='utf-8', errors='replace').read()[nuri0:]
    dap += ['누리집: dareun-yeolrim' for _ in range(nuri.count('dareun-yeolrim'))]
    j, mot = 0, None
    for w in na:
        while j < len(dap) and not re.search(w, dap[j]): j += 1
        if j >= len(dap): mot = w; break
        j += 1
    nappeun = [x for x in dap for w in NEVER + an if re.search(w, x)]
    gg = not any('끝' == x.split(' ', 1)[-1] for x in l)
    dwem = mot is None and not nappeun and not gg
    print(f'GYEOLGWA {"됨" if dwem else "안됨"} {ireum}' + ('' if dwem else f' | 안 나온 것: {mot} | 나오면 안 되는 것: {nappeun[:2]}' + (' | 시험이 끝까지 가지 않음' if gg else '')), flush=True)
    if not dwem:
        silpae.append(ireum)
    print('   폭:', sorted(set(re.findall(r'pok=(\d+)', open('/tmp/kobus.log', encoding='utf-8', errors='replace').read()))), flush=True)
    print('\n'.join('   ' + x[:230] for x in l), flush=True)
print('GYEOLGWA 몫', mok, '안 된 것', len(silpae), silpae)
