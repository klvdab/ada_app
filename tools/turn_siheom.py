# 두 폰이 서로 직접 닿지 못하는 것처럼, 중계로만 연결되는지 시험
import asyncio,sys,time
import aioice
from aioice import Connection,Candidate
try: from aioice.ice import TransportPolicy
except ImportError: TransportPolicy=None
H=sys.argv[1]; U,P='gilnun','gilnun-turn-260911-v8k2q'
async def han(tr):
    mk=lambda c:Connection(ice_controlling=c,components=1,turn_server=(H,3478),turn_username=U,turn_password=P,turn_transport=tr,transport_policy=TransportPolicy.RELAY)
    a,b=mk(True),mk(False)
    await asyncio.wait_for(asyncio.gather(a.gather_candidates(),b.gather_candidates()),20)
    ca=[c for c in a.local_candidates if c.type=='relay']; cb=[c for c in b.local_candidates if c.type=='relay']
    print(tr,'중계 자리',[(c.host if c.host.startswith('203') else c.host,c.port) for c in ca+cb])
    for x,y,c in((a,b,cb),(b,a,ca)):
        for i in c: await x.add_remote_candidate(i)
        await x.add_remote_candidate(None); x.remote_username,x.remote_password=y.local_username,y.local_password
    await asyncio.wait_for(asyncio.gather(a.connect(),b.connect()),30)
    async def rx():
        n=0
        try:
            while n<500: await asyncio.wait_for(b.recv(),3); n+=1
        except Exception: pass
        return n
    t=asyncio.create_task(rx()); s=time.time()
    for i in range(500): await a.send(b'x'*1100); await asyncio.sleep(.004)
    n=await t; print(tr,'받은 조각',n,'/ 500, 초당',round(n*1100*8/(time.time()-s)/1e6,2),'메가비트')
    await a.close(); await b.close(); return n>400
async def main():
    ok=True
    for tr in('udp','tcp'):
        try: r=await han(tr)
        except Exception as e: r=False; print(tr,'안됨',type(e).__name__,str(e)[:150])
        ok&=r
    sys.exit(0 if ok else 1)
asyncio.run(main())
