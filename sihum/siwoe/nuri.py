# 시외버스 누리집 흉내(시험 기계 안에서만) — 2027-01-02 밤 진짜 화면에서 읽은 칸 이름, 카드 목록, 알림 글을 본떠 만듦. 돈이 나가지 않음
import os, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
X = {'x': 'gibon'}
KD = [('신한카드', '05'), ('BC카드', '01'), ('국민카드', '02'), ('농협카드', '15'), ('하나카드(구외환카드)', '03'), ('삼성카드', '04'), ('현대카드', '08'), ('롯데카드', '09'), ('우리카드', '14'), ('시티카드', '26'), ('기타국내카드', 'ZZ')]
AP = "<script>var K='%s';function jeok(s){new Image().src='/jeok?il='+encodeURIComponent(s)+'&t='+Date.now()}</script>"
MAIN = '''<input id=depr_Trml_Cd><input id=depr_Trml_Nm><input id=arvl_Trml_Cd><input id=arvl_Trml_Nm><input id=depr_Dt><span id=depr_Time>20:00</span>
<button onclick="valiOnewayInfo()">조회</button><div data-layer-name=cautionNote style="display:none">주의사항<a onclick="readAlcnList()">확인</a></div>
<script>function valiOnewayInfo(){document.querySelector('[data-layer-name=cautionNote]').style.display='block'}function readAlcnList(){location.href='/otck/readAlcnList.do'}</script>'''
def alcn():
    r = ''
    for t, n in (('140000', 0 if X['x'] == 'maejin' else 15), ('142900', 23), ('180000', 19)):
        a = ','.join(f"'{v}'" for v in ['a', 'b', 'c', 'd', 'e', 'f', 'g', '20270110', t, 'i', 'j', 'k', '프리미엄'])
        r += f'<a class=btn_reservation href="#" aria-label="잔여 {n}석" onclick="ga({a});return false">{n}석/총21석</a> '
    return r + "<script>function ga(){if(confirm('출발일자가 01월 10일이 맞습니까?'))location.href='/otck/readSatsFee.do'}</script>"
def sats():
    off = lambda n: n not in (9, 16)
    if X['x'] == 'hanjari': off = lambda n: n == 5
    h = '<div class="select_type1 ig"><a id=igA href="#" onclick="return false">1</a><ul>' + ''.join(f'<li><a href="#" onclick="su({i});return false">{i}</a></li>' for i in range(0, 11)) + '</ul></div><div class=seat>'
    for i in range(1, 22, 3):
        h += '<ul>' + ''.join(f'<li><a href="#" onclick="ja(this,{n});return false"><img src="/img/seat_{"off" if off(n) else "dis"}.png" alt="{n}번좌석 - {"좌측 운전석쪽" if n % 3 != 0 else "우측 출입문쪽"}"><span>{n}</span></a></li>' for n in range(i, i + 3)) + '</ul>'
    return h + '''</div><p>합계 <span id=hap>0</span>원</p><a onclick="pcpySats(); return false;" href="#">다음</a><script>var S=1,G=[];
function su(n){S=n;G=[];document.querySelectorAll('.seat li').forEach(function(l){l.className=''});document.getElementById('igA').textContent=n}
function ja(a,n){var l=a.parentElement;if(/_dis/.test(a.querySelector('img').src))return;var i=G.indexOf(n);if(i>=0){G.splice(i,1);l.className=''}else{if(G.length>=S){alert('선택하신 승차권 매수는 총 '+S+'매입니다. 좌석을 초과 선택하셨습니다.');return}G.push(n);l.className='on'}document.getElementById('hap').textContent=(G.length*29200).toLocaleString('en')}
function pcpySats(){if(G.length!=S){alert('좌석을 선택해 주세요');return}jeok('jari '+G.join(','));location.href='/otck/readPcpySats.do?n='+G.length}</script>'''
def card(n):
    k = X['x']; won = f'{29200 * n:,}'
    return f'''<p>어른 {n} 명</p><p>할인 및 결제금액 구분 금액 할인 금액 0원 {"" if k == "geumaekeop" else f"(편도)결제 금액 <span id=won>{won}</span>원"}</p>
<input type=checkbox id=agreement_1><input type=checkbox id=agreement_0><input type=checkbox id=agreement_2><input type=radio id=card1 name=card checked><input type=radio id=card2 name=card>
<table><tbody><tr><th>카드선택</th><td><a href="#" onclick="document.getElementById('mok').style.display='block';return false">카드선택</a><ul id=mok style="display:none">{''.join(f"<li><a href='#' onclick=&quot;setPaymentCard('DOMESTIC', '{c}'); return false;&quot;>{t}</a></li>".replace('&quot;', '"') for t, c in KD if not (k == "kadeueop" and c in ("05", "ZZ")))}</ul><input type=hidden id=card_co></td></tr>
<tr class=domesticCardInput style="display:none"><th>카드번호</th><td><input id=card_No1 maxlength=4><input id=card_No2 type=password maxlength=4><input type=checkbox id=Tk_card_No2_checkbox><input id=card_No3 type=password maxlength=4><input type=checkbox id=Tk_card_No3_checkbox><input id=card_No4 maxlength=4></td></tr>
<tr class=domesticCardInput style="display:none"><th>유효기간</th><td><input id=month maxlength=2><input id=year maxlength=2></td></tr>
<tr class=domesticCardInput style="display:none"><th>비밀번호</th><td><input id=card_Pwd type=password maxlength=2><input type=checkbox id=Tk_card_Pwd_checkbox></td></tr>
<tr class=domesticCardInput style="display:none"><th>생년월일</th><td><input id=brdt readonly placeholder=본인인증필요><a href="#" onclick="inj('hp');return false">휴대폰 본인 인증</a> <a href="#" onclick="inj('kko');return false">카카오뱅크 본인 인증</a> <a href="#" onclick="inj('toss');return false">토스 본인 인증</a></td></tr></tbody></table>
<input id=mrsp_Brdt maxlength=6><input name=mrsp_Tel_No2 maxlength=11><a href="#" onclick="chkTransKey(); tisuMrsInfo(); return false;">예매하기</a>
<script>var $=function(i){{return document.getElementById(i)}},N=0,CN='',J=0;
function setPaymentCard(a,c){{CN=c;$('card_co').value=c;document.querySelectorAll('.domesticCardInput').forEach(function(t){{t.style.display=''}});$('mok').style.display='none'}}
function inj(j){{J++;jeok('injeung '+j);if(K=='changeop')return;var w=window.open('','auth_popup','width=430');w.location.href='/injeung.do?j='+j+'&n='+J}}
window.injDwem=function(){{$('brdt').value='700101';if(K=='bakkwim')$('mrsp_Brdt').addEventListener('input',function(){{$('won').textContent='31,900'}})}};
function chkTransKey(){{}}
if(K=='sigan')setTimeout(function(){{location.href='/main.do'}},70000);
function tisuMrsInfo(){{var q=['card_No1','card_No2','card_No3','card_No4','month','year','card_Pwd'];
if(!['agreement_1','agreement_0','agreement_2'].every(function(i){{return $(i).checked}})){{alert('개인정보 취급방침에 동의하지 않았습니다.');return}}
if(!CN){{alert('카드를 선택해주세요.');return}}for(var i=0;i<q.length;i++)if(!$(q[i]).value){{alert('카드번호 : 필수 입력 항목입니다.');return}}
N++;jeok('nureum '+N+' '+CN+' '+$('card_No4').value+' '+$('month').value+$('year').value+' '+$('card_Pwd').value+' '+$('brdt').value+' '+$('mrsp_Brdt').value+' '+document.querySelector('[name=mrsp_Tel_No2]').value);
if(K=='silpae'&&N==1){{setTimeout(function(){{alert('카드 비밀번호 오류입니다')}},1500);return}}
if(K=='tongsin'){{setTimeout(function(){{alert('통신 오류로 확인되지 않았습니다')}},1500);return}}
if(K=='hwagin'&&!confirm('29,200원을 결제하시겠습니까?')){{jeok('aniyo');return}}
if(K=='hwagindareum'&&!confirm('47,900원을 결제하시겠습니까?')){{jeok('aniyo');return}}
if(K=='moreum')return;
setTimeout(function(){{location.href='/otck/tisuMrsInfo.do'}},K=='neujeum'?15000:(K=='najung'?32000:3000))}}</script>'''
def injeung(j, n):
    k = X['x']
    return '<p>본인 인증 (흉내)</p><script>' + ("setTimeout(function(){window.close()},6000)" if k == 'injeungan' or (k == 'injeungdasi' and n == '1') else '' if k == 'injeungmeom' else "setTimeout(function(){window.opener.injDwem();window.close()},6000)") + '</script>'
class S(BaseHTTPRequestHandler):
    def log_message(s, *a): pass
    def do_GET(s):
        p = s.path.split('?')[0]; q = urllib.parse.parse_qs(s.path.partition('?')[2]); g = ''; t = '시외버스 통합예매시스템'
        if p == '/kyeong': X['x'] = q['x'][0]
        if p == '/daebon.js':
            b = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'yemae_txbus.js'), 'rb').read(); s.send_response(200); s.send_header('Content-Type', 'text/javascript; charset=utf-8'); s.send_header('Content-Length', str(len(b))); s.end_headers(); s.wfile.write(b); return
        elif p == '/jeok': print('누리집:', q['il'][0], flush=True)
        elif p == '/main.do': g = MAIN
        elif p == '/otck/readAlcnList.do': g = alcn()
        elif p == '/otck/readSatsFee.do': g = sats()
        elif p == '/otck/readPcpySats.do': g = card(int(q.get('n', ['1'])[0]))
        elif p == '/injeung.do': g = injeung(q['j'][0], q['n'][0])
        elif p == '/otck/tisuMrsInfo.do':
            if X['x'] == 'oryu': g = '<p>잠시 후 다시 시도해 주시기 바랍니다.</p>'
            else: t = '예매완료 | 승차권 예매'; g = '<p>예매가 완료되었습니다.</p><p>예매번호 : 1234-5678</p>'
        b = f'<!doctype html><html><head><meta charset=utf-8><title>{t}</title>{AP % X["x"]}</head><body>{g}</body></html>'.encode()
        s.send_response(200); s.send_header('Content-Type', 'text/html; charset=utf-8'); s.send_header('Content-Length', str(len(b))); s.end_headers(); s.wfile.write(b)
if __name__ == '__main__': ThreadingHTTPServer(('', 8125), S).serve_forever()
