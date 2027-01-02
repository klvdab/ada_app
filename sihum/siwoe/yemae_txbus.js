/* yemae_txbus.js — 시외버스 통합예매 1.2.0 (빌드 270102-4, 대클, 이사장님 2027-01-02 22시 35분 할일장 304). 노선·날짜·차편·자리(동행인까지 두 자리)·생년월일·휴대폰·동의까지.
   카드 화면 — 새 앱(txg)은 카드 회사 고르기, 본인 인증 창, 결제 여쭙기를 앱이 이어 함. 이전 앱에는 카드 선택과 본인 인증을 알려 드림. 대본은 카드 칸을 건드리지 않고 「예매하기」를 누르지 않음 */
(function () {
  if (window.__gnTx === location.pathname) return; window.__gnTx = location.pathname;
  var P = window.GILNUN_P || {}, D = document, GIL = location.pathname;
  function A(l) { var r = [], i; for (i = 0; i < l.length; i++) r.push(l[i]); return r; } /* 이 누리집의 옛 틀(Prototype)이 배열 기능을 바꿔 놓음 */
  function J(o) { var t = Array.prototype.toJSON, s; if (t) delete Array.prototype.toJSON; try { s = JSON.stringify(o); } finally { if (t) Array.prototype.toJSON = t; } return s; }
  function bo(o) { if (o.jadong === undefined) o.jadong = false; var s = J(o); try { window.webkit.messageHandlers.gilnun.postMessage(s); return; } catch (e) {} try { window.GilnunAndroid.bonae(s); } catch (e) {} }
  function g(e) { return e ? (e.textContent || '').replace(/\s+/g, ' ').trim() : ''; }
  function si(s) { var a = s.split(':'); return parseInt(a[0], 10) + '시' + (a[1] !== '00' ? ' ' + parseInt(a[1], 10) + '분' : ''); }
  function gidarim(f, kkeut, mot) { var n = 0, T = setInterval(function () { n++; var x = f(); if (x) { clearInterval(T); kkeut(x); } else if (n > 40) { clearInterval(T); mot(); } }, 400); }
  function jik(m) { bo({ dangye: 'jikjeop', mal: m }); }
  function nureum(e) { bo({ dangye: 'jinhaeng', mal: '', jadong: true }); setTimeout(function () { e.click(); }, 400); }
  function goreun(x) { try { sessionStorage.setItem('gnSi', x.s); } catch (e) {} nureum(x.e); }
  function tteo() { try { return sessionStorage.getItem('gnSi') || P.sigan || '00:00'; } catch (e) { return P.sigan || '00:00'; } }
  function dwi() {   /* 「예매하기」 뒤의 화면 — 끝났다는 글이 있을 때만 끝났다고 말함 */
    var t = (D.title + ' ' + (D.body ? (D.body.innerText || D.body.textContent) : '')).replace(/\s+/g, ' '), b = /예매\s*번호\s*[:：]?\s*([0-9][0-9 -]{4,30}[0-9])/.exec(t), n = b ? b[1].replace(/\D/g, '').split('').join(' ') : '';
    var x = /잠시 후 다시 시도|오류|실패|거절|취소되/.test(t), k = !x && (/(예매|결제|발권)(이|가)?\s*(정상적으로\s*|정상\s*)?(완료\s*되었습니다|완료\s*됐습니다|완료하였습니다|되었습니다)/.test(t) || (n && /(예매|결제)\s*완료/.test(t)));
    jik(k ? '결제와 예매가 끝났습니다.' + (n ? ' 예매 번호는 ' + n + '입니다.' : '') + ' 표는 터미널 창구에서 예매하신 카드를 보이고 받으십시오.' : '예매가 되었는지 확인하지 못했습니다.' + (n ? ' 예매 번호 ' + n + '이 보입니다.' : '') + ' 두 번 결제하지 않으시도록 카드사 앱이나 문자에서 결제되었는지 먼저 확인해 주십시오.');
  }
  function onk(re, r) { return A((r || D).querySelectorAll('a,button')).filter(function (e) { return re.test(e.getAttribute('onclick') || ''); })[0]; }
  if (/main\.do/.test(GIL)) {
    gidarim(function () { return D.getElementById('depr_Trml_Cd') && D.getElementById('depr_Time') && window.valiOnewayInfo && onk(/valiOnewayInfo/); }, function (b) {
      var d = P.nal || '', v = { depr_Trml_Cd: P.chul_k, depr_Trml_Nm: P.chul, arvl_Trml_Cd: P.dochak_k, arvl_Trml_Nm: P.dochak, depr_Dt: d.slice(0, 4) + '-' + d.slice(4, 6) + '-' + d.slice(6, 8) };
      for (var k in v) { if (!v[k]) { jik('노선을 넣지 못했습니다. 화면에서 직접 골라 주십시오.'); return; } D.getElementById(k).value = v[k]; }
      D.getElementById('depr_Time').textContent = (P.sigan || '00:00').slice(0, 2) + ':00';
      window.gilnunDongui = function () {
        nureum(b); gidarim(function () { var l = D.querySelector('[data-layer-name=cautionNote]'), a = l && onk(/readAlcnList/, l); return a && window.getComputedStyle(l).display !== 'none' ? a : null; }, function (a) { setTimeout(function () { a.click(); }, 400); }, function () { jik('차편 화면으로 넘어가지 못했습니다. 화면에서 직접 조회해 주십시오.'); });
      };
      bo({ dangye: 'dongui', mal: '시외버스 예매 주의사항입니다. 예매한 카드로 표를 사고, 표를 받을 때 터미널 창구에서 그 카드나 카드 번호를 보이셔야 합니다. 취소하시면 때에 따라 수수료가 붙고, 출발이 가까울수록 커집니다. 동의하시면 동의라고 말씀하시거나 동의하고 다음을 누르십시오. 빈자리를 보여 드립니다.' });
    }, function () { jik('시외버스 예매 첫 화면을 읽지 못했습니다. 화면에서 직접 해 주십시오.'); });
    return;
  }
  if (/readAlcnList/.test(GIL)) {
    var jul = function () { return A(D.querySelectorAll('a.btn_reservation')).map(function (e) { var a = ((e.getAttribute('onclick') || '').match(/'([^']*)'/g) || []).map(function (x) { return x.slice(1, -1); }), t = a[8] || '', m = /잔여\s*(\d+)\s*석/.exec(e.getAttribute('aria-label') || '') || /^(\d+)\s*석/.exec(g(e)); return { e: e, s: /^\d{6}$/.test(t) ? t.slice(0, 2) + ':' + t.slice(2, 4) : '', n: m ? +m[1] : 0, d: a[12] || '' }; }).filter(function (x) { return x.s; }); };
    gidarim(function () { var r = jul(); return r.length ? r : (/다시 시도해|배차가 없|조회된/.test(g(D.body)) ? [] : null); }, function (r) {
      var c = r.filter(function (x) { return x.s === P.sigan; }).sort(function (a, b) { return b.n - a.n; })[0]; if (c && c.n > 0) { goreun(c); return; }
      var h = P.sigan || '00:00', o = r.filter(function (x) { return x.n > 0; }).slice(0, 4), w = si(h) + (c ? ' 차는 자리가 없습니다. ' : ' 차가 예매 목록에 없습니다. ');
      if (!o.length) { jik(w + '그 시각 뒤로 예매할 수 있는 차도 없습니다.'); return; }
      var L = o.map(function (x) { return si(x.s) + ' ' + x.d + ', ' + x.n + '석 남음'; });
      window.gilnunGoreugi = function (t) { var i = L.indexOf(t); if (i >= 0) goreun(o[i]); };
      bo({ dangye: 'goreugi', gari: L, mal: w + '다른 차는 ' + L.map(function (x, i) { return (i + 1) + '번 ' + x; }).join('. ') + '. 번호로 말씀해 주십시오.' });
    }, function () { jik('차편 목록을 읽지 못했습니다. 화면에서 직접 골라 주십시오.'); });
    return;
  }
  if (/readSatsFee/.test(GIL)) {
    var bin = function () { return A(D.querySelectorAll('.seat ul li a')).filter(function (a) { var i = a.querySelector('img'); return i && /seat_off/.test(i.getAttribute('src') || '') && /^\d+$/.test(g(a.querySelector('span'))); }); }, bn = function (a) { return +g(a.querySelector('span')); };
    gidarim(function () { var b = bin(); return b.length ? b : null; }, function (b) {
      var su = b.map(bn).sort(function (x, y) { return x - y; });
      var mae = Math.min(2, Math.max(1, +(P.maesu || 1))), cheot = null;
      function jjok(a) { return (/(좌측|우측)\s*(\S+쪽)/.exec(a.querySelector('img').getAttribute('alt') || '') || [])[0] || ''; }
      function kyeojin() { return A(D.querySelectorAll('.seat ul .on')).map(function (e) { return +g(e.querySelector('span')); }).sort(function (x, y) { return x - y; }); }
      function jaLi(n) { return b.filter(function (x) { return bn(x) === n; })[0]; }
      function yeop(n) { /* 같은 줄 바로 옆 빈자리 */ var l = A(jaLi(n).closest('ul').querySelectorAll('li a')).map(bn), i = l.indexOf(n), r = [l[i + 1], l[i - 1]].filter(function (x) { return su.indexOf(x) >= 0 && Math.abs(x - n) === 1 && jjok(jaLi(x)).slice(0, 2) === jjok(jaLi(n)).slice(0, 2); }); return r[0] || 0; }
      function duMyeong(f) { /* 어른 두 명으로 */
        var ig = D.getElementById('igA'), t = ig && ig.closest('div'), a = t && A(t.querySelectorAll('a')).filter(function (x) { return x !== ig && /^2(명|매)?$/.test(g(x)); })[0];
        if (!a) { f(false); return; } ig.click(); setTimeout(function () { a.click(); setTimeout(function () { f(/^2/.test(g(ig))); }, 700); }, 300);
      }
      function gorn(l) { /* 고른 자리만 켜고, 맞게 켜졌는지 본 뒤 여쭘 */
        A(D.querySelectorAll('.seat ul .on a')).forEach(function (x) { if (l.indexOf(bn(x)) < 0) x.click(); });
        l.forEach(function (n, i) { setTimeout(function () { var a = jaLi(n); if (!/\bon\b/.test(a.parentElement.className)) a.click(); }, i * 700); });
        setTimeout(function () {
          var q = onk(/pcpySats\(/); if (kyeojin().join() !== l.slice().sort(function (x, y) { return x - y; }).join() || !q) { jik(l.join('번, ') + '번 자리를 고르지 못했습니다. 아직 예매되지 않았습니다. 화면에서 직접 골라 주십시오.'); return; }
          var m = /합계\s*([\d,]+)\s*원/.exec(g(D.body));
          bo({ dangye: 'jari_dwe', mal: '' }); window.gilnunGoreugi = function (t) { if (t === '다음으로') nureum(q); };
          setTimeout(function () { bo({ dangye: 'goreugi', gari: ['다음으로'], mal: si(tteo()) + ' 차, 어른 ' + (l.length > 1 ? '두' : '한') + ' 장, ' + l.map(function (n) { var j = jjok(jaLi(n)); return n + '번 자리' + (j ? ', ' + j : ''); }).join(', ') + (m ? ', 모두 ' + m[1] + '원' : '') + '입니다. 아직 예매되지 않았습니다. 이대로 하시려면 1번이라고 말씀하시거나 다음으로를 누르십시오.' }); }, 300);
        }, 1200 + (l.length - 1) * 700);
      }
      window.gilnunJari = function (l) {
        var n = +l[0]; if (!jaLi(n) || n === cheot) { jik(n === cheot ? n + '번은 이미 고르신 자리입니다. 화면에서 다른 자리를 직접 골라 주십시오.' : n + '번은 빈자리가 아닙니다. 화면에서 직접 골라 주십시오.'); return; }
        if (mae === 1) { gorn([n]); return; }
        if (cheot === null) {
          cheot = n; var ye = yeop(n), nam = su.filter(function (x) { return x !== n; }), sun = ye ? [ye].concat(nam.filter(function (x) { return x !== ye; })) : nam;
          bo({ dangye: 'jari', binjari: sun, mal: n + '번을 골랐습니다. 동행인은 몇 번 자리로 할까요? ' + (ye ? '바로 옆은 ' + ye + '번입니다.' : '바로 옆자리는 비어 있지 않습니다. 남은 자리는 ' + nam.slice(0, 10).join(', ') + '번' + (nam.length > 10 ? ' 들' : '') + '입니다.') }); return;
        }
        var c = cheot; duMyeong(function (ok) { if (!ok) { jik('어른 두 명으로 바꾸지 못했습니다. 아직 예매되지 않았습니다. 화면에서 직접 골라 주십시오.'); return; } gorn([c, n]); });
      };
      if (mae > 1 && su.length < 2) { jik(si(tteo()) + ' 차에는 빈자리가 하나뿐이라 두 분이 함께 타실 수 없습니다. 아직 예매되지 않았습니다.'); return; }
      bo({ dangye: 'jari', binjari: su, mal: si(tteo()) + ' 차에 빈자리가 ' + su.length + '개 있습니다. ' + su.slice(0, 12).join(', ') + '번' + (su.length > 12 ? ' 들' : '') + '입니다. ' + (mae > 1 ? '두 분 가운데 첫 자리를 ' : '') + '몇 번 자리에 앉으시겠습니까?' });
    }, function () { jik('빈자리를 읽지 못했습니다. 화면에서 직접 골라 주십시오.'); });
    return;
  }
  if (/readPcpySats/.test(GIL)) {
    gidarim(function () { return D.getElementById('mrsp_Brdt') && D.querySelector('[name=mrsp_Tel_No2]') && D.getElementById('agreement_1'); }, function () {
      var m = /결제\s*금액\s*([\d,]+)\s*원/.exec(g(D.body)), don = m ? m[1] + '원' : '';
      window.gilnunSeungaek = function (o) {
        var hp = o ? String(o.yeonrak || '').replace(/\D/g, '') : '', sg = o ? String(o.saengil || '').replace(/\D/g, '') : '', cha = /^01\d{8,9}$/.test(hp) && /^(19|20)\d{6}$/.test(sg);
        if (cha) [[D.getElementById('mrsp_Brdt'), sg.slice(2)], [D.querySelector('[name=mrsp_Tel_No2]'), hp]].forEach(function (x) { x[0].value = x[1]; ['input', 'keyup', 'change', 'blur'].forEach(function (k) { x[0].dispatchEvent(new Event(k, { bubbles: true })); }); });
        window.gilnunDongui = function () {
          var dw = ['agreement_1', 'agreement_0', 'agreement_2'].map(function (i) { var e = D.getElementById(i); if (e && !e.checked) e.click(); return !!(e && e.checked); }).every(Boolean), c1 = D.getElementById('card1'); if (c1 && !c1.checked) c1.click();
          if (P.txg === '1') { bo(dw ? { dangye: 'gyeolje', mal: '' } : { dangye: 'jikjeop', mal: '동의를 표시하지 못했습니다. 아직 예매되지 않았습니다. 화면에서 직접 표시해 주십시오.' }); return; }
          jik((dw ? '동의를 표시했습니다. ' : '동의를 표시하지 못했습니다. 화면에서 직접 표시해 주십시오. ') + (don ? '결제 금액은 ' + don + '입니다. ' : '') + '이제 카드 선택을 눌러 카드 회사를 고르시면 카드 번호 칸이 나타납니다. 카드 번호와 유효기간, 비밀번호 앞 두 자리를 넣고, 휴대폰이나 카카오뱅크, 토스로 본인 인증을 하십시오. 마지막에 예매하기를 누르시면 바로 결제됩니다.');
        };
        bo({ dangye: 'dongui', mal: (cha ? '생년월일과 휴대폰 번호를 채웠습니다. ' : '설정의 내 서류 보관함, 적어 두기에 휴대폰 번호와 생년월일 여덟 자리가 있으면 길눈이 채워 드립니다. 지금은 직접 넣으셔야 합니다. ') + '표를 사려면 세 가지에 동의하셔야 합니다. 이용약관, 개인정보 수집과 이용, 그리고 휴대폰 번호와 카드 번호, 생년월일을 터미널과 버스 회사, 로카모빌리티에 주는 것입니다. 개인정보는 5년 동안 보관한다고 합니다. 동의라고 말씀하시거나 동의하고 다음을 누르십시오.' });
      };
      bo({ dangye: 'seungaek_yocheong', mal: '' });
    }, function () { jik('카드 정보 화면을 읽지 못했습니다. 화면에서 직접 해 주십시오.'); });
    return;
  }
  if (/tisuMrsInfo/.test(GIL)) { setTimeout(dwi, 1500); return; }
  setTimeout(function () { jik('여기부터는 이 화면에서 직접 해 주십시오.'); }, 1500);
})();
