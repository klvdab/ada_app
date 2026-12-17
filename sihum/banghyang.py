# 두 앱 소스에서 셈 함수를 그대로 떼어 내 공통 시험 문제를 풀게 함 — 소스를 고치면 시험도 새 소스로 봄
import re,subprocess,sys,os
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def ttegi(p,head):
    s=open(os.path.join(R,p),encoding='utf-8').read(); i=s.index(head); n=0
    z=s.index('\n',i)
    if '{' not in s[i:z]: return s[i:z]
    k=s.index('{',i) if '{' in s[i:i+400] else None
    j=k
    while True:
        c=s[j]; n+= c=='{'; n-= c=='}'; j+=1
        if n==0: break
    # 코틀린 식 함수(= ga.map {...}.sortedBy {...})는 그 줄 끝까지
    e=s.index('\n',j); return s[i:e]
Q=[l.split() for l in open(os.path.join(R,'sihum/banghyang.txt'),encoding='utf-8') if l.strip() and l[0]!='#']
mode=sys.argv[1]; A='android/app/src/gilnun/java/kr/or/ada/app/gilnun/'; B='android/app/src/jabong/java/kr/or/ada/app/jabong/'
if mode=='kt':
    src='import kotlin.math.*\nimport java.util.*\nobject Jeomjido { '+ttegi(A+'Jeomjido.kt','fun bannol(').replace('private ','')+' }\n'
    src+='object G {\n'+ttegi(A+'JeomEngine.kt','fun garaeDolligi(')+'\n'+ttegi(A+'JeomEngine.kt','fun goyu(')+'\n'+ttegi(A+'JeomEngine.kt','fun sigyeSu(')+'\n}\nobject J {\n'+ttegi(B+'Geurigi.kt','fun sigye(d: Double)')+'\n}\n'
    src+='fun main() { var bad = 0\nfun ok(n: String, a: String, b: String) { if (a != b) { bad++; println("틀림 $n 나온 답 $a 바른 답 $b") } }\n'
    for q in Q:
        if q[0]=='garae': src+=f'ok("{" ".join(q)}", G.garaeDolligi(listOf({q[2]} to "x"), ({q[1]}).toDouble())[0].first.toString(), "{q[3]}")\n'
        if q[0]=='kkeok': src+=f'ok("길눈 {" ".join(q)}", G.sigyeSu(({q[1]}).toDouble()).toString(), "{q[2]}")\nok("점지도 {" ".join(q)}", J.sigye(({q[1]}).toDouble()).toString(), "{q[2]}")\n'
        if q[0]=='goyu': src+=f'ok("{" ".join(q)}", G.goyu({q[1]}) ?: "-", "{q[2]}")\n'
    src+=f'println("안드로이드 시험 {len(Q)}문제, 틀린 것 $bad"); if (bad > 0) kotlin.system.exitProcess(1) }}\n'
    open('/tmp/S.kt','w',encoding='utf-8').write(src)
    subprocess.check_call('kotlinc /tmp/S.kt -include-runtime -d /tmp/S.jar 2>/dev/null || kotlinc /tmp/S.kt -include-runtime -d /tmp/S.jar',shell=True); sys.exit(subprocess.call(['java','-jar','/tmp/S.jar']))
src='import Foundation\nstruct G {\n'+ttegi('Gilnun/JeomEngine.swift','static func garaeDolligi(')+'\n'+ttegi('Gilnun/JeomEngine.swift','static func goyu(')+'\nstatic '+ttegi('Gilnun/JeomEngine.swift','func sigyeSu(')+'\n}\nstruct J {\n'+ttegi('Jabong/JabongGeurigi.swift','static func sigye(')+'\n}\nvar bad = 0\nfunc ok(_ n: String, _ a: String, _ b: String) { if a != b { bad += 1; print("틀림 \\(n) 나온 답 \\(a) 바른 답 \\(b)") } }\n'
for q in Q:
    if q[0]=='garae': src+=f'ok("{" ".join(q)}", String(G.garaeDolligi([({q[2]}, "x")], {q[1]})[0].0), "{q[3]}")\n'
    if q[0]=='kkeok': src+=f'ok("길눈 {" ".join(q)}", String(G.sigyeSu({q[1]})), "{q[2]}")\nok("점지도 {" ".join(q)}", String(J.sigye({q[1]})), "{q[2]}")\n'
    if q[0]=='goyu': src+=f'ok("{" ".join(q)}", G.goyu({q[1]}) ?? "-", "{q[2]}")\n'
src+=f'print("아이폰 시험 {len(Q)}문제, 틀린 것 \\(bad)"); exit(bad > 0 ? 1 : 0)\n'
open('/tmp/S.swift','w',encoding='utf-8').write(src); sys.exit(subprocess.call(['swift','/tmp/S.swift']))
