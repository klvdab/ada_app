# 헷갈리는 말 시험(261222 대클, 이사장님 「1」) — 부름말과 앞은 같고 끝만 다른 가짜 말에 감지기가 잘못 부르는지,
#   부른다면 말이 갈라지는 곳보다 얼마나 앞서 부르는지 셈. 시끄러운 둘레 소리(소리 크기 차 0~10dB)도 섞어 봄.
#   쓰는 법: python3 geunjeop_sihum.py <감지기.pt> [기준]
import sys, numpy as np, torch
import gajja_nokeum as G0, teukjing as T, gireugi as G

rng = np.random.default_rng(99)
A, B, C_, D = ((800, 1200), .18), ((300, 2300), .14), ((300, 2200), .16), ((400, 1300), .2)
GB, GD, GA = ((300, 2300), .16), ((400, 1300), .2), ((800, 1300), .22)
def moyang(F, a): return (tuple(f * a for f in F[0]), F[1])
MOK = {   # 이름: (음절들, 부르는 말인가)
  'hai(바름)': ([A, B, C_, D], 'hai'),
  'gilnuna(바름)': ([GB, GD, GA], 'gilnuna'),
  '하이길눈이(토씨)': ([A, B, C_, D, ((300, 2300), .2)], None),
  '하이 길(덜 됨)': ([A, B, C_], None),
  '하이+끝 10% 다름': ([A, B, C_, moyang(D, 1.10)], None),
  '하이+끝 25% 다름': ([A, B, C_, moyang(D, 1.25)], None),
  '하이+끝 50% 다름': ([A, B, C_, moyang(D, 1.5)], None),
  '길눈(아 없음)': ([GB, GD], None),
  '길눈이(토씨)': ([GB, GD, ((300, 2300), .2)], None),
  '길눈+끝 25% 다름': ([GB, GD, moyang(GA, 1.25)], None),
}
def mandeul(eum):
    f0 = rng.uniform(100, 140); out = []
    for F, d in eum:
        out.append(G0.eumjeol(f0 * rng.uniform(.95, 1.05), [Fi * rng.uniform(.95, 1.05) for Fi in F], d * rng.uniform(.85, 1.15)))
        out.append(np.zeros(int(16000 * rng.uniform(.01, .04))))
    return np.concatenate(out)
JONG = sys.argv[3] if len(sys.argv) > 3 else 'wungseong'   # wungseong: 헷갈리는 말로 웅성거림(가장 어려움) / jabeum: 차·지하철 같은 넓은 잡음
import os, pathlib
JINJJA = [T.wav_ilgi(p) for p in sorted(pathlib.Path(os.environ.get('MALSORI', '/home/claude/data_zeroth/sihum')).glob('*.wav'))] if JONG == 'jinjja' else []
def sikkeureom(n):
    if JONG == 'jinjja':   # 진짜 사람 말 여럿(기를 때 쓰지 않은 사람·문장)으로 웅성거림
        x = np.zeros(n, np.float32)
        for _ in range(rng.integers(3, 6)):
            w = JINJJA[rng.integers(len(JINJJA))]; o = rng.integers(0, max(1, len(w) - n)); w = w[o:o + n]
            x[:len(w)] += w * rng.uniform(0.5, 1)
        return x
    if JONG == 'jabeum':
        x = rng.normal(0, 1, n)
        if rng.random() < 0.6: x = np.cumsum(x) * 0.05; x -= np.convolve(x, np.ones(400) / 400, 'same')   # 낮은 소리 많은 잡음(차·지하철)
        return (x * (1 + 0.5 * np.sin(np.arange(n) / 16000 * 2 * np.pi * rng.uniform(.2, 2)))).astype(np.float32)
    # 왁자지껄(가짜 말 여럿을 겹침) + 넓은 잡음
    x = rng.normal(0, 1, n) * 0.3
    for _ in range(4):
        k = list(MOK.values())[rng.integers(2, len(MOK))][0]; m = mandeul(k); o = rng.integers(0, max(1, n - len(m)))
        x[o:o + len(m)] += m[: n - o]
    return x.astype(np.float32)

ck = torch.load(sys.argv[1], weights_only=False); m = G.Gamji(); m.load_state_dict(ck['m']); m.eval()
mn, sd = ck['mn'], ck['sd']; kijun = float(sys.argv[2]) if len(sys.argv) > 2 else 0.85
N = 30
for snr in (None, 10, 5, 0):
    print(f'== [{JONG}] 둘레 소리 {"조용함" if snr is None else f"말보다 {snr}dB 작음"}')
    for ireum, (eum, gidae) in MOK.items():
        bu, teul, ppa = 0, 0, []
        for _ in range(N):
            w = mandeul(eum) * 0.2
            x = np.concatenate([np.zeros(8000), w, np.zeros(8000)])
            x = (x + rng.normal(0, .003, len(x))).astype(np.float32)   # 261222 진단: 말 사이 틈이 완전 무음이던 시험 소리를 고침(폰 마이크는 늘 잡음이 있음)
            if snr is not None:
                b = sikkeureom(len(x)); pw = np.mean(w ** 2); pb = np.mean(b ** 2)
                x = x + b * np.sqrt(pw / pb / 10 ** (snr / 10))
            at, g = G.heullyeo_bogi(m, mn, sd, x, kijun)
            kkeut = (8000 + len(w)) // 160
            if at is not None:
                bu += 1; ppa.append((at - kkeut) * 10)
                if gidae and g != gidae: teul += 1
        if gidae: print(f'  {ireum}: 알아들음 {bu - teul}/{N}' + (f' · 갈래 틀림 {teul}' if teul else '') + (f' · 말 끝 기준 가운데 {int(np.median(ppa))}ms' if ppa else ''))
        else: print(f'  {ireum}: 잘못 부름 {bu}/{N}' + (f' · 말 끝 기준 가운데 {int(np.median(ppa))}ms' if ppa else ''))
