# 시험용 가짜 녹음 — 진짜 녹음이 오기 전에 기르기 틀이 끝까지 도는지 보려고(사람 목소리 아님)
import numpy as np, wave, pathlib, sys
SR = 16000
rng = np.random.default_rng(1)
def eumjeol(f0, F, dur):
    t = np.arange(int(SR * dur)) / SR
    x = np.zeros_like(t)
    for h in range(1, 25):
        fh = f0 * h
        a = sum(np.exp(-((fh - Fi) / 120) ** 2) for Fi in F)
        x += a * np.sin(2 * np.pi * fh * t)
    env = np.minimum(1, np.minimum(t / 0.02, (dur - t) / 0.03))
    return x * env
MAL = {
 'hai': [((800, 1200), .18), ((300, 2300), .14), ((300, 2200), .16), ((400, 1300), .2)],
 'gilnuna': [((300, 2300), .16), ((400, 1300), .2), ((800, 1300), .22)],
 'd1': [((800, 1200), .18), ((300, 2300), .14), ((300, 2200), .16), ((500, 900), .2)],
 'd2': [((300, 2300), .16), ((600, 1000), .2)],
 'd3': [((500, 1700), .2), ((700, 1100), .25)],
}
def mal(k):
    f0 = rng.uniform(100, 140); out = []
    for F, d in MAL[k]:
        out.append(eumjeol(f0 * rng.uniform(.95, 1.05), [Fi * rng.uniform(.95, 1.05) for Fi in F], d * rng.uniform(.85, 1.15)))
        out.append(np.zeros(int(SR * rng.uniform(.01, .04))))
    return np.concatenate(out)
def ssugi(p, x):
    y = np.zeros(SR * 2); o = int(rng.uniform(.1, .6) * SR); n = min(len(x), len(y) - o); y[o:o + n] = x[:n] * 0.2
    y += rng.normal(0, 0.003, len(y))
    with wave.open(str(p), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(y, -1, 1) * 32767).astype('<i2').tobytes())
d = pathlib.Path(sys.argv[1]); d.mkdir(parents=True, exist_ok=True)
B = int(sys.argv[2]) if len(sys.argv) > 2 else 1   # 몇 배로
for i in range(30 * B): ssugi(d / f'hai_{i:03d}_0.wav', mal('hai'))
for i in range(30 * B): ssugi(d / f'gilnuna_{i:03d}_0.wav', mal('gilnuna'))
for i in range(20 * B): ssugi(d / f'dareun_{i:03d}_0.wav', mal(['d1', 'd2', 'd3'][i % 3]))
for i in range(10 * B): ssugi(d / f'joyong_{i:03d}_0.wav', np.zeros(1))
print(f'가짜 녹음 {90 * B}개')
