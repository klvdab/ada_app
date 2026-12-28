// 2.516.14 할일장 54 (이사장님 12-28 18시 44분 「둘러보기에 식당 카페 약국 등 이런걸 찾게 되어 있잔아 그 찾은 업소중에 하나를 택하면 그때부터 예약이 진행 될 수 있게」, 18시 55분 「실수없게 꼼꼼하게 하자」, 아이폰과 같음)
//   둘러보기에서 고르신 곳 — 날짜·시간(숙박이면 몇 박)·인원을 차례로 여쭙고(말 또는 단추), 예매 도우미로 네이버 예약을 엶(서버 yemae_naver.js 대본).
//   마지막 「예약하기」는 이용자가 고르실 때만. 네이버 예약이 없는 곳은 전화로 이음.
package kr.or.ada.app.gilnun

import java.util.Calendar

object YeyakDoumi {
    private val yoil = listOf("일", "월", "화", "수", "목", "금", "토")

    /** 마지막으로 찾은 곳들(둘러보기 목록·말로 찾은 곳) — 「2번 예약해 줘」, 「약수식당 예약해 줘」 */
    private var majimak: List<DrGot> = emptyList()
    private var majimakT = 0L
    fun damgi(l: List<DrGot>) { majimak = l; majimakT = System.currentTimeMillis() }

    /** 말에서 예약할 곳 — 30분 안에 찾은 곳이 있고, 예약과 번호나 이름이 함께 있을 때만 */
    fun malEseo(z: String): DrGot? {
        if (!z.contains("예약") || z.length > 30 || majimak.isEmpty() || System.currentTimeMillis() - majimakT > 1800_000) return null
        if (listOf("듣기", "기차", "비행기", "버스", "배편", "여객선", "취소", "그만", "끝").any { z.contains(it) }) return null
        Regex("([0-9]{1,2})번").find(z)?.groupValues?.get(1)?.toIntOrNull()?.let { n -> if (n in 1..majimak.size) return majimak[n - 1] }
        listOf("첫", "두", "세", "네", "다섯").forEachIndexed { i, c -> if (i < majimak.size && (z.contains(c + "번째") || z.contains(c + "째"))) return majimak[i] }
        return majimak.firstOrNull { g -> val t = g.ireum.replace(" ", ""); t.length >= 2 && z.contains(t) }
    }

    /** 2.516.14 할일장 56 (아이폰과 같음) 「임실 당일 여행 찾아 줘」 — 지역(없으면 빈 말) */
    fun yeohaengMal(z: String): String? {
        if (z.length > 30 || listOf("찾아", "예약", "알려", "있어", "보여").none { z.contains(it) }) return null
        val k = listOf("당일여행", "당일치기", "버스여행", "버스투어", "테마여행", "테마관광", "시티투어", "여행상품", "패키지여행", "관광버스").firstOrNull { z.contains(it) } ?: return null
        var j = z.substring(0, z.indexOf(k))
        for (x in listOf("근처", "가까운", "에서", "으로", "로", "에", "가는", "의")) if (j.endsWith(x)) j = j.dropLast(x.length)
        return j
    }

    fun yeohaeng(jiyeok: String) {
        if (!GineungPan.doena("yemae")) return
        Girok.namgi("yeohaeng_sijak", mapOf("jiyeok" to jiyeok))
        val p = YemaeDoumi.GoreugiPan("인원", (if (jiyeok.isEmpty()) "" else "$jiyeok ") + "여행 상품을 찾겠습니다. 모두 몇 분이 가십니까? 함께 가시는 안내자나 활동지원사도 세어 주십시오.", (1..10).map { "${it}명" }, false, { i ->
            YemaeDoumi.sijak(YemaeChapyeon("", jiyeok, "", "", "", "", i + 1, "yeohaeng", hoesa = "yeohaeng"))
        }, null)
        YemaeDoumi.panYeolgi(p, YemaeDoumi.panMal(p))
    }

    fun sukbak(g: DrGot) = listOf("숙박", "호텔", "모텔", "펜션", "리조트", "게스트하우스", "민박", "캠핑", "콘도").any { g.galae.contains(it) }

    fun sijak(g: DrGot) {
        if (!GineungPan.doena("yemae")) return
        val suk = sukbak(g)
        // 2.516.14 할일장 55 영화관은 영화·시간·자리를 그 회사 화면에서 말로 고르시므로 날짜·시각을 따로 여쭙지 않음
        YemaeChapyeon.yeonghwagwan(g.ireum)?.let { k ->
            Girok.namgi("yeyak_sijak", mapOf("galae" to "영화관", "hoesa" to k.first))
            YemaeDoumi.sijak(YemaeChapyeon("", g.ireum, "", g.juso, "", "", 1, "yeyak", hoesa = g.galae, pm = g.jeonhwa))
            return
        }
        Girok.namgi("yeyak_sijak", mapOf("galae" to g.galae.substringAfterLast(">").trim(), "suk" to suk))
        val nalL = (0 until 14).map { i -> Calendar.getInstance().apply { add(Calendar.DAY_OF_MONTH, i) } }
        val nalMal = nalL.mapIndexed { i, c ->
            (when (i) { 0 -> "오늘, "; 1 -> "내일, "; 2 -> "모레, "; else -> "" }) + "${c.get(Calendar.MONTH) + 1}월 ${c.get(Calendar.DAY_OF_MONTH)}일 ${yoil[c.get(Calendar.DAY_OF_WEEK) - 1]}요일"
        }
        val mal = "${g.ireum} 예약입니다. ${if (suk) "들어가실 날을" else "가실 날을"} 골라 주십시오. 오늘부터 두 주 안에서 고르실 수 있습니다."
        val p = YemaeDoumi.GoreugiPan("예약 날짜", mal, nalMal, false, { i ->
            val c = nalL[i]
            val nal = String.format("%04d%02d%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
            if (suk) bakMutgi(g, nal) else ttaeMutgi(g, nal)
        }, null)
        YemaeDoumi.panYeolgi(p, YemaeDoumi.panMal(p))
    }

    fun siMal(bun: Int): String {
        val h = bun / 60; val m = bun % 60
        return (if (h < 12) "오전 " else "오후 ") + "${if (h > 12) h - 12 else h}시" + (if (m > 0) " ${m}분" else "")
    }

    /** 때 먼저(아침·점심·오후·저녁) — 그다음 30분 단위 시각, 한 번에 많지 않게 */
    private fun ttaeMutgi(g: DrGot, nal: String) {
        val ttae = listOf("아침, 9시부터 11시 반" to (9 * 60..11 * 60 + 30 step 30).toList(),
            "점심, 12시부터 2시 반" to (12 * 60..14 * 60 + 30 step 30).toList(),
            "오후, 3시부터 5시 반" to (15 * 60..17 * 60 + 30 step 30).toList(),
            "저녁, 6시부터 9시 반" to (18 * 60..21 * 60 + 30 step 30).toList())
        val p = YemaeDoumi.GoreugiPan("예약 때", "몇 시쯤 가시겠습니까? 때를 먼저 골라 주십시오.", ttae.map { it.first }, false, { i ->
            val bun = ttae[i].second
            val q = YemaeDoumi.GoreugiPan("예약 시각", "시각을 골라 주십시오.", bun.map { siMal(it) }, false, { j ->
                inwonMutgi(g, nal, String.format("%02d:%02d", bun[j] / 60, bun[j] % 60), 0)
            }, { ttaeMutgi(g, nal) })
            YemaeDoumi.panYeolgi(q, YemaeDoumi.panMal(q))
        }, null)
        YemaeDoumi.panYeolgi(p, YemaeDoumi.panMal(p))
    }

    private fun bakMutgi(g: DrGot, nal: String) {
        val p = YemaeDoumi.GoreugiPan("몇 박", "몇 박 하시겠습니까?", (1..7).map { "${it}박" }, false, { i -> inwonMutgi(g, nal, "", i + 1) }, null)
        YemaeDoumi.panYeolgi(p, YemaeDoumi.panMal(p))
    }

    private fun inwonMutgi(g: DrGot, nal: String, sigan: String, bak: Int) {
        val p = YemaeDoumi.GoreugiPan("인원", "모두 몇 분이 가십니까? 함께 가시는 안내자나 활동지원사도 세어 주십시오.", (1..10).map { "${it}명" }, false, { i ->
            Girok.namgi("yeyak_mureum_kkeut", mapOf("bak" to bak, "inwon" to i + 1))
            YemaeDoumi.sijak(YemaeChapyeon("", g.ireum, "", g.juso, nal, sigan, i + 1, "yeyak", hoesa = g.galae, pm = g.jeonhwa, unim = if (bak > 0) bak.toString() else ""))
        }, null)
        YemaeDoumi.panYeolgi(p, YemaeDoumi.panMal(p))
    }
}
