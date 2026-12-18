import sihum as S, jeom_gallae_ilkkun as K
def m(g):
    for p in g['pts']: p['t']=p['st']
    g.update(marks=[],stride=0.67,title=g['from']+'→'+g['to']); return g
A=m(S.g('n','남산','북촌',[(0,0),(0,300)])); B=m(S.g('b','서울역','동대문',[(-150,150),(150,150)])); C=m(S.g('c','남산','명동',[(1,0),(1,200),(150,200)]))
K.gallae.butyeo=lambda g:[{'t':p['t'],'st':p['st'],'name':'점자블록 갈림','lat':p['lat'],'lon':p['lon'],'garaeMok':[{'si':12,'gil':'큰길','raen':'시장','gal':'큰길, 시장 쪽'},{'si':3,'gil':'동쪽길','gal':'동쪽길'},{'si':6,'gil':'큰길','gal':'큰길'},{'si':9,'gil':'서쪽길','gal':'서쪽길'}]} for p in [g['pts'][220]]] if g['id']=='n' else []
for i,ms in K.mandeulgi({'n':A,'b':B,'c':C},{}).items():
    print(i); [print('  ',x['st'],x['garae']) for x in ms]
A['stride']=0.4; print(K.mijeum(A))
