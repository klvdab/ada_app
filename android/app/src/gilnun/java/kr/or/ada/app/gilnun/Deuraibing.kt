// 드라이빙 모드 — 2.97.0 (261121-A85, 대클, 이사장님 승인 2026-11-21 「1,2,3」, 아이폰 Deuraibing.swift 2.132.0과 같음)
// 차를 모는 분을 위한 내비게이션이 아니라, 타고 가시는 분이 갈 길을 미리 알고 확인하시도록.
//   ① 길 미리 듣기 ② 다른 길 견주기 — 길은 협회 서버 gilmiri.php(카카오 길찾기). 운전을 시키는 말은 하지 않음.
package kr.or.ada.app.gilnun

import java.util.Locale

object Deuraibing {
    private fun f6(v: Double) = String.format(Locale.US, "%.6f", v)

    /** 길을 받아 할 말을 만듦 — gyeon 이면 다른 길 견주기만 */
    @Volatile var malT = 0L   // 2.514.0
    fun mal(mokLat: Double, mokLon: Double, mok: String, gyeon: Boolean, kkeut: (String) -> Unit) {
        val w = Wichi.jigeum
        if (w == null) { kkeut("지금 자리를 알 수 없어 길을 미리 받지 못했습니다."); return }
        Tongsin.json("gilmiri.php", mapOf("la1" to f6(w.lat), "lo1" to f6(w.lon), "la2" to f6(mokLat), "lo2" to f6(mokLon)), 15000) { o ->
            if (o == null || !o.optBoolean("ok")) {
                Girok.namgi("deuraibing_mot")
                kkeut("지금은 ${mok}까지 가는 차 길을 받지 못했습니다. 조금 뒤에 다시 말씀해 주십시오.")
                return@json
            }
            val m = o.optString("mal"); val g = o.optString("gyeon")
            val t = if (gyeon) (if (g.isEmpty()) "${mok}까지는 다른 길도 지금 길과 거의 같습니다. $m" else g) else "${mok}까지 $m" + (if (g.isEmpty()) "" else " $g")
            Girok.namgi("deuraibing_mal", mapOf("mal" to t))
            malT = System.currentTimeMillis()
            kkeut(t)
        }
    }

    /** 2.504.0 (261212, 이사장님 승인 「다 넣어야지」, 아이폰과 같음) 「택시비 얼마 나와」 — 카카오 어림 택시 요금·통행료·유료도로 피하는 길 */
    fun yogeum(mokLat: Double, mokLon: Double, mok: String, kkeut: (String) -> Unit) {
        val w = Wichi.jigeum
        if (w == null) { kkeut("지금 자리를 알 수 없어 요금을 알아보지 못했습니다."); return }
        Tongsin.json("gilmiri.php", mapOf("la1" to f6(w.lat), "lo1" to f6(w.lon), "la2" to f6(mokLat), "lo2" to f6(mokLon)), 15000) { o ->
            val y = o?.optJSONObject("yogeum")
            if (o == null || !o.optBoolean("ok") || y == null) { kkeut("지금은 ${mok}까지 요금을 알아보지 못했습니다. 조금 뒤에 다시 말씀해 주십시오."); return@json }
            val taxi = y.optDouble("taxi", 0.0); val toll = y.optDouble("toll", 0.0)
            var t = if (taxi > 0) "${mok}까지 택시 요금은 카카오 어림으로 약 ${TaxiMiteo.wonMal(taxi)}입니다." else "${mok}까지 택시 요금 어림이 없습니다."
            if (toll > 0) t += " 통행료 ${TaxiMiteo.wonMal(toll)}이 따로 듭니다."
            val mu = o.optString("muryo"); if (mu.isNotEmpty()) t += " $mu"
            t += " 밤에는 심야 할증이 붙을 수 있습니다. 택시에 타시면서 택시 탔어라고 하시면 가는 동안 요금을 셉니다."
            Girok.namgi("deuraibing_yogeum", mapOf("taxi" to taxi.toInt(), "toll" to toll.toInt()))
            kkeut(t)
        }
    }

    /** 2.504.0 「지금 몇 킬로야」, 「지금 속도 얼마야」 — 말 빠르기 설정 말은 뺌 */
    fun sokdoMal(z: String): Boolean {
        if (listOf("말", "목소리", "읽", "걸음").any { z.contains(it) }) return false
        return listOf("지금몇킬로", "몇킬로로달", "시속", "차속도", "달리는속도", "속도얼마", "속도알려", "얼마나빨리달", "과속하", "제한속도").any { z.contains(it) }
    }
    /** 「다음 휴게소 어디야」, 「졸음쉼터 어디 있어」 */
    fun hyugeMal(z: String): Boolean =
        (z.contains("휴게소") || z.contains("졸음쉼터")) && listOf("어디", "다음", "얼마", "알려", "몇", "있어", "가까운", "남았").any { z.contains(it) }
    fun taxiSijakMal(z: String): Boolean =
        z.contains("요금세") || z.contains("미터시작") || z.contains("미터기시작") || (z.contains("택시요금") && z.contains("시작"))
    fun taxiKkeutMal(z: String): Boolean =
        listOf("요금그만", "미터끝", "미터기끝", "미터그만").any { z.contains(it) } || (z.contains("택시요금") && (z.contains("끝") || z.contains("그만")))
    fun yogeumMal(z: String): Boolean =
        (z.contains("택시") || z.contains("미터") || (TaxiMiteo.doljung && z.contains("요금"))) && listOf("얼마", "나왔", "알려", "몇").any { z.contains(it) } &&
            listOf("버스요금", "지하철요금", "기차요금", "전기요금").none { z.contains(it) }

    /** 「길 미리 들려 줘」, 「가는 길 미리 알려 줘」, 「어느 길로 가」 */
    fun miriMal(z: String): Boolean =
        (z.contains("길") && z.contains("미리") && !z.contains("걸어")) || z.contains("어느길로가") || z.contains("어떤길로가") || z.contains("무슨길로가")
    /** 「다른 길 알려 줘」, 「길 견줘 줘」, 「빠른 길 알려 줘」 */
    fun gyeonMal(z: String): Boolean =
        (z.contains("다른길") && (z.contains("알려") || z.contains("있어") || z.contains("견줘") || z.contains("비교"))) || z.contains("길견줘") || z.contains("길비교") ||
            z.contains("빠른길알려") || z.contains("짧은길알려") || z.contains("돌아가는길")
}
