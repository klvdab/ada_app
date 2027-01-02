# 시외버스 결제 경우를 아이폰 흉내 기계에서 차례로 돌림 — 쓰는 법: dolligi.py 기계 앱이름 몫 모두
import os, re, subprocess, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
from kyeong import K, NEVER
U, BID, mok, modu = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
KAN, silpae = 13, []
def ilgi(f): return open(f, encoding='utf-8', errors='replace').read()
for i, (ireum, mo, kadeu, bonin, mal, na, an, su) in enumerate(K):
    if i % modu != mok: continue
    urllib.request.urlopen('http://localhost:8125/kyeong?x=' + mo).read()
    e = dict(os.environ, SIMCTL_CHILD_SIHUM_MAL=mal, SIMCTL_CHILD_SIHUM_KAN=str(KAN), SIMCTL_CHILD_SIHUM_TX=kadeu, SIMCTL_CHILD_SIHUM_TX_BONIN=str(bonin), SIMCTL_CHILD_SIHUM_TX_NURI='http://localhost:8125/main.do', SIMCTL_CHILD_SIHUM_TX_DAEBON='http://localhost:8125/daebon.js')
    n0, lf = len(ilgi('/tmp/tx.log')), f'/tmp/x{i}.log'
    subprocess.run(['xcrun', 'simctl', 'terminate', U, BID], capture_output=True)
    p = subprocess.Popen(['xcrun', 'simctl', 'launch', '--console-pty', U, BID, '-AppleLanguages', '(ko)', '-AppleLocale', 'ko_KR'], stdout=open(lf, 'wb'), stderr=subprocess.STDOUT, env=e)
    kkeut = time.time() + 240 + (mal.count('|') + 1) * KAN
    while time.time() < kkeut and 'SIHUM 끝' not in ilgi(lf): time.sleep(3)
    time.sleep(2); p.terminate()
    l = [re.sub(r'^.*?(\d\d:\d\d:\d\d)\.\d+ .*?SIHUM ', r'\1 ', x.strip()) for x in ilgi(lf).splitlines() if 'SIHUM' in x]
    nuri = [x for x in ilgi('/tmp/tx.log')[n0:].splitlines() if x]
    dap = [x for x in l if ' 나: ' not in x and '예매[' not in x and '보이스오버로' not in x]
    j, mot = 0, None
    for w in na:
        while j < len(dap) and not re.search(w, dap[j]): j += 1
        if j >= len(dap): mot = w; break
        j += 1
    nappeun = [x for x in dap + nuri for w in NEVER + an if re.search(w, x)]
    nun = sum('nureum' in x for x in nuri); gg = not any('끝' == x.split(' ', 1)[-1] for x in l)
    dwem = mot is None and not nappeun and nun == su and not gg
    print(f'GYEOLGWA {"됨" if dwem else "안됨"} {ireum}' + ('' if dwem else f' | 안 나온 것: {mot} | 나오면 안 되는 것: {nappeun[:2]} | 눌린 수 {nun}, 맞는 수 {su}' + (' | 끝까지 가지 않음' if gg else '')), flush=True)
    if not dwem: silpae.append(ireum)
    print('\n'.join('   ' + x[:230] for x in l + nuri), flush=True)
print('GYEOLGWA 몫', mok, '안 된 것', len(silpae), silpae)
sys.exit(1 if silpae else 0)
