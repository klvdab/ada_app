# 폰 셈 본보기 — Gilnun/BureumGamji.swift 가 하는 셈을 파이썬으로 한 줄 한 줄 그대로 옮긴 것(261222 대클)
#   칸이 하나 들어올 때마다 합성곱 세 층의 새 값만 셈(같은 값을 다시 셈하지 않음 → 폰 전지·열 걱정 없음).
#   gireugi.py 의 한꺼번에 셈(heullyeo_bogi)과 값이 같은지 이 파일로 대조하고, 같은 시험 소리를 JSON 에 넣어 폰이 켤 때 스스로 대조함.
import json, numpy as np
import teukjing as T

class PonGamji:
    def __init__(s, j):
        s.j = j; w = j['muge']
        s.mn = np.array(j['mn'], np.float32); s.sd = np.array(j['sd'], np.float32)
        s.W = [np.array(w[f'c{i}.weight'], np.float32).reshape(64, -1) for i in (1, 2, 3)]
        s.B = [np.array(w[f'c{i}.bias'], np.float32) for i in (1, 2, 3)]
        s.D = np.array(w['d.weight'], np.float32); s.DB = np.array(w['d.bias'], np.float32)
        s.melw = np.array(j['melw'], np.float32)
        s.han = (0.5 - 0.5 * np.cos(2 * np.pi * np.arange(T.CHANG) / T.CHANG)).astype(np.float32)
        k = np.arange(T.NFFT // 2 + 1)[:, None] * np.arange(T.CHANG)[None, :]
        s.COS = (np.cos(2 * np.pi * k / T.NFFT) * s.han).astype(np.float32)   # 창을 미리 곱해 둔 실수·허수 판
        s.SIN = (np.sin(2 * np.pi * k / T.NFFT) * s.han).astype(np.float32)
        s.sori = np.zeros(0, np.float32)
        s.f = []; s.h1 = []; s.h2 = []; s.h3 = []; s.kan = 0; s.yeonsok = 0; s.last = 0

    def kan_neoki(s, fr):
        """새 칸(정규화된 40칸) 하나 → 층마다 새 값 하나씩"""
        s.f.append(fr); s.kan += 1
        if len(s.f) >= 5:
            v = np.concatenate([np.stack(s.f[-5:]).T.reshape(-1)])        # [i*5+k] = 칸(t-4+k)의 i번째
            s.h1.append(np.maximum(s.W[0] @ v + s.B[0], 0))
        if len(s.h1) >= 9:
            v = np.stack(s.h1[-9::2]).T.reshape(-1)                           # 간격 2
            s.h2.append(np.maximum(s.W[1] @ v + s.B[1], 0))
        if len(s.h2) >= 17:
            v = np.stack(s.h2[-17::4]).T.reshape(-1)                          # 간격 4
            s.h3.append(np.maximum(s.W[2] @ v + s.B[2], 0))
        for a in (s.f, s.h1, s.h2, s.h3):
            if len(a) > 120: del a[:len(a) - 120]

    def pandan(s):
        """마지막 98칸 창의 셋 가름(소프트맥스) — 창이 다 차야 셈"""
        if s.kan < T.KAN: return None
        m = np.stack(s.h3[-(T.KAN - 28):]).max(0)
        z = s.D @ m + s.DB; z = np.exp(z - z.max()); return z / z.sum()

    def sori_neoki(s, x16):
        """16kHz 소리를 받아 칸을 만들고, 3칸마다 판단 → [(칸 번호, 확률)]"""
        s.sori = np.concatenate([s.sori, np.asarray(x16, np.float32)]); nae = []
        while len(s.sori) >= T.CHANG:
            fr = s.sori[:T.CHANG]
            re = s.COS @ fr; im = s.SIN @ fr
            p = re * re + im * im
            lm = np.log(s.melw @ p + 1e-6)
            s.kan_neoki(((lm - s.mn) / s.sd).astype(np.float32))
            s.sori = s.sori[T.GEOREUM:]
            if s.kan >= T.KAN and (s.kan - T.KAN) % s.j['georeum_pan'] == 0:
                nae.append((s.kan - 1, s.pandan()))
        return nae

if __name__ == '__main__':
    import sys, torch, gireugi as G
    j = json.load(open(sys.argv[1])); x = T.wav_ilgi(sys.argv[2])
    x = np.concatenate([np.random.default_rng(0).normal(0, .003, 8000).astype(np.float32), x])
    pg = PonGamji(j); out = []
    for i in range(0, len(x), 777): out += pg.sori_neoki(x[i:i + 777])           # 폰처럼 들쭉날쭉한 조각으로
    m = G.Gamji(); m.load_state_dict({k: torch.tensor(v) for k, v in j['muge'].items()}); m.eval()
    mn = np.array(j['mn'], np.float32); sd = np.array(j['sd'], np.float32)
    f = ((T.teukjing(x) - mn) / sd).astype(np.float32)
    ends = list(range(T.KAN, len(f) + 1, 3))
    with torch.no_grad(): p = torch.softmax(m(torch.from_numpy(np.stack([f[e - T.KAN:e].T for e in ends]))), 1).numpy()
    d = max(abs(a[1] - b).max() for a, b in zip(out, p))
    print(f'판단 {len(out)}번 / 한꺼번에 {len(p)}번 · 칸 번호 같음 {[a[0] for a in out] == [e - 1 for e in ends]} · 가장 큰 값 차이 {d:.2e}')

def jachegeomsa_mandeulgi(j, x16):
    """폰이 켤 때 스스로 대조할 시험 소리(16비트)와 이 본보기가 낸 값 — JSON 에 넣음"""
    q = np.clip(np.round(np.asarray(x16, np.float32) * 32767), -32768, 32767).astype('<i2')
    x = q.astype(np.float32) / 32767.0
    pg = PonGamji(j); out = []
    for i in range(0, len(x), 777): out += pg.sori_neoki(x[i:i + 777])
    import base64
    return {'sori_b64': base64.b64encode(q.tobytes()).decode(), 'jogak': 777,
            'kan': [int(a[0]) for a in out], 'hwakryul': [[round(float(v), 6) for v in a[1]] for a in out], 'heoyong': 1e-3}

def pon_json(j, x16, gajja=False):
    """폰에 넣을 JSON — 멜 판과 스스로 대조할 시험을 덧붙임"""
    j = dict(j); j['melw'] = T.MELW.round(7).tolist(); j['gajja'] = gajja
    j['jachegeomsa'] = jachegeomsa_mandeulgi(j, x16)
    return j
