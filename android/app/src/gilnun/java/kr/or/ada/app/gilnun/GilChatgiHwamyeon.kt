// 안드로이드 길눈 — 길 찾기 탭 새 첫 화면과 목적지 화면들(묶음 b1, 아이폰 GilChatgi.swift 와 같은 차례·같은 말)
// 화면 원칙(아이폰과 같음): 여정이 있으면 지금 차례 한 줄에 "지금 무슨 차례인지"와 그 차례의 단추를 한 자리에.
//   2.7.0 통합 결정: 말로 하기는 2.4.0에 승인된 대로 맨 위 첫 줄(읽지 않은 긴급 공지가 있을 때만 그 한 줄이 위에), 긴급통화서비스는 그 바로 아래(2.6.0 자리)
//   그다음 긴급성 순 — ③ 하던 일 멈추기(무엇이든 진행 중일 때만) ④ 지금 차례(점지도로 걸을까요 / 따라 걷는 중 / 여정 / 목적지 찾기 칸·즐겨찾기·지금 내 자리)
//   ⑤ 그 밖에 펼치기(음향신호기, 가까운 점지도, 되짚어 나가기, QR 찾기, 말로 그린 길, 음성유도기와 승강기, 문 찾기(관리자)) — 기초 시험은 2.57.0부터 설정 탭 더 보기에만
// 맨 위에는 읽지 않은 긴급 공지(GongjiEngine, 있을 때만). 말로 그린 길을 걷는 중·되짚어 나가기 중이면 지금 차례 위에 그 한 줄(다른 묶음의 화면으로 감)
// 안내는 화면이 아니라 안내 엔진(AnnaeEngine)이 맡으므로, 화면을 떠나도, 음악을 틀어도, 폰이 잠겨도 이어집니다.
// 화면은 차례가 바뀔 때만 다시 그림(남은 거리처럼 자주 바뀌는 숫자는 띄우지 않음 — 톡백이 쉬지 않고 떠들지 않게). 차례가 바뀌면 커서를 그 차례의 첫 단추로
// 목록은 다섯씩, 아래에 더 보기와 이전 보기. 줄에 번호 없음. 결과가 나오면 커서를 첫 결과 줄로
// 기존 GilChatgiCheot 의 줄(말로 하기·긴급통화·지금 내 자리·점지도 따라 걷기·음향신호기)은 모두 이 화면에 그대로 있음(자리만 아이폰 차례로)
package kr.or.ada.app.gilnun

import android.content.Context
import android.util.TypedValue
import android.view.KeyEvent
import android.view.View
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.Button
import android.widget.PopupMenu
import android.widget.TextView
import androidx.core.view.ViewCompat
import androidx.core.widget.doAfterTextChanged

/** 다섯씩 보여 주는 목록(아이폰 Mokrok5) — 첫 결과 줄을 돌려줌. 더 보기·이전 보기를 누르면 omgigi(새 시작) */
fun <T> yjMokrok5(t: GilnunActivity, l: List<T>, sijak0: Int, julGeul: (T) -> String, nureum: (T) -> Unit, omgigi: (Int) -> Unit): Button? {
    if (l.isEmpty()) return null
    val sijak = if (sijak0 >= l.size) ((l.size - 1) / 5) * 5 else maxOf(0, sijak0)
    val kkeut = minOf(sijak + 5, l.size)
    var cheot: Button? = null
    for (n in sijak until kkeut) {
        val x = l[n]
        val b = t.danchu(julGeul(x)) { nureum(x) }
        if (cheot == null) cheot = b
    }
    if (kkeut < l.size) t.danchu("더 보기") { omgigi(sijak + 5) }
    if (sijak > 0) t.danchu("이전 보기") { omgigi(maxOf(0, sijak - 5)) }
    return cheot
}

// MARK: 길 찾기 탭 첫 화면

class GilChatgiSae : Hwamyeon("길 찾기") {
    companion object {
        /** 2.44.0 하던 일 멈추기 뒤 한 번 — 커서를 「어디로 가실까요」 칸으로(아이폰과 같음) */
        var kanEuro = false
        /** 2.502.0 하던 일 멈추기 첫 누름 때 — 10초 안에 한 번 더 누르셔야 멈춤 */
        var meomchumHwaginTtae = 0L
        /** 2.516.11 (이사장님 12-28 0시 21분 「왜 키보드가 열려서 버튼을 다 가리는건지」) 하던 일 멈추기를 누른 때 — 편집창을 닫고 2초 동안 「글로 적어 찾기」를 받지 않음(아이폰과 같음) */
        var meomchumKkeutTtae = 0L
        var pyeonjipDatgi = false
    }
    private var mal = ""
    private var jeokgi = false   // 2.516.0 (이사장님 12-24 16시 46분, 아이폰과 같음) 편집창은 「글로 적어 찾기」를 누를 때만 엶
    private var jeokgiYeolja = false
    private var yeojeongPyeol = false
    /** 2.60.0 (261017-A48) 「탈것 바꾸기」 줄 — 누르신 뒤 다시 그리면 커서를 이 줄에 둠 */
    private var talgeotDan: View? = null
    private var talgeotChojeom = false
    private var ttaraPyeol = false
    private var geuBakkPyeol = false
    private var geurinGiun = ""
    private var cheot: View? = null
    // 2.31.0 (261009-A19, 이사장님 승인 2026-10-09 남산, 아이폰 2.60.0과 같음) 편집창에 글자를 넣으시는 동안 화면을 다시 그리지 않음 —
    //   위아래 줄이 생기거나 사라지지 않고 편집창이 여정 칸으로 바뀌지 않음. 편집을 마치시면 미뤄 둔 다시 그리기를 함
    private var pyeonjip = false
    private var miruneun = false

    override fun chaeugi(t: GilnunActivity) {
        cheot = null
        pyeonjip = false
        geurinGiun = giun()
        val jm = JeomEngine
        val y = YeojeongEngine.jigeum
        val mu = JeomEngine.muleum

        // ⓪ 읽지 않은 긴급 공지 — 있을 때만 맨 위(알림 묶음)
        GongjiEngine.gingeupJul(t)
        // 2.22.0 새 판이 있을 때만 — 안내와 단추를 한 자리에
        Ollim.julMal(t)?.let { m -> t.danchu(m) { Ollim.olligi(t) } }
        // 2.30.0 통화로 멈춘 방송이 있으면 — 통화가 끝난 뒤 한 번 누르면 이어 들음(이사장님 승인 2026-10-09)
        if (Bangsong.jeonhwaDwi && Bangsong.itda) {
            t.danchu("방송 이어 듣기 — ${Bangsong.jemok.ifEmpty { Bangsong.jong.ireum }}") { Bangsong.ieoDeutgi(); t.dasiGeurigi() }
        }
        // 2.503.0 (261208, 이사장님 승인 「1」, 아이폰과 같음) 여정 미리 듣기 — 짠 계획을 움직이지 않고 차례마다
        run {
            val mi = YeojeongMiri
            val mh: (String) -> Unit = { Sori.mal(it) }
            val mg = mi.gye
            if (mg != null) {
                val k = minOf(mi.i, mg.gugan.size - 1)
                t.danchu("여정 미리 듣기 — ${mg.mokjeok}까지 ${mg.gugan.size}차례 가운데 ${GilGyehoek.chasu[minOf(k, 7)]} 차례: ${GilGyehoek.talMal(mg.gugan[k].tal)} ${mg.gugan[k].mok}까지. 누르시면 이 차례를 다시 들려 드립니다") { mi.dasi(mh, true) }
                t.danchu("다음 차례 듣기") { mi.daeum(mh, true); t.dasiGeurigi() }
                t.danchu("이전 차례 듣기") { mi.ijeon(mh, true); t.dasiGeurigi() }
                t.danchu(if (GilGyehoek.jigeum == null) "이 길로 출발 — 첫 차례 안내 시작" else "미리 듣기 마치고 하던 안내 이어 가기") { mi.chulbal(mh); t.dasiGeurigi() }
                t.danchu("미리 듣기 그만") { mi.geuman(); Sori.mal("미리 듣기를 마칩니다."); t.dasiGeurigi() }
            } else if (GilGyehoek.jigeum != null || GilGyehoek.jeanJung != null) {
                t.danchu("여정 미리 듣기 — 움직이지 않고 차례마다 미리 들어 보기") { mi.sijak(mh, true); t.dasiGeurigi() }
            }
        }
        // ③ 하던 일 멈추기 — 접지 않고(이사장님 승인 1)
        // 2.20.0 무엇이 진행 중이든 아니든 늘 맨 위에(이사장님 승인 2026-10-06, 아이폰 2.52.0과 같음)
        // 2.502.0 (261206, 이사장님 승인 「그래」, 아이폰과 같음) 길 안내·버스 안내 중이면 처음 누르실 때 여쭙고, 10초 안에 한 번 더 누르셔야 멈춤
        t.danchu("하던 일 멈추기 — 안내를 모두 멈추고 새 목적지 찾기") {
            val ilJung = YeojeongEngine.jigeum != null || BeoseuTagi.sangtae != BeoseuTagi.Sangtae.EOPSEUM
            val now = System.currentTimeMillis()
            if (ilJung && now - meomchumHwaginTtae > 10000) {
                meomchumHwaginTtae = now
                Girok.namgi("meomchum_hwagin")
                Sori.mal("길 안내 중입니다. 정말 멈추시려면 한 번 더 누르십시오.", MalGeup.GYEONGGO)
            } else {
                meomchumHwaginTtae = 0L
                AnnaeEngine.haneunIlMeomchum()
            }
        }
        if (!Seoljeong.bopokJaem && !Seoljeong.cheotAnnae) {
            // 2.20.0 처음 안내는 첫 화면을 바꾸지 않고 한 줄로
            t.danchu("처음 안내 — 흰지팡이 당부와 보폭 재기, 처음 한 번") { t.yeolgi(CheotAnnaeHwamyeon()) }
        }
        // 말로 그린 길을 걷는 중이거나 되짚어 나가기 중이면 지금 차례 위에(속 화면을 떠나도 찾기 쉽게)
        if (MalgilEngine.geotneun) {
            t.danchu("말로 적은 나만의 길 — 따라 걷는 중, ${MalgilEngine.jemok}") { t.yeolgi(MalgilHwamyeon()) }
        }
        if (DoeEngine.sangtae != DoeEngine.Sangtae.SWIM) {
            t.danchu(if (DoeEngine.sangtae == DoeEngine.Sangtae.GIEOK) "되짚어 나가기 — 길을 기억하는 중, 나가실 때 누르십시오" else "되짚어 나가기 — 나가는 길 안내 중") {
                t.yeolgi(DoeHwamyeon())
            }
        }

        // ④ 지금 차례
        when {
            mu != null -> {
                // 2.109.0 (261126 이사장님 지시) 맞는 점지도가 여럿이면 등급 높은 것부터 하나씩 단추로
                if (mu.hubo.size > 1) {
                    mu.hubo.forEachIndexed { i, h ->
                        val bt = t.danchu((if (i == 0) "지금 바로 걷기 — 첫째" else if (i == 1) "이 점지도로 바꾸기 — 둘째" else "이 점지도로 바꾸기 — 셋째") + ", ${h.deungMal}") { JeomEngine.muleumGoreugi(i) }
                        if (i == 0) cheot = bt
                    }
                } else {
                    cheot = t.danchu("지금 바로 걷기 — ${mu.julMal}") { JeomEngine.muleumDap(true) }
                }
                // 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙) 점지도가 있으면 위성으로 걷기 단추를 두지 않음. 곧 저절로 첫째 점지도로 걷기 시작
            }
            jm.bulleoneun -> {
                cheot = t.danchu("점지도를 불러오는 중입니다 — 그만두기") { JeomEngine.geuman() }   // 2.49.0 아이폰과 같게
            }
            jm.gil != null -> ttaraPan(t)
            y != null -> yeojeongPan(t, y)
            else -> {
              if (pyeonjipDatgi) { pyeonjipDatgi = false; jeokgi = false; mal = ""; try { (t.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager)?.hideSoftInputFromWindow(t.window.decorView.windowToken, 0) } catch (x: Exception) {} }
              if (!jeokgi && mal.isEmpty()) {
                t.danchu("어디로 가실까요 — 글로 적어 찾기") {
                    if (System.currentTimeMillis() - meomchumKkeutTtae < 2000) { Girok.namgi("jeokgi_mageum", mapOf("dwi" to "meomchum")); return@danchu }
                    jeokgi = true; jeokgiYeolja = true; kanEuro = true; t.dasiGeurigi() }
              } else {
                val e = t.ipryeok("어디로 가실까요 — 이름이나 주소를 넣고 엔터", false)
                e.setText(mal)
                if (jeokgiYeolja) {
                    jeokgiYeolja = false
                    e.post { try { e.requestFocus(); (t.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager)?.showSoftInput(e, 0) } catch (x: Exception) {} }
                }
                if (kanEuro) { kanEuro = false; t.chojeomJul(e) }
                // 2.31.0 여러 줄 — 긴 이름을 넣어도 글자가 옆으로 밀려 흐르지 않고 아래로 줄을 바꿈(엔터는 그대로 찾기)
                e.setSingleLine(false)
                e.setHorizontallyScrolling(false)
                e.maxLines = 4
                e.setRawInputType(android.text.InputType.TYPE_CLASS_TEXT)
                e.imeOptions = EditorInfo.IME_ACTION_SEARCH
                e.doAfterTextChanged { mal = it?.toString() ?: "" }
                e.setOnFocusChangeListener { _, f ->
                    pyeonjip = f
                    if (f) MalHagi.pyeonjipSijak()
                    else {
                        MalHagi.pyeonjipKkeut()
                        if (miruneun) { miruneun = false; if (t.wiHwamyeon === this && giun() != geurinGiun) t.dasiGeurigi() }
                    }
                }
                e.setOnEditorActionListener { v, actionId, ev ->
                    val enter = actionId == EditorInfo.IME_ACTION_SEARCH || actionId == EditorInfo.IME_ACTION_DONE ||
                        (ev != null && ev.keyCode == KeyEvent.KEYCODE_ENTER && ev.action == KeyEvent.ACTION_DOWN)
                    if (!enter) return@setOnEditorActionListener false
                    val q = v.text.toString().replace("\n", " ").trim()
                    if (q.isNotEmpty()) {
                        pyeonjip = false
                        jeokgi = false; mal = ""
                        MalHagi.pyeonjipKkeut()
                        try {
                            (t.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager)?.hideSoftInputFromWindow(v.windowToken, 0)
                        } catch (x: Exception) {}
                        // 2.63.0 (261017-A51, 이사장님 승인 2026-10-17) 자동 입력 — 엔터를 치면 맨 위 후보로(딱 맞는 이름이면 그것, 역·정류장·터미널로 끝나면 적으신 그대로 찾기)
                        val h = Chajeun.wi(q)
                        if (h != null) t.yeolgi(MokjeokHwamyeon(h.j)) else t.yeolgi(ChatgiGyeolgwaHwamyeon(q))
                    }
                    true
                }
                // 2.63.0 (261017-A51, 이사장님 승인 2026-10-17) 자동 입력 — 요즘 찾으신 곳과 즐겨찾기에서 맞는 곳 세 줄까지(웹 길눈 jachu.js에서 옮김, 아이폰과 같음)
                Chajeun.huboDalgi(t, e)
                t.danchu("적기 그만두기 — 자판 닫기") {
                    mal = ""; jeokgi = false; pyeonjip = false; MalHagi.pyeonjipKkeut()
                    try { (t.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager)?.hideSoftInputFromWindow(e.windowToken, 0) } catch (x: Exception) {}
                    t.dasiGeurigi()
                }
              }
                t.danchu(if (NaeGeurigi.geurineun) "점지도 — 나만의 길을 그리는 중" else "점지도 — 둘레의 점지도와 나만의 길") { t.yeolgi(JeomMokrokHwamyeon()) }   // 2.505.0 겉으로(이사장님 「맞아」 12-18)
                t.danchu("즐겨찾기 — 자주 가는 곳") { t.yeolgi(JeulgyeoHwamyeon()) }
                t.danchu("요즘 찾으신 곳 — 다시 한 번에 가기") { t.yeolgi(ChajeunHwamyeon()) }   // 2.63.0
                t.danchu("차 부르기 — 복지콜, 교통약자 콜, 정기 호출") { t.yeolgi(ChaBureugiHwamyeon()) }   // 2.29.0 이사장님 승인
                t.danchu("교통편 — 기차, 고속버스, 시외버스, 여객선 시간표") { t.yeolgi(GyotongHwamyeon()) }   // 2.63.0
                t.danchu("지금 내 자리 듣기") { AnnaeEngine.jigeumJari() }
            }
        }

        // 2.43.0 (261014-A31, 이사장님 승인 2026-10-14 「1」) 길 찾기 첫 화면 차례를 아이폰과 같게 — 지금 내 자리 듣기 다음에 말로 하기, 긴급통화서비스
        //   (사용법 책·동영상을 한 가지 차례로 설명하려고. 예전 자리: 맨 위 첫 줄)
        // ① 말로 하기 — 큰 단추(2.4.0 대표님 승인 자리를 지킴 — 통합 결정). 글자는 그 자리에서만 바꿈(화면을 다시 그리지 않음)
        val mb = t.danchu(MalHagi.danchuGeul) { MalHagi.dudeurim() }
        mb.minHeight = t.dp(96)
        mb.setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
        mb.contentDescription = "말로 하기"   // 2.45.0 아이폰과 같게 — 화면낭독기는 「말로 하기」로 읽음
        val dv = t.geul(malDapGeul())
        dv.visibility = if (MalHagi.dapMal.isEmpty()) View.GONE else View.VISIBLE
        MalHagi.byeonhwa = {
            if (t.wiHwamyeon === this) {
                mb.text = MalHagi.danchuGeul
                dv.text = malDapGeul()
                dv.visibility = if (MalHagi.dapMal.isEmpty()) View.GONE else View.VISIBLE
            }
        }

        // ② 긴급통화서비스 — 말로 하기 바로 아래(2.6.0 승인 자리, 아이폰도 말로 하기 바로 다음). 요청 중·통화 중이면 통화 화면으로 가는 단추(글자만 그 자리에서 바꿈)
        val gb = t.danchu(ginGeupGeul()) { t.yeolgi(GinGeupHwamyeon()) }
        GinGeup.byeonhwa = {
            if (t.wiHwamyeon === this) {
                val n = ginGeupGeul()
                if (gb.text.toString() != n) gb.text = n
            }
        }


        // ⑤ 그 밖에 펼치기
        t.pyeolchigi("그 밖에", geuBakkPyeol) { geuBakkPyeol = !geuBakkPyeol }
        if (geuBakkPyeol) {
            t.danchu("주변 신호기 살피기 — 있는지, 블루투스로 울릴 수 있는지") { t.sinhogiHagi { SinhogiEngine.juByeonSalpigi() } }   // 2.13.0
            t.danchu("음향신호기 울리기 — 신호 안내") { t.sinhogiHagi { SinhogiEngine.ulligi(2) } }
            t.danchu("음향신호기 울리기 — 위치 안내") { t.sinhogiHagi { SinhogiEngine.ulligi(1) } }
            val chatgiDanchu = t.danchu(if (SinhogiEngine.chatneunJung) "음향신호기 찾기 멈추기" else "음향신호기 찾기 — 가까워질수록 소리가 빨라집니다") {
                if (SinhogiEngine.chatneunJung) {
                    SinhogiEngine.chatgiKkeugi("음향신호기 찾기를 멈췄습니다.")
                    t.dasiGeurigi()
                } else {
                    t.sinhogiHagi {
                        SinhogiEngine.chatgiKyeogi()
                        Sori.mal("음향신호기 찾기를 켭니다. 가까워질수록 소리가 빨라집니다. 다시 누르시면 멈춥니다.")
                        if (t.wiHwamyeon === this) t.dasiGeurigi()
                    }
                }
            }
            // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 찾기가 저절로 끝나면(1분·바로 앞·블루투스 꺼짐) 글자만 그 자리에서 되돌림(긴급통화 단추와 같은 방식)
            SinhogiEngine.byeonhwaDalgi("gilChatgi") {
                if (t.wiHwamyeon === this) {
                    val n = SinhogiEngine.chatgiGeul
                    if (chatgiDanchu.text.toString() != n) chatgiDanchu.text = n
                }
            }
            t.danchu("되짚어 나가기 — 들어온 길로 혼자 나오기") { t.yeolgi(DoeHwamyeon()) }
            t.danchu("QR 찾기 — 카메라로 둘레의 QR 저절로 찾기") { t.yeolgi(QrChatgiHwamyeon()) }
            t.danchu("음성유도기와 승강기 — 가까운 역의 음성유도기, 엘리베이터") { t.yeolgi(YudoHwamyeon()) }
            // 2.7.0 b3 문 찾기 — 안드로이드는 관리자 시험 중(나스 음악 열쇠가 있는 폰에서만)
            if (KameraGwanli.boim(t)) t.danchu("문 찾기 — 관리자 시험 중, 문 둘레 글자로 문 찾기") { t.yeolgi(MunChatgiHwamyeon()) }
            // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 기초 시험은 설정 탭 더 보기에만 둠(아이폰과 같게)
        }

        // 차례가 바뀔 때만 다시 그림(톡백 커서가 흔들리지 않게)
        val dasi: () -> Unit = {
            if (pyeonjip) miruneun = true   // 2.31.0 편집 중에는 미룸
            else if (t.wiHwamyeon === this && giun() != geurinGiun) t.dasiGeurigi()
        }
        YeojeongEngine.byeonhwa = dasi
        JeomEngine.byeonhwa = dasi
        TalgeotJikimi.byeonhwa = dasi   // 2.36.0

        // 지금 차례가 있으면 커서를 그 차례의 첫 단추로(화면을 처음 그릴 때)
        cheot?.let { t.chojeomJul(it) }
    }

    private var boinGiun = ""

    override fun boilttae(t: GilnunActivity) {
        // 차례가 바뀌어 다시 그렸으면 커서를 그 차례의 첫 단추로(아이폰 accessibilityFocused 와 같음)
        // 2.60.0 (261017-A48) 「탈것 바꾸기」를 누르셨으면 커서를 그 줄에
        if (talgeotChojeom) { talgeotChojeom = false; talgeotDan?.let { t.chojeomOmgigi(it) }; boinGiun = geurinGiun; return }
        if (boinGiun.isNotEmpty() && boinGiun != geurinGiun) cheot?.let { t.chojeomOmgigi(it) }
        boinGiun = geurinGiun
    }

    /** 화면 얼개를 정하는 것들 — 이것이 바뀔 때만 다시 그림 */
    private fun giun(): String {
        val jm = JeomEngine
        val y = YeojeongEngine.jigeum
        val sb = StringBuilder()
        sb.append(if (JeomEngine.muleum != null) "M" else "-")
        sb.append(if (Bangsong.jeonhwaDwi && Bangsong.itda) "J" else "-")   // 2.30.0 방송 이어 듣기
        sb.append(if (jm.bulleoneun) "B" else "-")
        sb.append(if (MalgilEngine.geotneun) "L" else "-").append(DoeEngine.sangtae.name)
        sb.append(if (jm.gil != null) (if (jm.dochakHam) "D" else (if (jm.dwit) "R" else "G")) else "-")
        if (y != null) {
            sb.append(y.danggye.raw).append('|').append(y.mokjeok.ireum).append('|').append(YeojeongEngine.talgeot.raw)
            y.jiha?.let { sb.append("|j").append(it.ipguDochak).append(it.kkeutnam).append(JihacheolEngine.kkeutJjimjak).append(it.to) }
            y.beoseu?.let { sb.append("|b").append(it.dochak).append(it.jeongryujang.ireum) }
        }
        sb.append(if (TalgeotJikimi.naerimMureum) "N" else "-")   // 2.36.0 내리셨는지 여쭙기
        sb.append(if (YeojeongEngine.talgeotPyeolchim) "P" else "-")   // 2.60.0 탈것 목록 펼침
        sb.append(if (YeojeongEngine.jinanMureum) "J" else "-").append(if (YeojeongEngine.dochakMureum) "D" else "-")   // 2.62.0 지난 여정·도착 여쭙기
        sb.append(JeomPan.giun())   // 2.7.0 b2 — 문이 여럿이 되거나 함께 시험 번호가 생기면 다시 그림
        return sb.toString()
    }

    /** 점지도 따라 걷는 동안(아이폰 TtaraPan — 안드로이드에 있는 것만) */
    private fun ttaraPan(t: GilnunActivity) {
        val jm = JeomEngine
        if (jm.dochakHam) {
            cheot = t.danchu("목적지에 닿았습니다 — 되돌아가기, 이 길을 거꾸로 걷기") { jm.doedoragagi() }
            t.danchu("따라 걷기 마치기 — 여정 끝내기") { jeomGeuman() }
            return
        }
        cheot = t.danchu((if (jm.dwit) "되돌아가는 중" else "점지도 따라 걷는 중") + " — 지금 어디입니까") { jm.jigeumEodiDeutgi() }
        JeomPan.dareunMun(t)         // 2.49.0 (261015-A37, 이사장님 승인) 다른 문으로 — 아이폰처럼 지금 어디입니까 바로 아래
        t.danchu("다음에 무엇이 있습니까") { Sori.mal(jm.daeumMuotMal()) }
        t.danchu("여기야 — 만진 표시로 자리 맞추기") { MalHagi.yeogiDanchu() }   // 2.504.0 (261217-A123, 아이폰과 같음)
        JeomPan.ttaraChuga(t)        // 여기 문제 있어요, 도움 청하기
        t.pyeolchigi("따라 걷기 다른 할 일", ttaraPyeol) { ttaraPyeol = !ttaraPyeol }
        if (ttaraPyeol) {
            // 2.49.0 아이폰 차례 — 여기 걸렸어요, 탈것에서 내렸습니다, 지금 내 자리 듣기, 방금 한 말 다시 듣기, 길목, 버스 정류장, 함께 시험
            JeomPan.ttaraPyeolChuga(t)
            t.danchu("그만 걷기 — 따라 걷기와 여정을 마칩니다") { jeomGeuman() }
        }
    }

    /** 따라 걷기를 마침 — JeomEngine.geuman 이 잇는 자리(yeojeongKkeut)로 여정도 함께 끝냄(아이폰과 같음) */
    private fun jeomGeuman() {
        JeomEngine.geuman()
    }

    /** 여정 머리 — 지금 차례 한 줄과 그 차례의 큰 단추를 한 자리에(아이폰 YeojeongPan) */
    private fun yeojeongPan(t: GilnunActivity, yj: Yeojeong) {
        val a = AnnaeEngine
        // 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음) 여정 계획을 따라가는 중이면 지금 차례와 남은 차례
        GilGyehoek.jigeum?.let { gp ->
            val k = minOf(gp.i, gp.gugan.size - 1)
            t.danchu("여정 계획 — ${gp.mokjeok}까지 ${gp.gugan.size}차례 가운데 ${GilGyehoek.chasu[minOf(gp.i, 7)]} 차례: ${GilGyehoek.talMal(gp.gugan[k].tal)} ${gp.gugan[k].mok}까지. 누르시면 남은 차례를 말씀드립니다") {
                Sori.mal(GilGyehoek.namEunMal())
            }
            if (gp.i + 1 < gp.gugan.size) {
                val n = gp.gugan[gp.i + 1]
                t.danchu("다음 차례로 넘기기 — ${GilGyehoek.talMal(n.tal)} ${n.mok}까지") {
                    GilGyehoek.daeum("danchu")?.let { MalHagi.gyehoekGuganSijak(it, "다음 차례로 넘어갑니다. 지금 계신 곳에서 이 차례가 시작되는 곳까지 가는 길부터 안내합니다. ") }
                }
            }
            t.danchu("여정 계획 그만 — 지금 하던 안내는 그대로") {
                GilGyehoek.geuman("danchu")
                Sori.mal("여정 계획을 그만둡니다.")
            }
        }
        val mok = yj.mokjeok.ireum
        val b = yj.beoseu
        val g = yj.jiha
        if (b != null && yj.danggye == Danggye.TANEUN_GOT_KKAJI) {
            if (b.dochak) {
                cheot = t.danchu("${b.jeongryujang.ireum} 정류장에 닿았습니다 — 버스에 탔습니다, 버스 안 안내") { a.beoseuTatda() }
                t.danchu("오는 버스 듣기") { Beoseu.douchak(b.jeongryujang) { m -> Sori.mal(m) } }
            } else {
                cheot = t.danchu("${b.jeongryujang.ireum} 정류장까지 걸어가는 중 — 지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                t.danchu("버스에 탔습니다 — 버스 안 안내") { a.beoseuTatda() }
            }
        } else if (g != null && (yj.danggye == Danggye.TANEUN_GOT_KKAJI || yj.danggye == Danggye.TANEUN_JUNG)) {
            if (yj.danggye == Danggye.TANEUN_GOT_KKAJI && !g.ipguDochak) {
                cheot = t.danchu("${g.ipgu.ireum}까지 걸어가는 중 — 지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                t.danchu("열차에 탔습니다 — 지나는 역 알려 주기") { JihacheolEngine.tatda(false) }
            } else if (yj.danggye == Danggye.TANEUN_GOT_KKAJI) {
                cheot = t.danchu("${g.ipgu.ireum}에 닿았습니다 — 열차에 탔습니다, 지나는 역 알려 주기") { JihacheolEngine.tatda(false) }
            } else if (g.kkeutnam || JihacheolEngine.kkeutJjimjak) {
                cheot = t.danchu("${g.to}역에 ${if (g.kkeutnam) "닿았습니다" else "거의 오신 것 같습니다"} — 밖으로 나왔습니다, 남은 길 걸어서 안내") { a.naeryeotdaDanchu() }
            } else {
                cheot = t.danchu("${g.to}역까지 지하철로 가는 중 — 몇 정거장 남았습니까") { a.hyeonhwang() }
            }
        } else {
            when (yj.danggye) {
                Danggye.NAM_EUN_GIL ->
                    cheot = t.danchu("${mok}까지 걸어가는 중 — 지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                Danggye.TANEUN_JUNG -> {
                    val tn = Annae.talgeotIreum(YeojeongEngine.talgeot)   // 2.48.0 부른 콜이면 그 이름으로
                    cheot = t.danchu("${mok}까지 $tn${Annae.ro(tn)} 가는 중 — 내렸습니다, 남은 길 걸어서 안내") { a.naeryeotdaDanchu() }
                    t.danchu("지금 어떻게 가고 있습니까") { a.hyeonhwang() }
                }
                Danggye.DOCHAK ->
                    cheot = t.danchu("${mok}에 도착했습니다 — 여정 끝내기") { a.kkeut() }
                else -> {
                    cheot = t.danchu("${mok}까지 — 걸어가기, 걷는 안내 시작") {
                        // 맞는 점지도가 있으면 한 번 여쭘
                        a.georeoGagiBoda(yj.mokjeok.jangso) { q -> if (q != null) Sori.mal(q) }
                    }
                    t.danchu("차에 탔습니다 — 차 안 안내 시작") { a.chaTatda() }
                    // 2.60.0 (261017-A48, 이사장님 승인 2026-10-17) 기차·배도 처음부터
                    t.danchu("기차에 탔습니다 — 기차 안 안내 시작") { a.talgeotBarojapgi(Talgeot.GICHA) }
                    t.danchu("배에 탔습니다 — 배 안 안내 시작") { a.talgeotBarojapgi(Talgeot.SEONBAK) }
                }
            }
        }
        // 2.62.0 (261017-A50, 이사장님 승인 2026-10-17) 지난 여정·도착을 여쭌 바로 그 자리에 대답 단추(웹 길눈에서 옮김, 아이폰과 같음)
        if (YeojeongEngine.dochakMureum) t.danchu("${mok}에 도착했습니다 — 여정 끝내기") { a.kkeut() }
        if (YeojeongEngine.jinanMureum) {
            t.danchu("지난 여정 끝내기 — 예상 도착 시간이 30분 넘게 지났습니다") { a.kkeut() }
            t.danchu("이어서 가기 — ${mok}까지 안내를 이어 갑니다") { YeojeongEngine.ieogaGagi() }
        }
        // 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 「내리셨습니까」를 여쭌 바로 그 자리에 대답 단추(아이폰과 같음)
        if (TalgeotJikimi.naerimMureum && yj.danggye == Danggye.TANEUN_JUNG) {
            t.danchu("아직 ${Annae.talgeotIreum(YeojeongEngine.talgeot)}에 타고 있습니다 — 안내 이어 가기") { TalgeotJikimi.ajikTago() }
        }
        // 2.36.0 (261011-A1, 이사장님 승인 2026-10-11 「1」) 탈것 바로잡기를 펼치기 밖, 맨 위 큰 단추 바로 아래에(아이폰과 같음)
        // 2.37.0 (261012-A25, 이사장님 지시 2026-10-12) 「무엇을 타고 계신가요」로 여쭙고 차·걷기도 넣음, 남은 길을 걷는 차례에도 보임 —
        //   복지콜이 막혀 서 있자 앱이 걷는다고 고집해 바로잡기 어려웠던 일. 지금 알고 있는 것은 빼고 나머지만(아이폰 2.65.0과 같음)
        if (yj.danggye == Danggye.TANEUN_JUNG || yj.danggye == Danggye.NAM_EUN_GIL || (g != null && yj.danggye == Danggye.TANEUN_GOT_KKAJI)) {
            val jigeum = if (yj.danggye == Danggye.NAM_EUN_GIL) Talgeot.GEOREUM else YeojeongEngine.talgeot
            val alGo = when (jigeum) {
                Talgeot.GEOREUM -> "걷고 계신 것으로"
                Talgeot.JIHACHEOL -> "지하철을 타고 계신 것으로"
                else -> { val n = Annae.talgeotIreum(jigeum); "$n${Annae.eulReul(n)} 타고 계신 것으로" }   // 2.48.0 부른 콜이면 「복지콜을」
            }
            // 2.60.0 (261017-A48, 이사장님 승인 2026-10-17) 평소에는 「탈것 바꾸기」 한 줄만 — 누르시거나 「탈것 바꿔」라고 하시면 목록을 펼침.
            //   길눈이 스스로 탈것을 바꾸었을 때와 내리셨는지 여쭐 때는 저절로 펼침. 고르시면 다시 접음(아이폰 2.90.0과 같음)
            //   (KTX 부산행에서 기차로 정하신 뒤에도 다섯 단추가 늘 남아 있던 일)
            val pyeol = YeojeongEngine.talgeotPyeolchim || (TalgeotJikimi.naerimMureum && yj.danggye == Danggye.TANEUN_JUNG)
            talgeotDan = t.danchu(if (pyeol) "무엇을 타고 계신가요? 지금은 $alGo 알고 있습니다 — 탈것 목록 접기"
                                  else "탈것 바꾸기 — 지금은 $alGo 알고 있습니다") {
                talgeotChojeom = true
                if (pyeol) { YeojeongEngine.talgeotMokrokJeopgi(); Sori.mal("탈것 목록을 접었습니다.") }
                else { YeojeongEngine.talgeotMokrokPyeolgi(false); Sori.mal("탈것 목록을 펼쳤습니다. 바로 아래에서 고르십시오.") }
            }
            if (pyeol) {
                listOf(Talgeot.CHA to "차를 타고 있습니다", Talgeot.GEOREUM to "걷고 있습니다", Talgeot.GICHA to "기차를 타고 있습니다",
                    Talgeot.BEOSEU to "버스를 타고 있습니다", Talgeot.JIHACHEOL to "지하철을 타고 있습니다", Talgeot.SEONBAK to "배를 타고 있습니다")
                    .filter { it.first != jigeum }
                    .forEach { (tg, geul) ->
                        val gl = if (tg == Talgeot.CHA) Annae.talgeotIreum(Talgeot.CHA).let { "$it${Annae.eulReul(it)} 타고 있습니다" } else geul   // 2.48.0 부른 콜이면 「복지콜을 타고 있습니다」
                        t.danchu(gl) {
                            if (tg == Talgeot.GEOREUM) a.naeryeotda(mal = "걷고 계신 것으로 알겠습니다. 점지도가 있는지 확인해 드리겠습니다.")
                            else a.talgeotBarojapgi(tg)
                        }
                    }
            }
        }
        if (yj.danggye != Danggye.DOCHAK) {
            t.pyeolchigi("여정 다른 할 일", yeojeongPyeol) { yeojeongPyeol = !yeojeongPyeol }
            if (yeojeongPyeol) {
                // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 타고 가는 중이거나 지하철 안내 중이면 언제나 탈것 바로잡기 단추를 바로 둠
                //   (예전에는 지하철 안내 중에는 숨어 있어 잘못 본 지하철을 바로잡을 수 없었음, 아이폰과 같음)
                if (yj.danggye == Danggye.TANEUN_JUNG || (g != null && yj.danggye == Danggye.TANEUN_GOT_KKAJI)) {
                    // 걷기(내렸습니다)는 지하철 안내 중일 때만 — 차·버스 안이면 맨 위 큰 단추가 이미 「내렸습니다」
                    if (g != null) {
                        t.danchu((if (yj.danggye == Danggye.TANEUN_JUNG) "밖으로 나왔습니다" else "걸어서 갑니다") + " — 남은 길 걸어서 안내") { a.naeryeotdaDanchu() }
                    }
                    t.danchu("그 밖의 탈것 바로잡기 — 지금 ${Annae.talgeotIreum(YeojeongEngine.talgeot)}${Annae.ro(Annae.talgeotIreum(YeojeongEngine.talgeot))} 알고 있습니다") { t.yeolgi(TalgeotHwamyeon()) }
                }
                t.danchu("지금 내 자리 듣기") { a.jigeumJari() }
                t.danchu("여정 끝내기 — 목적지를 바꾸실 때도") { a.kkeut() }
            }
        }
    }

    private fun ginGeupGeul() = when (GinGeup.sangtae) {
        GinGeupSangtae.EOPSEUM -> "보아드림 서비스 — 가족·지인, 자원봉사자, 해설사에게 화상통화"   // 2.45.0 아이폰과 같게
        GinGeupSangtae.YOCHEONG -> "보아드림 요청 중 — 통화 화면으로"
        else -> "보아드림 통화 중 — 통화 화면으로"
    }

    private fun malDapGeul() = "들은 말 — ${MalHagi.deureunMal}. 길눈 — ${MalHagi.dapMal}"
}

// MARK: 찾은 곳 목록

/** 찾은 곳 목록 — 결과만 남기고 커서를 첫 줄로 */
class ChatgiGyeolgwaHwamyeon(private val mal: String) : Hwamyeon("$mal 찾기") {
    private var gyeolgwa: List<Jangso>? = null
    private var mothbadeum = false
    private var chatneun = false
    private var sijak = 0
    private var t0: GilnunActivity? = null
    private var cheot: View? = null
    private var chojeomHal = false

    override fun chaeugi(t: GilnunActivity) {
        t0 = t
        cheot = null
        if (gyeolgwa == null && !mothbadeum && !chatneun) chatgi()
        val g = gyeolgwa
        if (g != null) {
            if (g.isEmpty()) {
                cheot = t.geul("$mal — 찾지 못했습니다. 뒤로 가셔서 달리 적어 보십시오.", true)
            } else {
                cheot = yjMokrok5(t, g, sijak, { j -> "${j.ireum} — ${j.juso}${geoMal(j)}" }, { j -> t.yeolgi(MokjeokHwamyeon(j)) }) { s ->
                    sijak = s; chojeomHal = true; t.dasiGeurigi()
                }
            }
        } else if (mothbadeum) {
            cheot = t.danchu("찾기를 받지 못했습니다. 통신이 끊겼을 수 있습니다 — 다시 찾기") { chatgi(); t.dasiGeurigi() }
        } else {
            t.geul("$mal 찾는 중입니다.", true)
        }
    }

    override fun boilttae(t: GilnunActivity) {
        if (!chojeomHal) return
        chojeomHal = false
        cheot?.let { t.chojeomOmgigi(it) }
    }

    private fun geoMal(j: Jangso): String {
        val w = Wichi.jigeum ?: return ""
        // 2.504.0 (261210-A108, 이사장님 승인 「1」, 아이폰과 같음) 검색 목록에도 시 방향 — 「9시 방향 약 1.2킬로미터」
        val b = Wichi.hapBang
        val bang = if (b < 0) "" else "${Jeomjido.sigyeBanghyang(b, Jeomjido.bangwi(w.lat, w.lon, j.lat, j.lon))}시 방향 약 "
        return ", " + bang + Annae.geoMal(Wichi.geori(w.lat, w.lon, j.lat, j.lon))
    }

    private fun chatgi() {
        mothbadeum = false
        chatneun = true
        Chatgi.jangso(mal) { r ->
            chatneun = false
            if (r != null) { gyeolgwa = r; sijak = 0 } else mothbadeum = true
            val t = t0 ?: return@jangso
            chojeomHal = true
            if (t.wiHwamyeon === this) t.dasiGeurigi()
        }
    }
}

// MARK: 정한 곳

/** 정한 곳 — 걸어가기, 차로 가기, 지하철로, 버스로, 즐겨찾기에 담기 */
class MokjeokHwamyeon(private val j: Jangso) : Hwamyeon(j.ireum) {
    private var damam = false
    private var chaengPyeol = false   // 2.63.0
    private var baram = ""

    override fun chaeugi(t: GilnunActivity) {
        // 2.63.0 (261017-A51, 이사장님 승인 2026-10-17) 섬이면 육지 교통편을 내놓지 않고 타는 공항·항구를(웹 길눈 seom.js에서 옮김, 아이폰과 같음)
        val w = Wichi.jigeum
        val sm = Seom.chatgi(j)?.takeIf { !Seom.anIn(it, w) }
        // 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음) 먼 곳·섬이면 길눈이 짠 가장 알맞은 길을 맨 위에
        if (w != null && (Wichi.geori(w.lat, w.lon, j.lat, j.lon) > 30_000 || sm != null)) {
            GilGyehoek.jjagi(w.lat, w.lon, j).firstOrNull()?.let { gp ->
                t.danchu("길눈이 짠 길 — ${GilGyehoek.galraeMal(gp)}로, 모두 ${gp.gugan.size}차례, 대략 ${GilGyehoek.bunMal(gp.chong)}. 누르시면 이 길로 안내 시작") {
                    Jeulgyeo.sseum(j)
                    GilGyehoek.jeanHagi(listOf(gp))
                    GilGyehoek.hwakjeong()?.let { gu ->
                        t.cheotHwamyeonEuro(null)
                        MalHagi.gyehoekGuganSijak(gu, GilGyehoek.jeanMal(gp, true))
                    }
                }
                gp.gugan.forEachIndexed { k, u ->
                    t.geul("${GilGyehoek.chasu[minOf(k, 7)]}, ${GilGyehoek.talMal(u.tal)} ${u.mok}까지 대략 ${GilGyehoek.bunMal(u.bun)}")
                }
                t.geul("걸리는 시간은 보통 때의 어림입니다.")
            }
        }
        if (sm != null) {
            t.geul(Seom.malGoreugi(sm, w), true)
            for ((g, m) in Seom.taneungot(sm, w, true).take(3))
                t.danchu("비행기로 — ${g.ireum}" + (if (m > 0) ", 여기서 ${Annae.geoMal(m)}" else "") + Seom.ttaeKkori("bihaeng")) { t.yeolgi(MokjeokHwamyeon(Jangso(g.ireum, "", g.lat, g.lon))) }
            for ((g, m) in Seom.taneungot(sm, w, false).take(3))
                t.danchu("배로 — ${g.ireum}" + (if (m > 0) ", 여기서 ${Annae.geoMal(m)}" else "") + Seom.ttaeKkori("bae")) { t.yeolgi(MokjeokHwamyeon(Jangso(g.ireum, "", g.lat, g.lon))) }
            t.danchu("교통편 — 여객선 시간표") { t.yeolgi(GyotongHwamyeon()) }
        } else {
        t.danchu("${j.ireum}${geoMal()} — 걸어가기, 걷는 안내 시작") {
            Jeulgyeo.sseum(j)
            // 맞는 점지도가 있으면 "점지도로 걸을까요, 위성으로 걸을까요" 한 번 여쭘(점지도를 먼저 권함)
            AnnaeEngine.georeoGagiBoda(j) { q -> if (q != null) Sori.mal(q) }
            t.cheotHwamyeonEuro(null)
        }
        // 2.60.0 (261017-A48, 이사장님 승인 2026-10-17) 기차로 가기·배로 가기 — 먼 기차역이면 기차를, 항구·여객터미널이면 배를 맨 앞 가까이에
        //   (부산역을 목적지로 정하고 기차가 없어 차로 가기를 누르셔야 했던 일, 아이폰 2.90.0과 같음)
        val gicha = gichaMok(); val bae = baeMok()
        if (gicha) gichaDanchu(t)
        if (bae) baeDanchu(t)
        t.danchu("차로 가기 — 차에 탔거나 곧 탑니다, 차 안 안내 시작") {
            Jeulgyeo.sseum(j)
            AnnaeEngine.chaTagi(j)
            t.cheotHwamyeonEuro(null)
        }
        if (!gicha) gichaDanchu(t)
        if (!bae) baeDanchu(t)
        // 2.63.0 지하철이 다니는 고장에서만(웹 길눈 seom.js 2026-09-08), 지금 시각에 끊겼을 만하면 그렇다고
        if (Seom.jicheolItna(j.lat, j.lon) || (w != null && Seom.jicheolItna(w.lat, w.lon)))
            t.danchu("지하철로 가기 — 가까운 역, 갈아타기, 나갈 출구를 찾아 드립니다" + Seom.ttaeKkori("jicheol")) { t.yeolgi(JihacheolGilHwamyeon(j)) }
        t.danchu("버스로 가기 — 가까운 정류장과 오는 버스" + Seom.ttaeKkori("beoseu")) { t.yeolgi(BeoseuChatgiHwamyeon(j)) }
        if (w != null && Wichi.geori(w.lat, w.lon, j.lat, j.lon) > 25_000) t.danchu("교통편 — 기차, 고속버스, 시외버스, 여객선 시간표") { t.yeolgi(GyotongHwamyeon()) }
        }
        // 2.63.0 목적지가 공항·항구면 「타기 전에 챙길 것」
        val jong = Seom.taneungosinga(j.ireum)
        if (jong != null) {
            t.pyeolchigi("타기 전에 챙길 것", chaengPyeol) { chaengPyeol = !chaengPyeol }
            if (chaengPyeol) {
                for (m in Seom.chaenggim[jong] ?: emptyList()) t.geul(m, true)
                if (j.ireum.contains("인천") && jong == "bihaenggi") t.geul(Seom.incheonAnsim, true)
                if (jong == "bae") {
                    var bb: android.widget.Button? = null
                    bb = t.danchu(if (baram.isEmpty()) "그곳 바람 알아보기" else baram) {
                        Seom.baramMal(j.lat, j.lon) { m -> baram = m ?: "바람을 알아보지 못했습니다."; bb?.text = baram; Sori.mal(baram) }
                    }
                }
            }
        }
        if (damam || Jeulgyeo.itna(j)) {
            t.geul("즐겨찾기에 담겨 있습니다.", true)
        } else {
            var b: Button? = null
            b = t.danchu("즐겨찾기에 담기") {
                if (damam) return@danchu
                Jeulgyeo.damgi(j)
                damam = true
                b?.text = "즐겨찾기에 담겨 있습니다."   // 그 자리에서 글자만 바꿈(커서가 흔들리지 않게)
                Sori.mal("즐겨찾기에 담았습니다.")
            }
        }
        t.geul("주소 — ${j.juso}", true)
    }

    private fun geoMal(): String {
        val w = Wichi.jigeum ?: return ""
        return ", 여기서 " + Annae.geoMal(Wichi.geori(w.lat, w.lon, j.lat, j.lon))
    }

    private fun gichaDanchu(t: GilnunActivity) {
        t.danchu("기차로 가기 — 기차에 탔거나 곧 탑니다, 기차 안 안내 시작") {
            Jeulgyeo.sseum(j)
            AnnaeEngine.talgeotRoGagi(j, Talgeot.GICHA)
            t.cheotHwamyeonEuro(null)
        }
    }
    private fun baeDanchu(t: GilnunActivity) {
        t.danchu("배로 가기 — 배에 탔거나 곧 탑니다, 배 안 안내 시작") {
            Jeulgyeo.sseum(j)
            AnnaeEngine.talgeotRoGagi(j, Talgeot.SEONBAK)
            t.cheotHwamyeonEuro(null)
        }
    }
    /** 목적지가 기차역이고 여기서 25킬로미터 넘게 멂(자리를 모르면 기차역이기만 하면) */
    private fun gichaMok(): Boolean {
        val yeok = GichaYeok.mokrok.any { j.ireum.startsWith(it.ireum + "역") } ||
            (j.ireum.contains("역") && GichaYeok.gakkaun(j.lat, j.lon, 500.0) != null)
        if (!yeok) return false
        val w = Wichi.jigeum ?: return true
        return Wichi.geori(w.lat, w.lon, j.lat, j.lon) >= 25_000
    }
    /** 목적지가 항구·여객터미널·선착장 */
    private fun baeMok(): Boolean {
        val n = j.ireum
        return listOf("여객터미널", "여객선", "선착장", "항구", "부두", "나루터", "도선장").any { n.contains(it) } ||
            n.endsWith("항") || n.contains("항 ") || n.contains("항여객")
    }
}

// MARK: 즐겨찾기

/** 즐겨찾기 — 줄에는 이름 하나. 지우기는 톡백 동작(동작 메뉴의 즐겨찾기에서 지우기)이나 길게 누르기로 */
class JeulgyeoHwamyeon : Hwamyeon("즐겨찾기") {
    private var sijak = 0
    private var pyeol = false
    private var ireum = ""
    private var allim = ""
    private var chojeomHal = false
    private var cheot: View? = null

    override fun chaeugi(t: GilnunActivity) {
        cheot = null
        val l = Jeulgyeo.mokrok
        if (l.isEmpty()) {
            t.geul("아직 담은 곳이 없습니다. 목적지를 찾아 고르신 뒤 즐겨찾기에 담기를 누르시면 여기에 모입니다. 아래 펼치기에서 지금 자리를 담으실 수도 있습니다.", true)
        } else {
            val sj = if (sijak >= l.size) ((l.size - 1) / 5) * 5 else sijak
            sijak = sj
            val kkeut = minOf(sj + 5, l.size)
            for (n in sj until kkeut) {
                val h = l[n]
                val b = t.danchu("${h.ireum} — ${h.juso}") { t.yeolgi(MokjeokHwamyeon(h.jangso)) }
                if (cheot == null) cheot = b
                ViewCompat.addAccessibilityAction(b, "즐겨찾기에서 지우기") { _, _ -> jiugi(t, h); true }
                b.setOnLongClickListener { v ->
                    val pm = PopupMenu(t, v)
                    pm.menu.add("즐겨찾기에서 지우기")
                    pm.setOnMenuItemClickListener { jiugi(t, h); true }
                    pm.show()
                    true
                }
            }
            if (kkeut < l.size) t.danchu("더 보기") { sijak = sj + 5; chojeomHal = true; t.dasiGeurigi() }
            if (sj > 0) t.danchu("이전 보기") { sijak = maxOf(0, sj - 5); chojeomHal = true; t.dasiGeurigi() }
        }
        t.pyeolchigi("지금 자리를 즐겨찾기에 담기", pyeol) { pyeol = !pyeol }
        if (pyeol) {
            val e = t.ipryeok("이름 — 예: 집, 사무실", false)
            e.setText(ireum)
            e.doAfterTextChanged { ireum = it?.toString() ?: "" }
            var av: TextView? = null
            t.danchu("지금 자리를 이 이름으로 담기") { jigeumDamgi(t, e, av) }
            val avv = t.geul(allim)
            avv.visibility = if (allim.isEmpty()) View.GONE else View.VISIBLE
            av = avv
        }
    }

    override fun boilttae(t: GilnunActivity) {
        if (!chojeomHal) return
        chojeomHal = false
        cheot?.let { t.chojeomOmgigi(it) }
    }

    private fun jiugi(t: GilnunActivity, h: JeulgyeoHang) {
        Jeulgyeo.jiugi(h)
        Sori.mal("${h.ireum}, 즐겨찾기에서 지웠습니다.")
        chojeomHal = true
        if (t.wiHwamyeon === this) t.dasiGeurigi()
    }

    private fun allimHagi(av: TextView?, m: String) {
        allim = m
        av?.text = m
        av?.visibility = View.VISIBLE
        Sori.mal(m)
    }

    private fun jigeumDamgi(t: GilnunActivity, e: android.widget.EditText, av: TextView?) {
        val nm = e.text.toString().trim()
        if (nm.isEmpty()) { allimHagi(av, "이름을 먼저 적어 주십시오."); return }
        val w = Wichi.jigeum
        if (w == null) { allimHagi(av, "아직 위치를 잡는 중입니다."); return }
        if (w.ochae > 30) {
            allimHagi(av, "지금은 위성이 흐려 자리가 ${w.ochae.toInt()}미터쯤 어긋날 수 있습니다. 밖으로 나가 다시 담아 주십시오.")
            return
        }
        allim = "주소를 알아보는 중입니다."
        av?.text = allim
        av?.visibility = View.VISIBLE
        Chatgi.juso(w.lat, w.lon) { juso ->
            if (juso == null) {
                allimHagi(av, "주소를 받지 못했습니다. 통신을 확인하신 뒤 다시 눌러 주십시오.")
                return@juso
            }
            if (Jeulgyeo.damgi(Jangso(nm, juso, w.lat, w.lon))) {
                ireum = ""
                allim = "$nm — $juso, 즐겨찾기에 담았습니다."
                Sori.mal(allim)
                if (t.wiHwamyeon === this) t.dasiGeurigi()   // 목록에 새 줄이 생기므로 다시 그림
            } else {
                allimHagi(av, "같은 이름이나 같은 자리가 이미 담겨 있습니다.")
            }
        }
    }
}
