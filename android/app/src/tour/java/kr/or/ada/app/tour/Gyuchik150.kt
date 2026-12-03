// LVD투어스튜디오 안드로이드 — 1.5.0 투어 글쓰기 덜기, 토큰(유료 AI) 없이 규칙으로 (판 1.5.0, 빌드 261204-T12, 새방클, 이사장님 승인 261204 「1」)
//   ① 말로 지점 채우기 — 「말로 대본 쓰기」의 넣을 칸 「저절로 나누기」: 받아쓴 말을 문장마다 알맞은 칸으로 나눔(칸 이름을 말하면 그 칸으로), 먼저 알리고 「붙이기」로
//   ② 메모 정리하기 — 받아쓴 현장 메모의 군말 빼기·잇단 같은 낱말 줄이기·시계 숫자·문장 나누기 뒤 ①로
//   ③ 규칙으로 고치기 — 왼쪽·오른쪽 → 9시·3시 방향, 더듬어 → 만져, 말로 적은 시계 숫자 → 숫자. 이쪽·저쪽·분면은 알림만
// 규칙은 웹 lvdts_sae150.js(G150) · 아이폰 Gyuchik150.swift 와 같음 — 같은 글이면 같은 결과
package kr.or.ada.app.tour

object Gyuchik150 {
    val KAN = listOf("text" to "대본", "access" to "이동 구간 안내", "touch" to "만져 볼 것", "safe" to "조심할 것", "gpos" to "현장영상해설사 위치")
    fun ireum(k: String) = KAN.firstOrNull { it.first == k }?.second ?: "대본"
    private val SU = listOf("열두" to 12, "열하나" to 11, "열한" to 11, "열" to 10, "아홉" to 9, "여덟" to 8, "일곱" to 7, "여섯" to 6,
        "다섯" to 5, "네" to 4, "넷" to 4, "세" to 3, "셋" to 3, "두" to 2, "둘" to 2, "한" to 1, "하나" to 1)
    private val BUHO = listOf("줄 바꿔" to "\n", "줄바꿔" to "\n", "줄 바꾸기" to "\n", "줄바꾸기" to "\n", "줄바꿈" to "\n", "다음 줄" to "\n",
        "마침표" to ".", "쉼표" to ",", "물음표" to "?", "느낌표" to "!")
    private val PYOJI = listOf("현장영상해설사 위치" to "gpos", "해설사 위치" to "gpos", "이동 구간 안내" to "access", "이동 구간" to "access",
        "만져 볼 것" to "touch", "만져볼 것" to "touch", "조심할 것" to "safe", "대본" to "text")
    private val W_SAFE = listOf("조심", "위험", "주의", "미끄러", "미끄럽", "부딪", "차가 다니", "차가 지나", "자전거", "오토바이", "웅덩이", "턱이", "턱을", "문턱", "낮은 천장", "머리 위")
    private val W_TOUCH = listOf("만져", "만지", "손으로", "손끝", "손바닥", "결이", "차갑", "차가운", "따뜻", "매끈", "매끄러", "거칠", "촉감", "감촉", "우툴두툴", "오돌토돌")
    private val W_ACC = listOf("계단", "걸음", "미터", "걸어", "걸으", "돌아", "지나", "따라", "직진", "엘리베이터", "점자블록", "오르막", "내리막", "건너", "이동", "나아가")
    private val FILLER = setOf("어", "어어", "어어어", "음", "음음", "으음", "흠", "에", "에에", "아아")
    private val KKEUT = Regex("(니다|세요|어요|아요|에요|예요|해요|지요|네요|군요|죠)(?=\\s)")

    private fun sp(t: String) = Regex(" *\\n *").replace(Regex("[ \\t]+").replace(t, " "), "\n").trim()
    /** 시계 숫자만 — 말로 한 「열두 시 방향」 → 「12시 방향」 */
    fun sigye(t0: String): String {
        var t = t0
        for ((w, n) in SU) t = Regex("(^|[^가-힣])$w ?시 ?(방향|쪽)").replace(t) { m -> m.groupValues[1] + "${n}시 " + m.groupValues[2] }
        return Regex("(\\d{1,2}) *시 *(방향|쪽)").replace(t, "$1시 $2")
    }
    /** 말한 글 다듬기 — 시계 숫자, 부호 말 */
    fun dadeum(t0: String): String {
        var t = sigye(t0)
        for ((w, b) in BUHO) t = t.replace(w, b)
        t = Regex(" +([.,?!])").replace(t, "$1")
        return sp(t)
    }
    /** 문장 나누기 */
    fun munjang(t0: String): List<String> {
        val t = KKEUT.replace(t0, "$1.")
        val out = mutableListOf<String>(); val cur = StringBuilder()
        for (c in t) {
            cur.append(c)
            if (c == '.' || c == '!' || c == '?' || c == '\n') {
                val x = cur.toString().replace("\n", " ").trim()
                if (x.isNotEmpty() && x != ".") out.add(x)
                cur.setLength(0)
            }
        }
        val y = cur.toString().trim()
        if (y.isNotEmpty()) out.add(if (Regex("[.!?]$").containsMatchIn(y)) y else "$y.")
        return out
    }
    fun gareugi(m: String): String {
        if (Regex("(저는|제가|해설사는)").containsMatchIn(m) && Regex("(서 ?있|섭니다|서서|자리|위치)").containsMatchIn(m)) return "gpos"
        if (W_SAFE.any { m.contains(it) }) return "safe"
        if (W_TOUCH.any { m.contains(it) }) return "touch"
        if (W_ACC.any { m.contains(it) }) return "access"
        return "text"
    }
    class Mun(var kan: String, val m: String, val jeong: Boolean)
    /** ① 칸 저절로 나누기 */
    fun nanugi(t0: String): List<Mun> {
        val t = KKEUT.replace(dadeum(t0), "$1.")
        val re = Regex("(" + PYOJI.joinToString("|") { it.first.replace(" ", " ?") } + ")( ?칸)?")
        val segs = mutableListOf<Pair<String, String>>()
        var last = 0; var kan = ""
        for (m in re.findAll(t)) {
            if (m.range.first < last) continue
            val ap = t.substring(0, m.range.first).trim()
            if (!(ap.isEmpty() || Regex("[.!?]$").containsMatchIn(ap))) continue
            val end = m.range.last + 1
            if (end < t.length && !Regex("[\\s.,:]").matches(t[end].toString())) continue
            segs.add(kan to t.substring(last, m.range.first))
            val nm = m.groupValues[1].replace(" ", "")
            kan = PYOJI.firstOrNull { it.first.replace(" ", "") == nm }?.second ?: "text"
            last = end
            while (last < t.length && Regex("[\\s.,:]").matches(t[last].toString())) last++
        }
        segs.add(kan to (if (last < t.length) t.substring(last) else ""))
        val out = mutableListOf<Mun>()
        for ((k, sg) in segs) for (x in munjang(sg)) out.add(Mun(if (k.isEmpty()) gareugi(x) else k, x, k.isNotEmpty()))
        return out
    }
    /** ② 메모 정리하기 */
    fun jeongri(t0: String): String {
        val t1 = Regex("[ \\t]+").replace(t0, " ")
        val o = StringBuilder(); var prev = ""; val tok = StringBuilder()
        fun naegi() {
            if (tok.isEmpty()) return
            val x = tok.toString(); val bare = Regex("[.,?!…~]+$").replace(x, "")
            if (bare in FILLER) { if (Regex("[.?!]$").containsMatchIn(x) && o.isNotEmpty()) o.append(x.substring(bare.length)) }
            else if (!(bare == prev && bare.isNotEmpty())) { prev = bare; o.append(x) }
            tok.setLength(0)
        }
        for (c in t1) { if (c == ' ' || c == '\n') { naegi(); o.append(c) } else tok.append(c) }
        naegi()
        var t = Regex(" +([.,?!])").replace(o.toString(), "$1")
        t = Regex("([.,?!]){2,}").replace(t, "$1"); t = Regex("^[ ,.]+").replace(t, "")
        return munjang(dadeum(t)).joinToString(" ")
    }
    /** ③ 규칙으로 고치기 */
    private val GOCHIM = listOf(
        Triple("(^|[^(가-힣])(왼쪽|왼편)", "9시 방향", true),
        Triple("(^|[^(가-힣])(오른쪽|오른편)", "3시 방향", true),
        Triple("(^|[^가-힣])좌측(?!\\s*(상단|하단))", "9시 방향", true),
        Triple("(^|[^가-힣])우측(?!\\s*(상단|하단))", "3시 방향", true),
        Triple("더듬어", "만져", false), Triple("더듬으", "만지", false), Triple("더듬는", "만지는", false))
    class Gochim(val t: String, val il: List<String>, val namun: List<String>)
    fun gochigi(t0: String): Gochim {
        var t = t0; val il = mutableListOf<String>()
        for ((pat, to, pre) in GOCHIM) {
            var n = 0; val ws = LinkedHashSet<String>()
            t = Regex(pat).replace(t) { m ->
                n++; val p = if (pre) m.groupValues[1] else ""
                ws.add(m.value.substring(p.length)); p + to
            }
            if (n > 0) il.add(ws.joinToString("·") + " → " + to + " (${n}곳)")
        }
        val d = sigye(t); if (d != t) { il.add("말로 적은 시계 숫자 → 숫자"); t = d }
        val namun = mutableListOf<String>()
        if (Regex("(^|[^가-힣])(이쪽|저쪽)").containsMatchIn(t)) namun.add("이쪽·저쪽 — 어느 시 방향인지 정해 고쳐 주십시오")
        if (t.contains("더듬")) namun.add("더듬 — 만져로 고쳐 주십시오")
        if (t.contains("분면")) namun.add("분면 — 좌측 상단처럼 풀어 써 주십시오")
        return Gochim(t, il, namun)
    }
}

/** 나누기·고치기 미리 들은 것 */
internal object G150St {
    var spotId = ""; var geul = ""
    var miri: List<Gyuchik150.Mun> = listOf()
    class Go(val spotId: String, val kan: String, val t: String)
    var go: List<Go> = listOf(); var goIl: List<String> = listOf(); var goNamun: List<String> = listOf()
    fun yoyak(): String {
        val su = HashMap<String, Int>(); for (x in miri) su[x.kan] = (su[x.kan] ?: 0) + 1
        return Gyuchik150.KAN.filter { su[it.first] != null }.joinToString(", ") { it.second + " ${su[it.first]}문장" }
    }
}

/** 말로 대본 쓰기에서 「저절로 나누기」로 받아쓴 글이 오면 미리 나눔 */
internal fun TourActivity.g150Batgi(s: Spot, t: String) {
    if (G150St.spotId != s.id) G150St.geul = ""
    G150St.spotId = s.id
    G150St.geul = if (G150St.geul.isEmpty()) t else G150St.geul + " " + t
    g150Miri()
}
internal fun TourActivity.g150Miri() {
    G150St.miri = Gyuchik150.nanugi(G150St.geul)
    if (G150St.miri.isEmpty()) malhae("나눌 글이 없습니다.")
    else malhae("칸마다 이렇게 나뉩니다. " + G150St.yoyak() + ". 문장마다 칸을 바꿀 수 있습니다. 붙이기를 누르면 붙습니다.")
    draw()
}
private fun TourActivity.g150GochimSalpi(k: Kos, spots: List<Spot>) {
    val go = mutableListOf<G150St.Go>(); val il = mutableListOf<String>(); val namun = mutableListOf<String>()
    for (s in spots) for ((key, nm) in Gyuchik150.KAN) {
        val v = if (key == "text") k.spotText(s) else s.s(key)
        if (v.isEmpty()) continue
        val r = Gyuchik150.gochigi(v); val lab = k.spotLab(s) + " " + nm
        if (r.t != v) { go.add(G150St.Go(s.id, key, r.t)); il.add(lab + ": " + r.il.joinToString(", ")) }
        for (x in r.namun) namun.add("$lab: $x")
    }
    G150St.go = go; G150St.goIl = il; G150St.goNamun = namun
    malhae(if (il.isEmpty()) "규칙으로 바꿀 곳이 없습니다." + (if (namun.isEmpty()) "" else " 손으로 고칠 곳은 ${namun.size}군데 있습니다.")
           else "${il.size}군데를 이렇게 바꿉니다. " + il.joinToString(". ") + ". 고치기를 누르면 바뀝니다." + (if (namun.isEmpty()) "" else " 손으로 고칠 곳도 ${namun.size}군데 있습니다."))
    draw()
}

/** 지점 한 화면에 붙는 1.5.0 묶음 — 칸 나누기 미리 듣기·메모 정리·규칙으로 고치기 */
internal fun TourActivity.gyuchik150(k: Kos, s: Spot) {
    geul("말로 지점 채우기 · 메모 정리 · 규칙으로 고치기", jemok = true)
    geul("위 「말로 대본 쓰기」에서 넣을 칸을 「저절로 나누기」로 고르고 말하면, 문장마다 알맞은 칸으로 나누어 여기서 먼저 알려 드립니다. 아래 칸에 글을 직접 쳐도 됩니다.", jakge = true)
    kan("나눌 글", if (G150St.spotId == s.id) G150St.geul else "") { G150St.spotId = s.id; G150St.geul = it }
    danchu("칸 나누기 미리 듣기") { G150St.spotId = s.id; g150Miri() }
    memosOf(s).forEachIndexed { i, m ->
        val tx = m.optString("text")
        if (tx.isNotBlank()) danchu("${i + 1}번 메모 정리하기") {
            val t = Gyuchik150.jeongri(tx)
            if (G150St.spotId != s.id) G150St.geul = ""
            G150St.spotId = s.id
            G150St.geul = if (G150St.geul.isEmpty()) t else G150St.geul + " " + t
            malhae("정리한 메모를 나눌 글에 넣었습니다. $t")
            g150Miri()
        }
    }
    if (G150St.spotId == s.id && G150St.miri.isNotEmpty()) {
        geul("칸마다 이렇게 나뉩니다: " + G150St.yoyak() + ".")
        G150St.miri.forEachIndexed { i, x ->
            danchu("${i + 1}. ${x.m}" + (if (x.jeong) " (말로 정한 칸)" else "") + " — " + Gyuchik150.ireum(x.kan) + ". 누르면 칸을 바꿉니다") {
                android.app.AlertDialog.Builder(this).setTitle("이 문장을 넣을 칸").setItems(Gyuchik150.KAN.map { it.second }.toTypedArray()) { _, j ->
                    x.kan = Gyuchik150.KAN[j].first; malhagi(Gyuchik150.KAN[j].second + " 칸으로 바꿨습니다."); draw()
                }.setNegativeButton("그만두기", null).show()
            }
        }
        danchu("붙이기", keun = true) {
            var n = 0
            for (x in G150St.miri) {
                if (x.kan == "text") k.setSpotText(s, MalDaebon.ipgi(k.spotText(s), x.m)) else s.d.put(x.kan, MalDaebon.ipgi(s.s(x.kan), x.m))
                n++
            }
            G150St.miri = listOf(); G150St.geul = ""
            bakkwim(); malhae("${n}문장을 칸마다 붙였습니다."); draw()
        }
    }
    danchu("이 지점 규칙으로 고치기") { g150GochimSalpi(k, listOf(s)) }
    danchu("모든 지점 규칙으로 고치기") { g150GochimSalpi(k, k.allSpots) }
    if (G150St.goIl.isNotEmpty()) {
        geul("${G150St.goIl.size}군데를 이렇게 바꿉니다.")
        G150St.goIl.forEachIndexed { i, x -> geul("${i + 1}. $x") }
        danchu("고치기", keun = true) {
            for (x in G150St.go) { val sp2 = k.spot(x.spotId) ?: continue; if (x.kan == "text") k.setSpotText(sp2, x.t) else sp2.d.put(x.kan, x.t) }
            val n = G150St.go.size
            G150St.go = listOf(); G150St.goIl = listOf(); G150St.goNamun = listOf()
            bakkwim(); malhae("${n}군데를 고쳤습니다. 앞 글은 판 되돌리기에 남습니다."); draw()
        }
    }
    if (G150St.goNamun.isNotEmpty()) {
        geul("뜻을 알아야 해서 바꾸지 않은 곳(손으로 고쳐 주십시오):")
        G150St.goNamun.forEachIndexed { i, x -> geul("${i + 1}. $x") }
    }
}
