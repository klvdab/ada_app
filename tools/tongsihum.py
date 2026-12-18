import gallae,tong,jeom_gallae_ilkkun as K
G={}
for r in gallae.mut('jeom.php',a='find',lat=37.5805,lon=127.0372).get('rows') or []: G[r['id']]=gallae.mut('jeom.php',a='get',id=r['id'])
B=tong.hagi('',G,False,K.mijeum,lambda g:0); print('@@ 보이는 것'); [print('@@',i,g['title'],g['dist']) for i,g in B.items()]
