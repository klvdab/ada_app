// 2.502.0 (261206, 이사장님 승인 2026-12-06 「1」) 역무원·공항·여객선터미널에 전화 — 아이폰 YeokJeonhwa.swift 와 같음
// 까닭: 길눈 묻고 답하기 4번(12월 6일 9시 18분) 「역무원에게 전화 걸기가 안 됩니다」 — 길눈에 그 기능이 처음부터 없었음.
// 자료: assets/yeok_jeonhwa.json(지하에서 통신이 끊겨도 쓰게 앱에 담음)
//   y: 철도역 1,099곳 [역 이름, 노선, 운영기관, 전화, 갈래, 위도, 경도] — 국가철도공단 철도데이터포털 표준데이터 역사정보(2026-06-30)
//      갈래 yeok(역 사무실로 바로) · gongyong(몇 역이 함께 쓰는 번호) · daepyo(운영기관 대표번호·고객센터) · eopseum(번호 없음)
//   g: 공항 3개 번호, b: 여객선터미널 19곳(없는 곳은 가보고싶은섬)
// 걸기 전에 늘 「○○에 전화할까요?」를 여쭙고(콜 걸기와 같은 물음), 차 부르기 기록에는 넣지 않음.
package kr.or.ada.app.gilnun

import org.json.JSONObject

internal object YeokJeonhwa {
    class Yeok(val ireum: String, val seon: String, val gigwan: String, val jeonhwa: String, val galrae: String, val lat: Double, val lon: Double) {
        /** 괄호 앞 이름(양재(서초구청) → 양재) */
        val bon: String get() = ireum.substringBefore("(").trim()
    }
    class Got(val ireum: String, val jeonhwa: String, val jeonhwa2: String, val sigan: String, val galrae: String, val bigo: String, val byeolching: List<String>)

    /** 앱은 GilnunActivity 가 assets 에서 읽어 줌 */
    var ilgeum: () -> String? = { null }
    private var ilgeotna = false
    private val yeokDeul = mutableListOf<Yeok>()
    private val gonghang = mutableListOf<Got>()
    private val bae = mutableListOf<Got>()

    /** 이 표시가 붙은 번호는 차 부르기가 아니라 여기서 겁니다 */
    const val PYOSI = "yeokjeonhwa|"

    private fun ilgi() {
        if (ilgeotna) return
        ilgeotna = true
        val s = try { ilgeum() } catch (e: Exception) { null } ?: return
        try {
            val o = JSONObject(s)
            val y = o.optJSONArray("y")
            if (y != null) for (i in 0 until y.length()) {
                val r = y.optJSONArray(i) ?: continue
                if (r.length() < 7) continue
                yeokDeul.add(Yeok(r.optString(0), r.optString(1), r.optString(2), r.optString(3), r.optString(4), r.optDouble(5), r.optDouble(6)))
            }
            fun got(x: JSONObject): Got {
                val a = x.optJSONArray("a")
                val l = mutableListOf<String>()
                if (a != null) for (i in 0 until a.length()) l.add(a.optString(i))
                return Got(x.optString("i"), x.optString("t"), x.optString("t2"), x.optString("s"), x.optString("k"), x.optString("b"), l)
            }
            o.optJSONArray("g")?.let { for (i in 0 until it.length()) it.optJSONObject(i)?.let { x -> gonghang.add(got(x)) } }
            o.optJSONArray("b")?.let { for (i in 0 until it.length()) it.optJSONObject(i)?.let { x -> bae.add(got(x)) } }
        } catch (e: Exception) { }
    }

    // MARK: 말 알아듣기

    /** 역무원·역·공항·터미널에 전화하라는 말인가(콜 이야기는 차 부르기로) */
    fun malInga(z: String): Boolean {
        val t = z.replace(" ", "")
        if (t.contains("콜") || t.contains("택시")) return false
        val bureum = listOf("전화", "걸어", "걸자", "걸까", "연결", "통화", "불러", "부르").any { t.contains(it) }
        if (!bureum) return false
        return listOf("역무원", "역무실", "역사무실", "역직원", "역에", "역으로", "역에다", "역안내",
            "안내데스크", "안내센터", "공항에", "공항으로", "공항안내", "공항고객센터", "안심여행센터",
            "터미널에", "터미널로", "여객선", "선착장", "가보고싶은섬").any { t.contains(it) }
    }

    sealed class Gyeolgwa {
        class Geolgi(val k: NnKol.Kol, val mal: String) : Gyeolgwa()
        class Malman(val mal: String) : Gyeolgwa()
    }

    /** 말과 지금 자리로 걸 곳을 고름 — 말에 이름이 있으면 그곳, 없으면 가까운 역(600미터 안) */
    fun chatgi(z: String, w: Pair<Double, Double>?): Gyeolgwa {
        ilgi()
        val t = z.replace(" ", "")
        if (t.contains("공항") || t.contains("안심여행센터")) return gonghangChatgi(t)
        if (t.contains("터미널") || t.contains("여객선") || t.contains("선착장") || t.contains("가보고싶은섬") || t.contains("배타는")) return baeChatgi(t)
        ireumYeok(t, w)?.let { return yeokGyeolgwa(it, false) }
        if (w == null) return Gyeolgwa.Malman("지금 자리를 알 수 없어 가까운 역을 찾지 못했습니다. 약수역 역무실에 전화해 줘처럼 역 이름을 함께 말씀해 주십시오.")
        val g = gakkaunYeok(w.first, w.second)
        if (g == null || g.second > 600) return Gyeolgwa.Malman("600미터 안에 역이 없습니다. 약수역 역무실에 전화해 줘처럼 역 이름을 함께 말씀해 주십시오.")
        return yeokGyeolgwa(g.first, true)
    }

    /** 말에 든 역 이름(가장 긴 이름) — 같은 이름이 여러 노선이면 말씀하신 노선, 가까운 쪽 */
    private fun ireumYeok(t: String, w: Pair<Double, Double>?): Yeok? {
        var choe = mutableListOf<Yeok>()
        var gil = 0
        for (y in yeokDeul) {
            val b = y.bon.replace(" ", "")
            if (b.isEmpty() || !t.contains(b + "역")) continue
            if (b.length > gil) { gil = b.length; choe = mutableListOf(y) } else if (b.length == gil) choe.add(y)
        }
        if (choe.isEmpty()) return null
        val h = (1..9).firstOrNull { t.contains("${it}호선") }?.let { "${it}호선" }
        if (h != null) choe.firstOrNull { it.seon.contains(h) }?.let { return it }
        if (w != null) return choe.minByOrNull { Wichi.geori(w.first, w.second, it.lat, it.lon) }
        return choe.firstOrNull { it.galrae == "yeok" } ?: choe.first()
    }

    fun gakkaunYeok(lat: Double, lon: Double): Pair<Yeok, Double>? {
        ilgi()
        var choe: Pair<Yeok, Double>? = null
        for (y in yeokDeul) {
            val m = Wichi.geori(lat, lon, y.lat, y.lon)
            if (choe == null || m < choe.second) choe = y to m
        }
        return choe
    }

    private fun yeokGyeolgwa(y: Yeok, gakkai: Boolean): Gyeolgwa {
        val ireum = y.bon + "역"
        val seon = if (y.seon.isEmpty()) "" else " " + y.seon
        val apmal = if (gakkai) "가장 가까운 역은 $ireum${seon}입니다. " else ""
        if (y.galrae == "eopseum" || y.jeonhwa.isEmpty()) {
            return Gyeolgwa.Malman(apmal + "${ireum}은 공개된 전화번호가 없습니다. 개찰구 옆 호출 단추나 승강장의 비상전화로 역 직원을 부르실 수 있습니다. 급하시면 도와줘라고 말씀하시면 보아드림 서비스로 현장영상해설사에게 요청합니다.")
        }
        return when (y.galrae) {
            "daepyo" -> {
                val k = NnKol.Kol("${y.gigwan} 고객센터", y.jeonhwa, PYOSI + ireum + seon)
                val gm = if (y.gigwan == "한국철도공사") "코레일은 역마다 전화번호를 공개하지 않아 " else "이 역은 역 사무실 번호가 따로 없어 "
                Gyeolgwa.Geolgi(k, apmal + gm + "${y.gigwan} 고객센터로 겁니다. 고객센터에 ${ireum}에 있다고 말씀하시면 역으로 이어 줍니다. 전화할까요?")
            }
            "gongyong" -> Gyeolgwa.Geolgi(NnKol.Kol("$ireum 역무실", y.jeonhwa, PYOSI + ireum + seon),
                apmal + "$ireum$seon 역무실에 전화할까요? 이웃 역과 함께 쓰는 번호입니다.")
            else -> Gyeolgwa.Geolgi(NnKol.Kol("$ireum 역무실", y.jeonhwa, PYOSI + ireum + seon), apmal + "$ireum$seon 역무실에 전화할까요?")
        }
    }

    private val KAC = listOf("김포", "김해", "제주", "청주", "대구", "광주", "무안", "양양", "여수", "울산", "포항", "사천", "원주", "군산")

    private fun gonghangChatgi(t: String): Gyeolgwa {
        if (t.contains("인천") || t.contains("안심여행센터")) {
            val doum = listOf("장애인", "안심", "도움", "휠체어", "교통약자").any { t.contains(it) }
            if (doum) gonghang.firstOrNull { it.galrae == "doum" }?.let {
                return gotGyeolgwa(it, "인천국제공항 장애인 안심여행센터", " 복지카드가 있으시면 출발 3시간 전까지 예약해 체크인부터 출국까지 도움을 받으실 수 있습니다. 지금은 제1여객터미널 출국만 됩니다.")
            }
            gonghang.firstOrNull { it.ireum == "인천국제공항" }?.let {
                return gotGyeolgwa(it, "인천국제공항", " 장애인 도움이 필요하시면 인천공항 안심여행센터에 전화해 줘라고 말씀하십시오.")
            }
        }
        val n = KAC.firstOrNull { t.contains(it) }
        val g = gonghang.firstOrNull { it.ireum.startsWith("한국공항공사") }
        if (n != null && g != null) return gotGyeolgwa(g, "한국공항공사 고객센터", " ${n}공항은 한국공항공사 고객센터가 함께 받습니다.")
        return Gyeolgwa.Malman("어느 공항인지 말씀해 주십시오. 김포공항에 전화해 줘, 인천공항 안심여행센터에 전화해 줘처럼 말씀하시면 됩니다.")
    }

    private fun baeChatgi(t: String): Gyeolgwa {
        var choe: Got? = null
        var gil = 0
        for (b in bae) for (a in b.byeolching) {
            val aa = a.replace(" ", "")
            if (t.contains(aa) && aa.length > gil) { choe = b; gil = aa.length }
        }
        choe?.let {
            val deot = if (it.ireum.startsWith("부산항연안")) " 부산항만공사 누리집에는 연안여객선 운항이 잠정 중단되었다고 적혀 있습니다." else ""
            return gotGyeolgwa(it, it.ireum, deot)
        }
        bae.firstOrNull { it.ireum.startsWith("가보고싶은섬") }?.let {
            return gotGyeolgwa(it, "가보고싶은섬 여객선 안내", " 그 터미널은 길눈에 번호가 없어 전국 여객선 예매를 맡은 한국해운조합 가보고싶은섬으로 겁니다.")
        }
        return Gyeolgwa.Malman("그 터미널 번호는 길눈에 없습니다.")
    }

    /** 받는 시간이 지났으면 먼저 말씀드림 */
    private fun gotGyeolgwa(g: Got, ireum: String, deotmal: String): Gyeolgwa {
        val k = NnKol.Kol(ireum, g.jeonhwa, PYOSI + ireum)
        var sigan = ""
        siganPulgi(g.sigan)?.let { (a, b) ->
            val c = java.util.Calendar.getInstance()
            val m = c.get(java.util.Calendar.HOUR_OF_DAY) * 60 + c.get(java.util.Calendar.MINUTE)
            if (m < a || m >= b) sigan = " 다만 받는 시간이 ${sigakMal(a)}부터 ${sigakMal(b)}까지라서 지금은 받지 않을 수 있습니다."
        }
        return Gyeolgwa.Geolgi(k, "${ireum}에 전화할까요?" + deotmal + sigan)
    }

    /** "07:00~22:00" → (420, 1320) */
    fun siganPulgi(s: String): Pair<Int, Int>? {
        val p = s.split("~")
        if (p.size != 2) return null
        fun bun(x: String): Int? {
            val q = x.trim().split(":")
            if (q.size != 2) return null
            val h = q[0].toIntOrNull() ?: return null
            val m = q[1].toIntOrNull() ?: return null
            return h * 60 + m
        }
        val a = bun(p[0]) ?: return null
        val b = bun(p[1]) ?: return null
        return a to b
    }

    fun sigakMal(m: Int): String {
        val h = m / 60
        val n = m % 60
        val ap = if (h < 12) "오전" else "오후"
        val hh = if (h == 0) 12 else if (h > 12) h - 12 else h
        return if (n == 0) "$ap ${hh}시" else "$ap ${hh}시 ${n}분"
    }

    // MARK: 걸기

    fun geolgiInga(k: NnKol.Kol) = k.bigo.startsWith(PYOSI)

    /** 무엇을 말할지 들려 드린 뒤 겁니다(ChaBureugi.geolgi 가 이 번호면 여기로 넘김) */
    fun halMal(k: NnKol.Kol): String {
        val got = k.bigo.removePrefix(PYOSI)
        Girok.namgi("yeok_jeonhwa_georeum", mapOf("ireum" to k.ireum, "got" to got))
        return if (got.isEmpty()) "" else "시각장애인입니다. 지금 ${got}에 있는데 도움이 필요합니다."
    }
}
