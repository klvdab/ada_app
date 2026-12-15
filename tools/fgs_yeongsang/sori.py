# LVD 송출 선언 동영상에 소리 입히기 (대클 261207, 이사장님 지시 「목소리도 나고 음향도 넣었어야지」)
# 길눈 사용법 동영상과 같은 목소리 셋(tools/sayong/make.py): 안내(남자), 낭독기(여자, 단추 읽기 + 따닥 소리), 앱이 하는 말(다른 여자)
# 장면마다 말이 화면보다 길면 그 장면 마지막 그림을 멈춰 늘림. 자막(영어·한국어)은 장면마다 다시 입힘.
import sys, os, json, subprocess
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sayong'))
import numpy as np, soundfile as sf
from make import malsori, ttak, swim, SR, JEOMSU
D = sys.argv[1]; OUT = sys.argv[2]
sg = json.load(open(D + '/sigan.json', encoding='utf-8'))
cap, gil = sg['cap'], sg['gil']
N = lambda t: ('N', t); V = lambda t: ('V', t); G = lambda t: ('G', t); K = lambda b=1: ('K', b)
# 장면 0은 첫 자막 앞(첫 화면), 그다음은 자막 차례와 같음
DAEBON = [
    [N('사단법인 한국시각장애인현장영상해설협회.'), N('LVD 송출 앱입니다.')],
    [N('LVD 송출은 현장영상해설사가 공연장과 행사장에서 시각장애인 관람객에게 해설 방송을 보내는 앱입니다.'),
     N('이 앱이 화면 밖에서도 카메라와 마이크를 쓰는 까닭을 보여 드리겠습니다.')],
    [K(), V('무대 영상 녹화, 꺼짐, 누르면 켭니다, 단추'), K(2),
     G('무대 영상 녹화를 켰습니다. 방송을 시작하면 이 기기 뒤 카메라로 무대를 함께 녹화합니다.'),
     N('무대 영상 녹화를 켜 두면, 방송하는 동안 뒤 카메라로 무대를 녹화합니다. 이 영상은 해설 방송과 함께 남겨, 나중에 다시 보고 듣는 자료가 됩니다.')],
    [N('현장 방송을 시작합니다. 해설사의 목소리는 마이크로 나가고, 무대는 뒤 카메라로 녹화됩니다.'),
     N('이 시험 기기에는 행사장 공유기가 없어서, 공유기 확인만 건너뛰고 방송을 켰습니다.'),
     K(), V('비 와이 오 디 방송 중입니다. 듣는 분 영 명. 무대 영상, 녹화 중')],
    [N('이제 홈 단추를 눌러 앱 밖으로 나갑니다. 해설사가 폰을 세워 두고 다른 일을 하거나 화면이 꺼져도, 방송과 녹화는 끊기지 않고 이어집니다.')],
    [N('알림 칸을 내려 보면, LVD 송출 중 알림이 떠 있습니다. 화면 맨 위에는 카메라와 마이크를 쓰고 있다는 초록 표시가 켜져 있습니다.'),
     K(), V('LVD 송출, LVD 송출 중, 듣는 분 영 명')],
    [N('앱으로 돌아오면, 무대 영상 녹화와 해설 방송이 그대로 이어지고 있습니다.')],
    [K(), V('현장 방송 멈추기, 단추'), K(2), V('한 번 더 누르면 방송을 멈춥니다'), K(2), G('방송을 멈추었습니다.'),
     N('방송을 멈추면 카메라와 마이크를 곧바로 놓습니다. 사용자가 시작하고 멈추는 동안에만 카메라와 마이크를 씁니다.')],
]
def sori(jul):
    jul = [(k, t.replace('LVD', '엘 브이 디') if isinstance(t, str) else t) for k, t in jul]
    out = []
    for k, t in jul:
        if k == 'K': out.append(ttak(t)); continue
        out += [malsori(k, t), swim(0.35)]
    return np.concatenate(out) if out else swim(0.5)
ggeut = [0.0] + [c[0] for c in cap] + [gil]
jamak = [None] + [(c[1], c[2]) for c in cap]
os.makedirs(D + '/jo', exist_ok=True)
mok = []
for i in range(len(ggeut) - 1):
    a, b = ggeut[i], ggeut[i + 1]
    x = sori(DAEBON[i]) if i < len(DAEBON) else swim(0.5)
    dur = max(b - a, len(x) / SR + 0.6)
    w = f'{D}/jo/{i:02d}.wav'; sf.write(w, np.concatenate([x, swim(dur - len(x) / SR)]), SR)
    ass = f'{D}/jo/{i:02d}.ass'
    with open(ass, 'w', encoding='utf-8') as f:
        f.write('[Script Info]\nScriptType: v4.00+\nPlayResX: 1080\nPlayResY: 2400\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n')
        f.write('Style: J,Noto Sans CJK KR,62,&H00FFFFFF,&H00FFFFFF,&H00000000,&HB0000000,0,0,0,0,100,100,0,0,3,2,0,2,40,40,120,1\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n')
        if jamak[i]: f.write(f'Dialogue: 0,0:00:00.00,9:00:00.00,J,,0,0,0,,{jamak[i][0]}\\N{jamak[i][1]}\n')
    v = f'{D}/jo/{i:02d}.mp4'
    pad = max(0.0, dur - (b - a))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-ss', f'{a:.3f}', '-t', f'{b - a:.3f}', '-i', D + '/won.mp4', '-i', w,
                    '-vf', f'scale=1080:2400,fps=30,tpad=stop_mode=clone:stop_duration={pad:.3f},ass={ass}',
                    '-map', '0:v', '-map', '1:a', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '26', '-preset', 'veryfast',
                    '-c:a', 'aac', '-b:a', '128k', '-ar', '44100', '-t', f'{dur:.3f}', v], check=True)
    mok.append(v); print('장면', i, round(b - a, 1), '→', round(dur, 1), flush=True)
open(D + '/jo/mok.txt', 'w').write(''.join(f"file '{m}'\n" for m in mok))
subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'concat', '-safe', '0', '-i', D + '/jo/mok.txt', '-c', 'copy', OUT], check=True)
for j in JEOMSU: print('말소리 점검', j)
print('다 됨', OUT)
