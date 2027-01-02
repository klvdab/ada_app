# 비행기 결제 경우를 차례로 돌려 앱이 한 말과 결제 단추가 눌린 수를 맞대어 봄 — 쓰는 법: dolligi.py 기계 앱이름 몫 모두 (270102 저녁: 물음 한 번만 고친 뒤 모두 다시)
import os, re, subprocess, sys, time, urllib.request
sys.path.insert(0, os.path.dirname(__file__))
from kyeong import K, NEVER
U, BID, mok, modu = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4])
KAN, silpae = 13, []
def ilgi(f): return open(f, encoding='utf-8', errors='replace').read()
for i, (ireum, mo, kadeu, bonin, mal, na, an, su) in enumerate(K):
    if i % modu != mok: continue
    urllib.request.urlopen('http://localhost:8124/kyeong?x=' + mo).read()
    e = dict(os.environ, SIMCTL_CHILD_SIHUM_MAL=mal, SIMCTL_CHILD_SIHUM_KAN=str(KAN), SIMCTL_CHILD_SIHUM_YB=kadeu, SIMCTL_CHILD_SIHUM_YB_BONIN=str(bonin), SIMCTL_CHILD_SIHUM_YB_NURI='http://localhost:8124/domair/domairCreate.lts')
    n0, lf = len(ilgi('/tmp/yb.log')), f'/tmp/y{i}.log'
    subprocess.run(['xcrun', 'simctl', 'terminate', U, BID], capture_output=True)
    p = subprocess.Popen(['xcrun', 'simctl', 'launch', '--console-pty', U, BID, '-AppleLanguages', '(ko)', '-AppleLocale', 'ko_KR'], stdout=open(lf, 'wb'), stderr=subprocess.STDOUT, env=e)
    kkeut = time.time() + 240 + (mal.count('|') + 1) * KAN
    while time.time() < kkeut and 'SIHUM 끝' not in ilgi(lf): time.sleep(3)
    time.sleep(2); p.terminate()
    l = [re.sub(r'^.*?(\d\d:\d\d:\d\d)\.\d+ .*?SIHUM ', r'\1 ', x.strip()) for x in ilgi(lf).splitlines() if 'SIHUM' in x]
    nuri = [x for x in ilgi('/tmp/yb.log')[n0:].splitlines() if x]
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
