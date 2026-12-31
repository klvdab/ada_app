package kr.or.ada.app.gilnun

/** 2.516.18 열셋째 과제 곳 찾기(이사장님 12-31 16시 58분 「하고 싶은대로 해」, 방안은 16시 45분 보고, 두 폰 같음)
 *  「가까운 태백산맥」이 231킬로미터, 「태백산맥 식당」이 169킬로미터 떨어진 곳을, 「중부 경찰서」가 양산경찰서를 찾던 일 —
 *  이름이 아닌 말을 떼고 찾고, 이름이 같은 곳은 가까운 곳부터, 가까이에 꼭 같은 이름이 없으면 지금 계신 시·도를 붙여 한 번 더 찾음 */
object GotGoreugi {
    private val AP = Regex("^((제일|가장|여기서|여기|이|내|지금|우리)\\s+)*(가까운|근처|주변|둘레|가까이|근처에|주변에|둘레에|이근처|이주변)(에)?(\\s*(있는|에 있는))?\\s+")
    private val DWI = Regex("\\s+(근처|주변|둘레|부근)$")
    private val JONG = Regex("^(.{2,}?)\\s+(식당|음식점|맛집|가게|매장)$")
    private val JIYEOK_KKEUT = Regex("(역|동|구|시|군|읍|면|리|도|로|길|가|출구|대학교|대|공원|시장)$")
    private val SIDO = listOf("서울", "부산", "대구", "인천", "광주", "대전", "울산", "세종", "경기", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주")
    private val KKORI = listOf("교차로", "사거리", "삼거리", "오거리", "네거리", "정류장", "정류소", "주차장", "충전소", "별관", "영업점", "우체국")
    private val HOSU = Regex("[0-9]+호")   // 「105호」는 방 번호 — 꼭 같은 이름이 아니면 찾은 것으로 보지 않음
    const val MEOLDA = 30_000.0

    private fun ttuk(s: String) = s.replace(Regex("[\\s.,·()\\-]"), "")
    /** 이름이 아닌 말을 뗌 — 「가까운 태백산맥」은 「태백산맥」. 떼고 남는 것이 없으면 그대로 */
    fun dadeum(q: String): String { val r = q.trim().replace(AP, "").replace(DWI, "").trim(); return if (ttuk(r).length >= 2) r else q.trim() }
    /** 「태백산맥 식당」의 「태백산맥」 — 역·동네·길 이름 뒤의 식당은 그 둘레 식당이라는 뜻이므로 떼지 않음 */
    fun jongRyu(q: String): String? { val m = JONG.find(q.trim()) ?: return null; val a = m.groupValues[1].trim(); return if (JIYEOK_KKEUT.containsMatchIn(a) || ttuk(a) in SIDO) null else a }
    /** 말씀에 지역이 들었는가 */
    fun jiyeokMal(q: String): Boolean {
        val t = q.trim().split(Regex("\\s+"))
        if (SIDO.any { t[0].startsWith(it) }) return true
        return t.size >= 2 && t.dropLast(1).any { it.length in 2..6 && Regex("[가-힣](시|군|구|도|동|읍|면)$").containsMatchIn(it) }
    }
    private fun ppaen(s: String): String { var r = ttuk(s); for (k in listOf("특별자치시", "특별자치도", "특별시", "광역시")) r = r.replace(k, ""); return r }
    private fun ap(s: String): String { val h = SIDO.firstOrNull { s.startsWith(it) && s.length >= it.length + 3 }; return if (h != null) s.substring(h.length) else s }
    /** 말씀하신 이름과 같은가 — 「중부 경찰서」와 서울중부경찰서는 같은 이름으로 봄 */
    fun gateun(ireum: String, q: String): Boolean {
        val n = ppaen(ireum); val z = ppaen(q)
        // 「해운대역」과 해운대역 부산2호선도 같은 곳
        return z.length >= 2 && (n == z || (z.endsWith("역") && n.startsWith(z) && n.endsWith("선")) || ap(n) == ap(z) || ttuk(ireum).replace(Regex("특별자치시|특별시|광역시"), "시") == ttuk(q))
    }
    fun kkori(ireum: String, q: String): Boolean { val n = ttuk(ireum); val z = ttuk(q); return KKORI.any { n.endsWith(it) && !z.contains(it) } }
    /** 같은 이름은 가까운 곳부터 맨 앞, 나머지는 찾아 준 차례 그대로, 교차로·정류장 같은 이름은 맨 뒤 */
    fun <T> goreugi(l: List<T>, q: String, ireum: (T) -> String, geori: (T) -> Double): List<T> {
        val (a, b) = l.partition { gateun(ireum(it), q) }
        val (d, c) = b.partition { kkori(ireum(it), q) }
        return a.sortedBy(geori) + c + d
    }
    /** 가까이에서 제대로 찾지 못했는가 — 꼭 같은 이름이 없고, 맨 앞의 것이 30킬로미터 넘게 멂(지역을 말씀하셨으면 거짓) */
    fun meonBiseut(cheotIreum: String?, cheotGeori: Double, q: String): Boolean =
        !jiyeokMal(q) && (cheotIreum == null || (!gateun(cheotIreum, q) && (cheotGeori > MEOLDA || HOSU.matches(ttuk(q)) || kkori(cheotIreum, q))))
}
