# 길눈 부름말 감지기 — 소리 특징(로그 멜) 잣대. 폰(Gilnun/BureumGamji.swift)과 한 줄 한 줄 똑같아야 함.
# 2.515.0 빌드 5 (261222, 대클, 이사장님 승인 「그래.. 해보자」)
#   16kHz 한 줄 · 25ms 창(400) · 10ms 걸음(160) · 한 창 · FFT 512 · 멜 40칸(60~7600Hz, HTK) · log(힘 + 1e-6)
#   1초 = 98칸. 감지기는 마지막 98칸을 보고 「없음 / 하이 길눈 / 길눈아」를 가름.
import numpy as np

SR = 16000; CHANG = 400; GEOREUM = 160; NFFT = 512; MEL = 40; FMIN = 60.0; FMAX = 7600.0; KAN = 98

def _hz2mel(f): return 2595.0 * np.log10(1.0 + f / 700.0)
def _mel2hz(m): return 700.0 * (10 ** (m / 2595.0) - 1.0)

def mel_teul():
    m = np.linspace(_hz2mel(FMIN), _hz2mel(FMAX), MEL + 2)
    hz = _mel2hz(m)
    b = hz * NFFT / SR            # 소수 칸(삼각형을 칸 사이에서도 바르게)
    w = np.zeros((MEL, NFFT // 2 + 1), np.float32)
    for i in range(MEL):
        l, c, r = b[i], b[i + 1], b[i + 2]
        for k in range(NFFT // 2 + 1):
            if l < k < c: w[i, k] = (k - l) / (c - l)
            elif c <= k < r: w[i, k] = (r - k) / (r - c)
    return w

HAN = (0.5 - 0.5 * np.cos(2 * np.pi * np.arange(CHANG) / CHANG)).astype(np.float32)   # 주기 한 창(폰도 같음)
MELW = mel_teul()

def teukjing(x):
    """x: float32 16kHz → (칸 수, 40) 로그 멜"""
    x = np.asarray(x, np.float32)
    n = 1 + (len(x) - CHANG) // GEOREUM if len(x) >= CHANG else 0
    if n <= 0: return np.zeros((0, MEL), np.float32)
    idx = np.arange(CHANG)[None, :] + GEOREUM * np.arange(n)[:, None]
    f = x[idx] * HAN
    s = np.fft.rfft(f, NFFT)
    p = (s.real ** 2 + s.imag ** 2).astype(np.float32)
    return np.log(p @ MELW.T + 1e-6).astype(np.float32)

def wav_ilgi(p):
    import wave
    with wave.open(str(p), 'rb') as w:
        assert w.getframerate() == SR and w.getnchannels() == 1 and w.getsampwidth() == 2, p
        return np.frombuffer(w.readframes(w.getnframes()), '<i2').astype(np.float32) / 32767.0
