# 길눈 부름말 감지기 기르기 — 2.515.0 빌드 5 (261222, 대클, 이사장님 승인 「그래.. 해보자」 · 목표 「메타보다 더 빠르게 0.1초로」)
#   쓰는 법: python3 gireugi.py <녹음 폴더(폰 「녹음한 것 보내기」 zip 을 푼 곳, 여럿이면 여러 개)> --nae gamji.json
#   녹음 이름: hai_* · gilnuna_* · dareun_* · joyong_* .wav (16kHz 한 줄 16비트, 폰 BureumNokeum.swift)
#   1) 녹음마다 말소리 자리를 찾아, 말이 끝난 바로 뒤(0~0.2초)에 끝나는 1초 창을 「부름」, 말이 아직 덜 된 창과 다른 말·둘레 소리는 「없음」
#   2) 둘레 소리 섞기·크기·빠르기 흔들기로 늘려 기름
#   3) 따로 떼어 둔 녹음으로 폰과 똑같이 0.03초마다 돌려 보아 「말이 끝나고 몇 밀리초 만에 알아들었나」, 「다른 말에 잘못 부른 수」를 셈
#   4) 감지기(무게)를 폰이 읽는 JSON 하나로 냄 — 폰 Gilnun/BureumGamji.swift 와 같은 셈
import argparse, json, pathlib, random, sys, time
import numpy as np
import torch, torch.nn as nn
import teukjing as T

GALLAE = ['eopseum', 'hai', 'gilnuna']
GEOREUM_PAN = 3          # 폰은 3칸(0.03초)마다 감지기를 돌림
DWI_KAN = 25             # 말이 끝난 뒤 이만큼(0.25초) 안에 끝나는 창까지 「부름」
DWI_SIJAK = 5            # 261222 헷갈리는 말 시험 뒤: 말 끝 0.05초 뒤부터 「부름」 — 말이 끝났음(조용해짐)을 보고 부르게.
                         #   전에는 말이 끝나기 전에도 불러 「길눈이」·「하이 길눈이」·끝만 다른 말에 거의 다 잘못 불렀음
AP_BIUM = 3              # 말 끝 3칸 뒤~5칸 앞은 가르치지 않음. 말 끝+2칸까지는 「없음」(말 중간에 부르지 않게)

torch.set_num_threads(2)
torch.set_flush_denormal(True)   # 아주 작은 수 셈이 느려져 돌림마다 길어지던 것(261222 진단)

class Gamji(nn.Module):
    """1차원 합성곱 셋(넓어지는 간격) → 시간 전체에서 가장 큰 값 → 셋 가름. 폰 BureumGamji.swift 와 같은 모양"""
    def __init__(s, c=64):
        super().__init__()
        s.c1 = nn.Conv1d(T.MEL, c, 5, dilation=1)
        s.c2 = nn.Conv1d(c, c, 5, dilation=2)
        s.c3 = nn.Conv1d(c, c, 5, dilation=4)
        s.d = nn.Linear(c, len(GALLAE))
    def forward(s, x):            # x: (묶음, 40, 98)
        x = torch.relu(s.c1(x)); x = torch.relu(s.c2(x)); x = torch.relu(s.c3(x))
        return s.d(x.max(dim=2).values)

def gallae(p):
    k = p.name.split('_')[0]
    return k if k in ('hai', 'gilnuna', 'dareun', 'joyong', 'malsori') else None   # malsori: 여러 사람의 보통 말(제로스 한국어 등, 부르는 말 아님)

def mal_jari(f):
    """로그 멜에서 말소리 칸의 처음·끝 — 녹음 자체(덧붙인 앞뒤 없이)의 조용한 바닥보다 뚜렷이 큰 곳.
    261222 진단: 앞뒤에 0(완전 무음)을 붙인 채 찾아 바닥이 너무 낮게 잡혀, 녹음 전체가 말로 잡히던 것(모든 녹음이 49~249칸)을 고침"""
    e = f.mean(axis=1)
    badak = np.percentile(e, 20)
    keun = e > badak + max(1.0, 0.35 * (np.percentile(e, 98) - badak))
    i = np.where(keun)[0]
    if len(i) == 0: return None
    return int(i[0]), int(i[-1])

def dulle(n, sori_badak, x, rng):
    """덧붙일 둘레 소리 n개 — 폰 마이크는 완전 무음을 주지 않으므로 0 대신 둘레 소리 녹음(없으면 이 녹음의 조용한 크기의 잡음)"""
    if sori_badak:
        b = sori_badak[rng.integers(len(sori_badak))]
        b = np.tile(b, n // len(b) + 1); o = rng.integers(0, len(b) - n + 1)
        return b[o:o + n].astype(np.float32)
    q = np.percentile(np.abs(x), 20) + 1e-4
    return rng.normal(0, q, n).astype(np.float32)

def neullim(x, sori_badak, rng):
    """크기·빠르기를 흔들고 둘레 소리를 섞음"""
    if rng.random() < 0.7:
        r = rng.uniform(0.92, 1.08)
        n = int(len(x) / r); x = np.interp(np.arange(n) * r, np.arange(len(x)), x).astype(np.float32)
    x = x * rng.uniform(0.3, 2.0)
    if rng.random() < 0.85:
        if sori_badak and rng.random() < 0.5:
            b = sori_badak[rng.integers(len(sori_badak))]
            if len(b) < len(x): b = np.tile(b, len(x) // len(b) + 1)
            o = rng.integers(0, len(b) - len(x) + 1); b = b[o:o + len(x)]
        else:
            b = sikkeureom(len(x), rng)   # 261222 시끄러운 곳(넓은 잡음·웅성거림) — 조용한 둘레 소리만으로는 0~10dB 에서 많이 틀렸음
        snr = rng.uniform(0, 30)
        pp = np.mean(x ** 2) + 1e-9; pb = np.mean(b ** 2) + 1e-9
        x = x + b * np.sqrt(pp / pb / (10 ** (snr / 10)))
    return np.clip(x, -1, 1).astype(np.float32)

WUNGSEONG = []   # 웅성거림 재료 — 다른 말·부름말 녹음을 겹쳐 씀(main 에서 채움)

def sikkeureom(n, rng):
    """넓은 잡음(높낮이를 흔든) 또는 웅성거림(녹음 여럿 겹침)"""
    if WUNGSEONG and rng.random() < 0.6:
        x = np.zeros(n, np.float32)
        for _ in range(rng.integers(3, 7)):
            w = WUNGSEONG[rng.integers(len(WUNGSEONG))]; o = rng.integers(-len(w) // 2, n)
            a0, b0 = max(0, o), min(n, o + len(w)); x[a0:b0] += w[a0 - o:b0 - o] * rng.uniform(0.3, 1)
        return x
    x = rng.normal(0, 1, n).astype(np.float32)
    if rng.random() < 0.5: x = np.cumsum(x) * 0.05; x -= np.convolve(x, np.ones(400) / 400, 'same')   # 낮은 소리 많은 잡음
    return x.astype(np.float32)

def chang_mandeulgi(x, k, rng, sori_badak=None):
    """한 녹음에서 (창, 갈래) 들 — 말 자리는 덧붙이기 전 녹음에서 찾고 칸을 밀어 맞춤"""
    j0 = mal_jari(T.teukjing(x)) if k in ('hai', 'gilnuna') else None
    ap = T.GEOREUM * int(rng.uniform(0.3, 0.9) * T.SR / T.GEOREUM)   # 칸 크기의 배수 — 칸이 꼭 맞게 밀림
    x = np.concatenate([dulle(ap, sori_badak, x, rng), x, dulle(ap // 2, sori_badak, x, rng)])
    f = T.teukjing(x)
    X, Y = [], []
    if len(f) < T.KAN: return X, Y
    if k in ('hai', 'gilnuna'):
        if j0 is None: return X, Y
        s, e = j0[0] + ap // T.GEOREUM, j0[1] + ap // T.GEOREUM
        g = GALLAE.index(k)
        for end in range(T.KAN, len(f) + 1, 2):
            last = end - 1
            if e + DWI_SIJAK <= last <= e + DWI_KAN: X.append(f[end - T.KAN:end]); Y.append(g)
            elif last < e + AP_BIUM or last > e + T.KAN - 10: X.append(f[end - T.KAN:end]); Y.append(0)
    elif k == 'malsori':
        # 긴 문장은 한 번에 3초쯤만 떼어 씀(돌림마다 다른 곳) — 창이 너무 많아지지 않게
        n = min(len(f), 300); o = int(rng.integers(0, len(f) - n + 1))
        for end in range(o + T.KAN, o + n + 1, 4):
            X.append(f[end - T.KAN:end]); Y.append(0)
    else:
        for end in range(T.KAN, len(f) + 1, 4):
            X.append(f[end - T.KAN:end]); Y.append(0)
    return X, Y

def mojip(dirs):
    l = []
    for d in dirs:
        for p in sorted(pathlib.Path(d).rglob('*.wav')):
            k = gallae(p)
            if k: l.append((p, k))
    return l

def heullyeo_bogi(model, mn, sd, x, kijun, yeonsok=2):
    """폰처럼 0.03초마다 돌림 → 처음 부른 칸(없으면 None)과 갈래"""
    f = ((T.teukjing(x) - mn) / sd).astype(np.float32)
    if len(f) < T.KAN: return None, None
    ends = list(range(T.KAN, len(f) + 1, GEOREUM_PAN))
    W = np.stack([f[e - T.KAN:e].T for e in ends])
    with torch.no_grad():
        p = torch.softmax(model(torch.from_numpy(W)), dim=1).numpy()
    n = 0; last = 0
    heullyeo_bogi.choedae = float(p[:, 1:].max()), GALLAE[int(p[:, 1:].max(0).argmax()) + 1]
    for i, e in enumerate(ends):
        g = int(p[i, 1:].argmax()) + 1
        if p[i, g] >= kijun and (n == 0 or g == last): n += 1; last = g
        else: n = 0
        if n >= yeonsok: return e - 1, GALLAE[last]
    return None, None

def main():
    a = argparse.ArgumentParser()
    a.add_argument('dirs', nargs='+'); a.add_argument('--nae', default='gamji.json')
    a.add_argument('--doldae', type=int, default=40); a.add_argument('--neullim', type=int, default=2)
    a.add_argument('--gajja', action='store_true', help='가짜 녹음으로 기른 시험 감지기(폰은 대조만 하고 듣지 않음)')
    a.add_argument('--kijun', type=float, default=0.85); a.add_argument('--ssi', type=int, default=7)
    o = a.parse_args()
    rng = np.random.default_rng(o.ssi); random.seed(o.ssi); torch.manual_seed(o.ssi)
    l = mojip(o.dirs)
    su = {k: sum(1 for _, kk in l if kk == k) for k in ('hai', 'gilnuna', 'dareun', 'joyong', 'malsori')}
    print('녹음:', su)
    if su['hai'] + su['gilnuna'] == 0: sys.exit('부름말 녹음이 없습니다.')
    sori = {p: T.wav_ilgi(p) for p, _ in l}
    badak = [sori[p] for p, k in l if k == 'joyong']
    jinjja = [sori[p] for p, k in l if k == 'malsori']
    # 웅성거림은 진짜 사람 말이 있으면 그것으로(261222 — 가짜 목소리로만 웅성거림을 만들면 부름말과 너무 닮아 시험이 엉뚱해짐)
    WUNGSEONG[:] = jinjja if jinjja else [sori[p] for p, k in l if k in ('dareun', 'hai', 'gilnuna')]
    # 녹음 다섯에 하나는 시험용으로 떼어 둠(갈래마다)
    sihum = set()
    for k in su:
        ps = [p for p, kk in l if kk == k]; random.shuffle(ps)
        sihum |= set(ps[: max(1, len(ps) // 5)] if len(ps) >= 3 else [])
    gi = [(p, k) for p, k in l if p not in sihum]
    # 261222 진단: 늘린 창을 한꺼번에 담다가 메모리가 모자라 꺼짐(--neullim 14) → 돌림마다 새로 흔들어 만듦(메모리도 적고, 볼 때마다 다른 소리라 더 튼튼)
    def mandeulgi(beon):
        X, Y = [], []
        for p, k in gi:
            for r in range(beon if k in ('hai', 'gilnuna') else max(1, beon // 2)):
                xx = sori[p] if (r == 0 and rng.random() < 0.3) else neullim(sori[p], badak, rng)
                a_, b_ = chang_mandeulgi(xx, k, rng, badak); X += a_; Y += b_
        return np.stack(X).astype(np.float32), np.array(Y)
    X, Y = mandeulgi(2)
    mn = X.reshape(-1, T.MEL).mean(0).astype(np.float32); sd = (X.reshape(-1, T.MEL).std(0) + 1e-3).astype(np.float32)
    print('한 돌림 창:', len(Y), '갈래별', np.bincount(Y, minlength=3).tolist(), f'· 돌림 {o.doldae}번 × 흔들기 {o.neullim}번씩')
    m = Gamji()
    opt = torch.optim.Adam(m.parameters(), 2e-3, weight_decay=1e-4)
    sch = torch.optim.lr_scheduler.CosineAnnealingLR(opt, o.doldae)
    t0 = time.time()
    for ep in range(o.doldae):
        if ep > 0: X, Y = mandeulgi(o.neullim)
        w = torch.tensor([1.0 / max(1, (Y == i).sum()) for i in range(3)], dtype=torch.float32); w = w / w.sum() * 3
        lf = nn.CrossEntropyLoss(weight=w)
        Xn = torch.from_numpy(((X - mn) / sd).transpose(0, 2, 1).copy()); Yt = torch.from_numpy(Y); del X
        m.train(); perm = torch.randperm(len(Yt)); tot = 0
        for i in range(0, len(perm), 256):
            b = perm[i:i + 256]
            opt.zero_grad(); loss = lf(m(Xn[b]), Yt[b]); loss.backward(); opt.step(); tot += loss.item() * len(b)
        sch.step(); del Xn
        if ep % 5 == 4 or ep == o.doldae - 1: print(f'돌림 {ep + 1} 잃음 {tot / len(Yt):.4f} ({time.time() - t0:.0f}초)')
    m.eval()
    # 시험: 떼어 둔 녹음을 폰처럼 흘려 봄
    ppa, mot, teul, jal = [], 0, 0, 0
    malsoriJal, malsoriCho = 0, 0.0
    jinDan = []
    for p in sorted(sihum):
        k = gallae(p); j0 = mal_jari(T.teukjing(sori[p]))
        x = np.concatenate([dulle(8000, badak, sori[p], rng), sori[p], dulle(8000, badak, sori[p], rng)])
        at, g = heullyeo_bogi(m, mn, sd, x, o.kijun)
        cd, cg = heullyeo_bogi.choedae
        j = (j0[0] + 50, j0[1] + 50) if j0 else (0, 0)
        if k in ('hai', 'gilnuna'):
            if at is None: mot += 1; gyeol = '못 알아들음'
            elif g != k: teul += 1; gyeol = f'갈래 틀림({g})'
            else: ppa.append((at - j[1]) * 10); gyeol = f'{(at - j[1]) * 10}ms'
        elif k == 'malsori':
            # 긴 보통 말 — 한 번 부르고 끝내지 않고 끝까지 흘려 몇 번 잘못 부르는지 셈
            ss, nb = sori[p], 0
            while True:
                at2, g2 = heullyeo_bogi(m, mn, sd, ss, o.kijun)
                if at2 is None: break
                nb += 1; ss = ss[(at2 + 150) * T.GEOREUM:]
                if len(ss) < T.SR: break
            malsoriJal += nb; malsoriCho += len(sori[p]) / T.SR
            if nb: jinDan.append(f"  {p.name}: 보통 말에 잘못 부름 {nb}번")
            continue
        else:
            gyeol = f'잘못 부름({g})' if at is not None else '바르게 안 부름'
            if at is not None: jal += 1
        jinDan.append(f'  {p.name}: {gyeol} · 가장 높은 값 {cd:.2f}({cg}) · 말 자리 {j}')
    print('진단(시험 녹음 하나하나):'); print('\n'.join(jinDan))
    torch.save({'m': m.state_dict(), 'mn': mn, 'sd': sd}, str(pathlib.Path(o.nae).with_suffix('.pt')))
    so = {k: sum(1 for p in sihum if gallae(p) == k) for k in su}
    print('시험 녹음:', so)
    if ppa: print(f'빠르기(말 끝 → 알아들음): 가운데 {int(np.median(ppa))}ms · 가장 느림 {int(max(ppa))}ms · 가장 빠름 {int(min(ppa))}ms')
    print(f'못 알아들음 {mot} · 갈래 틀림 {teul} · 다른 말·둘레 소리에 잘못 부름 {jal}')
    if malsoriCho: print(f'보통 말 {malsoriCho / 60:.1f}분 동안 잘못 부름 {malsoriJal}번 — 한 시간에 {malsoriJal / malsoriCho * 3600:.1f}번 꼴')
    sd_ = {k: v.detach().numpy().astype(float).round(6).tolist() for k, v in m.state_dict().items()}
    out = {'pan': '1.0.0', 'mandeun': time.strftime('%Y-%m-%d %H:%M'), 'gallae': GALLAE,
           'teukjing': {'sr': T.SR, 'chang': T.CHANG, 'georeum': T.GEOREUM, 'nfft': T.NFFT, 'mel': T.MEL, 'fmin': T.FMIN, 'fmax': T.FMAX, 'kan': T.KAN},
           'mn': mn.round(6).tolist(), 'sd': sd.round(6).tolist(), 'kijun': o.kijun, 'yeonsok': 2, 'georeum_pan': GEOREUM_PAN,
           'muge': sd_, 'nokeum': su, 'sihum': {'ppareugi_ms': ppa, 'mot': mot, 'teul': teul, 'jalmot_bureum': jal,
                                                 'malsori_bun': round(malsoriCho / 60, 1), 'malsori_jal': malsoriJal}}
    # 폰에 넣을 모양으로 — 멜 판과 폰이 켤 때 스스로 대조할 시험 소리(시험 녹음 가운데 부름말 하나)를 붙임
    import pon_heullim as P
    sp = next((p for p in sorted(sihum) if gallae(p) in ('hai', 'gilnuna')), None)
    xs = np.concatenate([dulle(4000, badak, sori[sp], rng), sori[sp]])[:24000] if sp else np.zeros(16000, np.float32)
    out = P.pon_json(out, xs, gajja=bool(o.gajja))
    pathlib.Path(o.nae).write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':')))
    print('냄:', o.nae, f'{pathlib.Path(o.nae).stat().st_size // 1024}KB')

if __name__ == '__main__':
    main()
