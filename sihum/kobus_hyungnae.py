# 말 시험에 쓰는 흉내 고속버스 누리집 (270101 대클) — 흉내 기계는 외국이라 진짜에 닿지 못함. 진짜에서 확인한 차례와 칸 이름만 따름: 폭 768 미만이면 /mblIdx.do, 수수료 동의, 배차, 출발일 확인, 좌석, 로그인 창
import re, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer
AP='<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><script src="/jquery.js"></script><script>new Image().src="/jeok?pok="+innerWidth+"&jq="+$(window).width()+"&gil="+location.pathname+"&t="+Date.now();</script></head><body>'
ROT=AP+'''<script>if(K=='mobail'&&!sessionStorage.mb){sessionStorage.mb=1;location.href='/mblIdx.do'}if($(window).width()<768||innerWidth<768)location.href='/mblIdx.do';function fnAlcnSrch(){}</script>
<input id=deprCd><input id=deprNm><input id=arvlCd><input id=arvlNm><input id=deprDtm><input id=deprDtmAll>
<p id=alcnSrchBtn><button class="btn_confirm ready" onclick="if(!/ready/.test(this.className))$('[data-remodal-id=popFee]').addClass('remodal-is-opened')">조회하기</button></p>
<div data-remodal-id=popFee><button class=remodal-confirm onclick="if(K!='meomchum'&&confirm('승차권 예매에 따른 취소수수료 내용에 동의하십니까?'))location.href='/mrs/alcnSrch.do'">확인</button></div>'''
ALC=AP+''.join(f'''<p><a href="#" onclick="if(confirm('출발일자가 1월 2일이 맞습니까?'))location.href='/mrs/satschc.do';return false"><span class=start_time>{h:02} : {m:02}</span><span class=grade_mo>우등</span><span class=remain>@{h}{m}@ 석</span></a></p>''' for h in range(6,24) for m in range(0,60,5))
SAT=AP+'''<p class=countBox><span id=adltCnt>0</span><button class=btn_add onclick="$('#adltCnt').text('1')">+</button></p><p class=countBox><span id=adltCntMob>0</span><button class=btn_add>+</button></p>'''+''.join(f'<input type=checkbox name=seatBoxDtl value={i} onchange="$(\'#satsChcCfmBtn\').removeClass(\'ready\')">{i}' for i in range(1,29))+'''<p>총 결제금액 43,300 원</p><button id=satsChcCfmBtn class=ready onclick="if(K=='seonjeom'&&!window.hb){window.hb=1;return alert('이미 선점된 좌석입니다.')}$('[data-remodal-id=popLogin]').addClass('remodal-is-opened')">선택완료</button>
<div data-remodal-id=popLogin><button onclick="location.href='/mrs/stplcfmpym.do'">비회원 예매</button></div>'''
# 비회원 화면 — 맞는 번호는 266844. 270102 경우마다 다르게: /kyeong?x=이름 으로 정하고, 화면은 창 안의 값 K 로 앎. 물음·알림 글은 진짜 누리집(StplCfmPym.js)에서 확인한 것
K={'x':'gibon'}
BI=AP+''.join(f'<label><input type=checkbox id={i}>{t}</label>' for i,t in [('agree1','서비스 이용약관동의'),('agree2','운송약관동의'),('agree3','개인정보 수집'),('agree4','제3자 제공'),('sms_yn','SMS로 인증번호 받기')])+'''
<input id=nonMbrsHp><input id=payBirth><button class="pym_send_btn send-btn" onclick="bonae()">인증번호 발송</button>
<input id=nonMbrsAuthNo><input type=hidden id=nonMbrsAuthYn value=N><button class="pym_send_btn last_check" onclick="hwagin()">확인</button>
<label><input type=radio id=payType6 name=payType checked>간편결제</label><input type=radio id=payNaver name=p><input type=radio id=payToss name=p>
<p>총 결제금액 43,300 원</p><button id=stplCfmBtn onclick="naegi()">결제하기</button>
<script>var bonaen=0,pulm=0;
function agreed(){return [1,2,3,4].every(function(i){return document.getElementById('agree'+i).checked})}
function jeok(t){new Image().src='/jeok?il='+encodeURIComponent(t)+'&t='+Date.now()}
function bonae(){if(!agreed())return alert('이용약관에 동의해 주세요.');bonaen++;jeok('보냄');if(K=='jeonsong'&&bonaen==1)return alert('인증번호 전송에 실패하였습니다. \\n\\n휴대폰번호를 정확히 입력 바랍니다.');alert('인증번호가 전송되었습니다.')}
function hwagin(){jeok('확인-'+nonMbrsAuthNo.value);if(nonMbrsAuthNo.value==='266844'){nonMbrsAuthYn.value='Y';if(K=='gibon'||K=='donguipul')agree1.checked=false;alert('인증되었습니다.')}else alert('인증에 실패하였습니다. \\n\\n인증번호를 확인하여 주시기 바랍니다.')}
function naegi(){if(!agreed())return alert('이용약관에 동의해 주세요.');
if(K=='injeungpul'&&!pulm){pulm=1;nonMbrsAuthYn.value='N';return alert('비회원 인증이 필요합니다.')}
if(!confirm('결제하시겠습니까?'))return jeok('결제안함');jeok('결제하기-'+(payNaver.checked?'네이버':payToss.checked?'토스':'없음'));
if(K=='changeop')return;
var w=window.open('/chang.do','pay','width=500,height=600'),dwem=0;window.gyeol=function(t){dwem=1;jeok('결과-'+t);
if(t=='silpae'){w.close();return setTimeout(function(){alert('결제가 실패되었습니다. 잠시 후 다시 시도해주시기 바랍니다.')},300)}
w.close();location.href=t=='cheoeum'?'/mrs/rotinf.do':t=='alsueop'?'/mrs/alsueop.do':'/mrs/pymcmpl.do'};
var T=setInterval(function(){if(dwem)clearInterval(T);else if(!w||w.closed){clearInterval(T);alert('팝업창을 종료하여 결제가 중단 되었습니다.\\n다시 시도해 주세요.')}},500)}
</script>'''
CHANG=AP+'''<p>결제 창 (흉내) 본인 승인</p><script>var n=0;if(!/^(changan)$/.test(K)){var go=(K=='silpae'||K=='cheoeum'||K=='alsueop')?K:'dwem';if(K=='silpae'&&window.opener.pan)go='dwem';window.opener.pan=1;setTimeout(function(){window.opener.gyeol(go)},K=='neujeum'?45000:9000)}</script>'''
CMPL=AP+'''<title>예매완료</title><p>예매가 완료되었습니다.</p><p>예매번호 : 1234-5678</p>'''
H={'/mrs/rotinf.do':ROT,'/mrs/alcnSrch.do':ALC,'/mrs/satschc.do':SAT,'/mblIdx.do':AP+'휴대폰 첫 화면','/mrs/stplcfmpym.do':BI,'/dareun.do':AP+"<p>다른 예매 화면</p><script>new Image().src='/jeok?il=dareun-yeolrim&t='+Date.now()</script>",'/chang.do':CHANG,'/mrs/pymcmpl.do':CMPL,'/mrs/alsueop.do':AP+'<p>잠시만 기다려 주십시오</p>'}
class S(BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s):
        p=s.path.split('?')[0]
        if p=='/kyeong': K['x']=s.path.split('x=')[1]; print('경우',K['x'],flush=True)
        if p=='/jeok': print('폭과 화면',urllib.parse.unquote(s.path[6:]),flush=True)
        if p=='/jquery.js': b=open('/tmp/jquery.js','rb').read(); t='text/javascript'
        else:
            g=H.get(p,'').replace('<head>','<head><script>var K="'+K['x']+'"</script>',1)
            g=re.sub(r'@(\d+)@',lambda m:'0' if K['x']=='maejin' and m[1]=='165' else '28',g)   # 매진: 16시 5분 차
            b=(g+'</body></html>').encode(); t='text/html; charset=utf-8'
        s.send_response(200 if p in H or p in('/jquery.js','/jeok','/kyeong') else 404); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
HTTPServer(('',8123),S).serve_forever()
