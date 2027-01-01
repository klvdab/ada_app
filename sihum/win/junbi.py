import os,unicodedata
R='\\\\?\\C:\\s\\' if os.name=='nt' else '/tmp/s2/'; S=os.sep
gin="Gin - Ireum e Albeom - Nicolò Test, Orchestre de l'Opéra (2025.Château de Test Spectacles) Aaaaaaaaaaaaaaaaaaaa"
for d in ('gaA/음악/05 재즈/이미 있는 것','gaA/음악/03 가/성악과 오페라','gaA/올리기','naB/올리기'): os.makedirs(R+d.replace('/',S))
for i,n in enumerate(['시험 #1 [FLAC]',gin,'이미 있는 것','[재공] 글.txt','모음 (181개)']):
    p=R+'gaA'+S+'올리기'+S+(unicodedata.normalize('NFD',n) if i==4 else n); os.makedirs(p+S+'CD1')
    open(p+S+'CD1'+S+'가'*50+' gin norae ireum gin norae ireum 01.flac','wb').write(os.urandom(300000)); open(p+S+'a.txt','w').write('1')
    if i%2==0: open(p+S+'CD1'+S+'02.flac.L0CK3D','w').write('z'); open(p+S+'read-me3.txt','w').write('z')
