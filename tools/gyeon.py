import gallae,copy
from bojeong import bojeong,pyo
G={}
for r in gallae.mut('jeom.php',a='find',lat=37.5805,lon=127.0372).get('rows') or []:
    if r['near']<3000: print('목록',r['id'],r['title'],r['dist'],r['marks'],r.get('deunggeup')); G[r['id']]=gallae.mut('jeom.php',a='get',id=r['id'])
for i,g in G.items():
    print('==',i,g.get('title'),'보폭',g.get('stride'),'걸음',g['pts'][-1]['st'],'시간',round((g['pts'][-1]['t']-g['pts'][0]['t'])),'자리',len(g['pts']),{k:v for k,v in g.items() if not isinstance(v,(list,dict)) and k in('pan','app','pon','bopokMode','bopokGeunwon','georeumJeomgeom','date','made')})
    if i not in('261217-181649-c486','261218-085435-719c'):
        for d,n,m in pyo(g)[0]: print('   ',m['st'],round(d),n)
a=[G[i] for i in G if '261218-20' in i or i=='261217-181649-c486']
if len(a)>1:
    k,l,z,an,mal,_=bojeong(a); print('## 견줌',[x['title'] for x in a],'바탕',k,l,z)
    for d,v,c,n,q in an: print(f'  {d:6.1f} → {v:6.1f} 벌어짐 {c:4.1f} {n}')
    for m in mal: print('  ★',m)
