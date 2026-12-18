import gallae,random,math,copy
from geomto import geomto
random.seed(4); G={}
for a,b in((37.5805,127.0372),(37.571,127.0017),(37.551,126.99)):
    for r in gallae.mut('jeom.php',a='find',lat=a,lon=b).get('rows') or []: G[r['id']]=1
for i in G:
    g=gallae.mut('jeom.php',a='get',id=i); print('@@',g['title'],geomto(g))
def ga(xy,nm,bo=.67):
    p=[]
    for (a,b),(c,d) in zip(xy,xy[1:]):
        L=gallae.geori(a,b,c,d); n=int(L/.67)
        for k in range(0,n,2): p.append({'lat':a+(c-a)*k/n+random.gauss(0,2e-5),'lon':b+(d-b)*k/n+random.gauss(0,2e-5),'st':(p[-1]['st']+2 if p else 0),'t':(p[-1]['t']+1.2 if p else 0)})
    print('@@ 거짓',nm,geomto({'pts':p,'stride':bo}))
ga([(37.5175,126.995),(37.5225,126.995)],'한강 물 위 550미터')
ga([(37.5822,127.0365),(37.5772,127.0412)],'제기동 건물 사이 곧장 700미터')
ga([(37.5512,126.9785),(37.5482,126.9905)],'남산 산속 곧장 1.1킬로미터')
ga([(37.5796,126.9755),(37.5766,126.9790),(37.5795,126.9790)],'경복궁 안 건물 가로지르기')
ga([(37.5825,127.0382),(37.5783,127.0361)],'진짜 자리인데 보폭 거짓',.2)
