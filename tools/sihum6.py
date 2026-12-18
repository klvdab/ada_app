import json,os,io,contextlib,random,shutil,glob
with contextlib.redirect_stdout(io.StringIO()): import sihum5 as Q
import tong,jeom_gallae_ilkkun as K
D='/home/claude/b46/t/tong'; os.makedirs(D,exist_ok=True)
r=random.Random(9); n=0
def deo(k):
    global n
    for _ in range(k): g=Q.geurim(r,f'봉사자{n}',r.uniform(.55,.78)); i=f'a{n:02d}'; g['id']=i; n+=1; json.dump(g,open(f'{D}/{i}.json','w'))
def han():
    MO={os.path.basename(f)[:-5]:json.load(open(f)) for f in glob.glob(D+'/*.json')}; BO=tong.hagi(D,MO,True,K.mijeum,lambda g:0); H=[i for i,g in ((os.path.basename(f)[:-5],json.load(open(f))) for f in glob.glob(D+'/*.json')) if not g.get('garim')]; assert sorted(BO)==sorted(H),(BO.keys(),H); print('→ 보이는 것',H,'파일',len(MO)); return H
for f in glob.glob(D+'/*.json'): os.remove(f)
deo(1); han(); deo(1); han(); deo(1); h=han()[0]; assert han()==[h]; deo(9); assert han()==[h]; g=json.load(open(f'{D}/{h}.json')); print(g['dist'],g['who'],g['tonghap']['beon'])
for i in range(10): os.remove(f'{D}/a{i:02d}.json')
han()
