# 비행기 결제 화면 흉내(시험 기계 안에서만) — 2027-01-02 진짜 결제 화면의 칸 이름과 카드 목록을 본떠 만듦. 돈이 나가지 않음
import sys, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
X = {'x': 'gibon'}
SA = ['카드종류선택', '현대카드', 'BC카드(페이북)', '국민카드', '씨티카드', '하나카드', '롯데카드', '신한카드(SOL페이)', '삼성카드', 'NH농협카드', '토스카드', '카카오뱅크']
def opt(l): return ''.join(f'<option value="{v}">{t}</option>' for v, t in l)
def gyeolje():
    k = X['x']
    return '<p>탑승객정보 결제 예약완료</p>' + ('<label>신용카드</label><label>네이버페이</label>' if k == 'naver' else '') + '<input type=radio id=personalCard name=cardType><input type=radio name=cardType checked>' \
      + f'<select id=cardCode>{opt([(i, x) for i, x in enumerate(SA)])}</select><select id=installment>{opt([("", "선택"), ("0", "일시불"), ("2", "2개월")])}</select>' \
      + ''.join(f'<input id=cardNo{i}>' for i in (1, 2, 3, 4)) + '<input id=cardOwnerName>' \
      + f'<select id=expYYYY>{opt([("", "년")] + [(y, y) for y in range(2027, 2040)])}</select><select id=expMM>{opt([("", "월")] + [(f"{m:02}", m) for m in range(1, 13)])}</select>' \
      + '<input id=krID><input id=cardPassword type=password><input id=tasfCardOwnerEmail>' \
      + ('' if k == 'geumaekeop' else '<p>총 결제금액 <span id=won>37,900</span>원</p>') + '<button id=paymentBtn onclick="nu()">결제 및 예약완료</button>' \
      + f'''<script>var K="{k}",N=0;function jeok(s){{new Image().src='/jeok?il='+encodeURIComponent(s)+'&t='+Date.now()}}
function bo(o){{try{{webkit.messageHandlers.gilnun.postMessage(JSON.stringify(o))}}catch(e){{try{{GilnunAndroid.bonae(JSON.stringify(o))}}catch(x){{}}}}}}
setTimeout(function(){{bo({{dangye:'gyeolje',mal:'표의 결제 화면입니다.',jadong:false}})}},1500);
if(K=='bakkwim')setTimeout(function(){{var o=document.getElementById('krID');o.addEventListener('focus',function(){{document.getElementById('won').textContent='41,900'}})}},500);
if(K=='sigan')setTimeout(function(){{location.href='/findAirSearch.lts'}},25000);
function nu(){{N++;jeok('nureum '+N+' '+document.getElementById('cardCode').selectedOptions[0].text+' '+document.getElementById('cardNo4').value+' '+document.getElementById('cardOwnerName').value);
if((K=='silpae'||K=='silpaeneut')&&N==1){{setTimeout(function(){{alert('카드 비밀번호 오류입니다')}},K=='silpae'?1500:20000);return}}
if(K=='tongsin'){{setTimeout(function(){{alert('통신 오류로 확인되지 않았습니다')}},1500);return}}
if(K=='hwagin'&&!confirm('37,900원을 결제하시겠습니까?')){{jeok('aniyo');return}}
if(K=='hwagindareum'&&!confirm('47,900원을 결제하시겠습니까?')){{jeok('aniyo');return}}
if(K=='moreum')return;
if(K=='doragam'){{setTimeout(function(){{location.href='/findAirSearch.lts'}},3000);return}}
if(K=='allim')alert('결제가 완료되었습니다');
setTimeout(function(){{location.href='/domair/domairResult.lts'}},K=='neujeum'?15000:(K=='najung'?32000:3000))}}</script>'''
class S(BaseHTTPRequestHandler):
    def log_message(s, *a): pass
    def do_GET(s):
        p = s.path.split('?')[0]; q = urllib.parse.parse_qs(s.path.partition('?')[2]); g = ''
        if p == '/kyeong': X['x'] = q['x'][0]
        elif p == '/jeok': print('누리집:', q['il'][0], flush=True)
        elif p == '/domair/domairCreate.lts': g = gyeolje()
        elif p == '/domair/domairResult.lts': g = '<p>탑승객정보 결제 예약완료</p><p>예약이 정상적으로 완료되었습니다.</p><p>예약번호 : AB12CD</p>'
        elif p == '/findAirSearch.lts': g = "<p>항공권 찾기</p><script>setTimeout(function(){try{webkit.messageHandlers.gilnun.postMessage(JSON.stringify({dangye:'jikjeop',mal:'예약이 만들어지지 않아',jadong:false}))}catch(e){try{GilnunAndroid.bonae(JSON.stringify({dangye:'jikjeop',mal:'예약이 만들어지지 않아',jadong:false}))}catch(x){}}},1000)</script>"
        b = ('<!doctype html><html><head><meta charset=utf-8></head><body>' + g + '</body></html>').encode()
        s.send_response(200); s.send_header('Content-Type', 'text/html; charset=utf-8'); s.send_header('Content-Length', str(len(b))); s.end_headers(); s.wfile.write(b)
if __name__ == '__main__': ThreadingHTTPServer(('', 8124), S).serve_forever()
