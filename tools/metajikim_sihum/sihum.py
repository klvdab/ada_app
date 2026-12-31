# 메타 안경 연결 지킴이 흉내 시험(2.515.0 빌드 7, 대클) — Gilnun/MetaJikim.swift 와 같은 셈을 옮겨 12-23 실제 형편을 넣어 봄
import re
class J:
    def __init__(s): s.g=s.d=s.a=s.m=s.b=0
    def sil(s):
        s.g=s.a=s.m=s.b=0; s.d+=1
        if s.d>4: s.d=0; return 'pogi'
        return ('dasi',[1,2,4,6][s.d-1])
    def cho(s,jang,beo=False,meom=False,anim=False,jjak=False):
        s.b=s.b+1 if beo and (99 if jang is None else jang)>3 else 0
        if s.b>=3: s.b=0; return 'beoseum'
        if anim or jjak or s.b>0: return None
        if jang is None:
            s.g+=1
            if s.g>=40: return s.sil()
            return 'sori' if s.g%3==0 else None
        if meom:
            s.m+=1
            if s.m in(3,9,18): return 'ieo'
            return s.sil() if s.m>=30 else None
        s.m=0
        if jang>5: return s.sil()
        s.a+=1
        if s.a>=20: s.d=0
        return None
def an(z):
    z=z.lower().replace(' ','').replace(',','')
    for m in ["메타","매타","매탄","메탄","멧타","메탈","매탈","메따","매따","메다","매트","메트","meta","레이밴","레이벤"]:
        if m in z:
            i=z.index(m); d=z[i+len(m):]
            for p in [r"^[의은는이가]?[0-9]*0{8,}", r"^[의은는이가]?(환경|안녕|안경|않경|만경|[0-9]*경|일경)"]:
                k=re.search(p,d)
                if k: return z[:i]+"메타안경"+d[k.end():]
            return z
    return z
def run(name,f,want):
    j=J(); r=[]
    for t in range(1,400):
        h=j.cho(**f(t))
        if h and h!='sori': r.append((t,h)); 
        if h in('pogi','beoseum') : break
        if len(r)>=6: break
    ok=want(r); print('맞음' if ok else '틀림',name,r[:6]); return ok
A=[]
A.append(run('18시 7분: 60초 보다가 멎음 → 6~7초 안에 다시',lambda t:dict(jang=0.1 if t<=60 else t-60),lambda r:r[0][0]<=67 and r[0][1]==('dasi',1)))
A.append(run('14시 9분·17시 52분: 23초 뒤 첫 장면 → 끊지 않음',lambda t:dict(jang=None if t<23 else .1),lambda r:r==[]))
A.append(run('묻는 창에 50초 만에 답하심 → 끊지 않음',lambda t:dict(jang=None if t<70 else .1,anim=5<t<55),lambda r:r==[]))
A.append(run('짝 숫자를 60초 보여 드림 → 끊지 않음',lambda t:dict(jang=None if t<75 else .1,jjak=5<t<66),lambda r:r==[]))
A.append(run('안경을 벗으심 → 5~8초에 쉼',lambda t:dict(jang=.1 if t<30 else t-30,beo=t>=30),lambda r:r and r[-1][1]=='beoseum' and r[-1][0]<=37))
A.append(run('옆을 건드려 잠깐 멈춤 → 3초 뒤 이어 가기, 5초에 다시 보임 → 끊지 않음',lambda t:dict(jang=.1 if t<30 or t>=35 else t-30,meom=30<=t<35),lambda r:r==[(32,'ieo')]))
A.append(run('이어 가기가 안 들으면 30초 뒤 다시 연결',lambda t:dict(jang=.1 if t<30 else t-30,meom=t>=30),lambda r:[x[1] for x in r[:3]]==['ieo']*3 and r[3]==(59,('dasi',1))))
A.append(run('한 번도 안 됨 → 네 번 뒤 폰 카메라',lambda t:dict(jang=None),lambda r:len(r)==5 and r[-1][1]=='pogi'))
A.append(run('1초 안팎 출렁임 → 그대로',lambda t:dict(jang=(t%4)),lambda r:r==[]))
for a,b in [("매탄 10,000,000,000,000,000 연결해","메타안경연결해"),("매트 환경 연결해","메타안경연결해"),("매트 안경 연결해 줘","메타안경연결해줘"),("Meta 안경 연결해","메타안경연결해"),("메탈 안경 켜줘","메타안경켜줘"),("안경 꺼 줘","안경꺼줘"),("환경부 전화번호","환경부전화번호"),("10,000,000원","10000000원")]:
    k=an(a)==b; A.append(k); print('맞음' if k else '틀림',a,'→',an(a))
print(sum(A),'/',len(A))
