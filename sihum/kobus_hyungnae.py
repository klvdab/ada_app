# 말 시험에 쓰는 흉내 고속버스 누리집 (270101 대클) — 흉내 기계는 외국이라 진짜에 닿지 못함. 진짜에서 확인한 차례와 칸 이름만 따름: 폭 768 미만이면 /mblIdx.do, 수수료 동의, 배차, 출발일 확인, 좌석, 로그인 창
import sys, urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer
AP='<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><script src="/jquery.js"></script><script>new Image().src="/jeok?pok="+innerWidth+"&jq="+$(window).width()+"&gil="+location.pathname+"&t="+Date.now();</script></head><body>'
ROT=AP+'''<script>if($(window).width()<768||innerWidth<768)location.href='/mblIdx.do';function fnAlcnSrch(){}</script>
<input id=deprCd><input id=deprNm><input id=arvlCd><input id=arvlNm><input id=deprDtm><input id=deprDtmAll>
<p id=alcnSrchBtn><button class="btn_confirm ready" onclick="if(!/ready/.test(this.className))$('[data-remodal-id=popFee]').addClass('remodal-is-opened')">조회하기</button></p>
<div data-remodal-id=popFee><button class=remodal-confirm onclick="if(confirm('승차권 예매에 따른 취소수수료 내용에 동의하십니까?'))location.href='/mrs/alcnSrch.do'">확인</button></div>'''
ALC=AP+''.join(f'''<p><a href="#" onclick="if(confirm('출발일자가 1월 2일이 맞습니까?'))location.href='/mrs/satschc.do';return false"><span class=start_time>{h:02} : {m:02}</span><span class=grade_mo>우등</span><span class=remain>28 석</span></a></p>''' for h in range(6,24) for m in range(0,60,5))
SAT=AP+'''<p class=countBox><span id=adltCnt>0</span><button class=btn_add onclick="$('#adltCnt').text('1')">+</button></p><p class=countBox><span id=adltCntMob>0</span><button class=btn_add>+</button></p>'''+''.join(f'<input type=checkbox name=seatBoxDtl value={i} onchange="$(\'#satsChcCfmBtn\').removeClass(\'ready\')">{i}' for i in range(1,29))+'''<p>총 결제금액 43,300 원</p><button id=satsChcCfmBtn class=ready onclick="$('[data-remodal-id=popLogin]').addClass('remodal-is-opened')">선택완료</button>
<div data-remodal-id=popLogin><button onclick="location.href='/mrs/stplcfmpym.do'">비회원 예매</button></div>'''
# 비회원 화면 — 맞는 번호는 266844. 인증이 되면 일부러 첫째 동의를 풀어, 풀린 동의를 다시 여쭙는지 봄
BI=AP+''.join(f'<label><input type=checkbox id={i}>{t}</label>' for i,t in [('agree1','서비스 이용약관동의'),('agree2','운송약관동의'),('agree3','개인정보 수집'),('agree4','제3자 제공'),('sms_yn','SMS로 인증번호 받기')])+'''
<input id=nonMbrsHp><input id=payBirth><button class="pym_send_btn send-btn" onclick="if(!agreed())return alert('이용약관에 동의해 주세요.');jeok('보냄');alert('인증번호가 전송되었습니다.')">인증번호 발송</button>
<input id=nonMbrsAuthNo><input type=hidden id=nonMbrsAuthYn value=N><button class="pym_send_btn last_check" onclick="jeok('확인-'+nonMbrsAuthNo.value);if(nonMbrsAuthNo.value==='266844'){nonMbrsAuthYn.value='Y';agree1.checked=false;alert('인증되었습니다.')}else alert('인증에 실패하였습니다. 인증번호를 확인하여 주시기 바랍니다.')">확인</button>
<label><input type=radio id=payType6 name=payType checked>간편결제</label><input type=radio id=payNaver name=p><input type=radio id=payToss name=p>
<p>총 결제금액 43,300 원</p><button id=stplCfmBtn onclick="if(!agreed())return alert('이용약관에 동의해 주세요.');jeok('결제하기');location.href='/gyeolje.do'">결제하기</button>
<script>function agreed(){return [1,2,3,4].every(function(i){return document.getElementById('agree'+i).checked})}function jeok(t){new Image().src='/jeok?il='+encodeURIComponent(t)+'&t='+Date.now()}</script>'''
H={'/mrs/rotinf.do':ROT,'/mrs/alcnSrch.do':ALC,'/mrs/satschc.do':SAT,'/mblIdx.do':AP+'휴대폰 첫 화면','/mrs/stplcfmpym.do':BI,'/gyeolje.do':AP+'결제 창'}
class S(BaseHTTPRequestHandler):
    def log_message(s,*a): pass
    def do_GET(s):
        p=s.path.split('?')[0]
        if p=='/jeok': print('폭과 화면',urllib.parse.unquote(s.path[6:]),flush=True)
        if p=='/jquery.js': b=open('/tmp/jquery.js','rb').read(); t='text/javascript'
        else: b=(H.get(p,'')+'</body></html>').encode(); t='text/html; charset=utf-8'
        s.send_response(200 if p in H or p in('/jquery.js','/jeok') else 404); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
HTTPServer(('',8123),S).serve_forever()
