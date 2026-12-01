// 안드로이드 자봉 2.45.0 (261130-A42, 이사장님 지시 2026-11-29 자봉 6단계) — 지하철역 안 점지도 그리기
// 아이폰 JabongYeok.swift 와 같음.
//   1. 출발 자리를 정해진 곳에서 — 역 안은 위성이 닿지 않으므로 「약수역 9번 출구」 「개찰구 앞」 「승강장 3-2 타는 곳」처럼 정해진 자리에서 시작
//      다음 판(2026-12-01 이사장님 「걷는 데 위성 금지」) 역 이름은 봉사자가 넣고 이름으로만 확인(나스 jeom/yeok.php a=chatgi), 출구 번호는 봉사자가 보고 넣음 — 위성 안 씀
//   2. 역 안은 토막으로 — 출구→개찰구, 개찰구→승강장처럼 한 토막씩, 가는 쪽과 오는 쪽을 따로 그림(협회가 역 단위로 모아 빠진 토막을 봄)
//   3. 층 바꾸기 — 계단·에스컬레이터·엘리베이터는 기압으로 높이를 재어 몇 미터 오르내렸는지 남김, 엘리베이터는 몇 층에서 내렸는지 말로
//   4. 역 안 큰 단추판 — 개찰구·출구·승강장·스크린도어·엘리베이터·에스컬레이터·계단·점자블록 갈림·기둥·화장실·고객안내센터·환승 통로
//   5. 방향은 회전 센서로만 — 역 안은 쇠붙이가 많아 나침반이 틀리므로 그리는 기록에 나침반 방향을 남기지 않음
package kr.or.ada.app.jabong

import org.json.JSONObject
import java.util.Locale

object JbYeok {
    /** 출발·도착으로 고를 수 있는 정해진 자리 */
    val JARI = listOf("출구", "개찰구", "승강장 타는 곳", "환승 통로", "엘리베이터 앞")

    /** 자리마다 번호 칸에 무엇을 넣는지 */
    fun beonMal(jong: String): String = when (jong) {
        "출구" -> "출구 번호 — 예: 9"
        "개찰구" -> "어느 쪽 개찰구인지 — 예: 상일동 방면(없으면 비움)"
        "승강장 타는 곳" -> "타는 곳 번호 — 예: 3-2, 방면도 함께 적으시면 좋습니다"
        "환승 통로" -> "어느 선으로 가는지 — 예: 6호선 쪽"
        "엘리베이터 앞" -> "어디 엘리베이터인지 — 예: 대합실(없으면 비움)"
        else -> ""
    }

    // 지금 고르는 중인 것(그리기 탭)
    var yeok = ""
    var chulJong = ""
    var chulBeon = ""
    var doJong = ""
    var doBeon = ""
    /** 다음 판(이사장님 결정 2026-12-01) 자봉은 이미 출구 앞에 선 봉사자 — 둘레 출구 목록 대신 지금 선 출구 하나를 「3호선 약수역 5번 출구」로 정해 출발 도장.
     *  호선은 역 이름 확인에서 하나면 저절로, 여럿이면 봉사자가 고름 */
    var hoseon = ""
    var chatneunJung = false

    fun yeokBul(y: String): String { val s = y.trim(); return if (s.isEmpty()) "" else if (s.endsWith("역")) s else s + "역" }

    /** 정해진 자리 이름 — 약수역 9번 출구, 약수역 개찰구 앞(상일동 방면), 약수역 승강장 3-2 타는 곳 */
    fun jariIreum(y: String, jong: String, beon: String): String {
        val yb = yeokBul(y)
        val b = beon.trim()
        val ap = if (yb.isEmpty()) "" else (if (hoseon.isNotEmpty()) "$hoseon " else "") + "$yb "
        return when (jong) {
            "출구" -> if (b.isEmpty()) "${ap}출구" else "${ap}${b.removeSuffix("번").removeSuffix("번 출구")}번 출구"
            "개찰구" -> "${ap}개찰구 앞" + if (b.isEmpty()) "" else "($b)"
            "승강장 타는 곳" -> "${ap}승강장 " + (if (b.isEmpty()) "" else "$b ") + "타는 곳"
            "환승 통로" -> "${ap}환승 통로" + if (b.isEmpty()) "" else "($b)"
            "엘리베이터 앞" -> "${ap}엘리베이터 앞" + if (b.isEmpty()) "" else "($b)"
            else -> (ap + b).trim()
        }.trim()
    }

    /** 다음 판 — 도착은 미리 고르지 않음(봉사자가 「여기가 끝」을 찍는 자리가 도착) */
    fun junbiDoem(): Boolean = yeok.isNotBlank() && chulJong.isNotEmpty() && (chulJong != "출구" || chulBeon.isNotBlank())

    /** 아직 고르지 않은 것 — 말로 알려 드림 */
    fun bijin(): String = when {
        yeok.isBlank() -> "역 이름을 먼저 넣어 주십시오."
        chulJong.isEmpty() -> "출발 자리를 골라 주십시오."
        chulJong == "출구" && chulBeon.isBlank() -> "지금 서 계신 출구 번호를 넣어 주십시오. 출구 기둥이나 안내판에 있는 번호입니다."
        else -> ""
    }

    /** 다음 판 — 「여기가 끝」을 찍은 자리 이름: 마지막에 남긴 자리 표시(문 번호·개찰구·출구·승강장 등)로 */
    fun kkeutIreum(marks: org.json.JSONArray, yb: String): String {
        val jari = listOf("승강장 문", "지하철 개찰구", "넓은 개찰구", "출구", "승강장", "환승 통로", "엘리베이터 내림", "에스컬레이터", "화장실", "고객안내센터")
        for (i in marks.length() - 1 downTo 0) {
            val n = marks.optJSONObject(i)?.optString("name") ?: continue
            if (jari.any { n.startsWith(it) }) return (if (yb.isEmpty()) "" else "$yb ") + (if (n == "지하철 개찰구") "개찰구" else n) + " 앞"
        }
        return (if (yb.isEmpty()) "" else "$yb ") + "안"
    }

    /** 그린 길에 붙일 역 정보 */
    fun gilJeongbo(): JSONObject = JSONObject().apply {
        put("ireum", yeokBul(yeok))
        if (hoseon.isNotEmpty()) put("hoseon", hoseon)
        put("chulbal", JSONObject().put("jong", chulJong).put("beon", chulBeon.trim()))
        put("dochak", JSONObject().put("jong", "").put("beon", ""))   // 다음 판 — 「여기가 끝」에서 채움
        put("toMak", chulJong + "→")
    }

    /** 다음 판(이사장님 결정 2026-12-01 「1」 걷는 데 위성 금지) 역 이름으로만 역을 확인 — 위성을 쓰지 않음.
     *  나스 jeom/yeok.php a=chatgi(서울 지하철 역 목록)로 이름을 바로잡고 그 역의 호선을 받음.
     *  호선이 하나면 저절로 넣고, 여럿이면 yeokHoseon 에 담아 봉사자가 고르게 함 */
    var yeokHoseon: List<String> = emptyList()
    fun hwagin(kkeut: (String) -> Unit) {
        if (chatneunJung) return
        val q0 = yeok.trim().removeSuffix("역")
        if (q0.isEmpty()) { kkeut("역 이름을 먼저 넣어 주십시오."); return }
        chatneunJung = true
        JbTongsin.getJson("yeok.php", mapOf("a" to "chatgi", "q" to q0)) { o ->
            chatneunJung = false
            val rows = o?.optJSONArray("rows")
            val ireum = LinkedHashMap<String, MutableList<String>>()
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val nm = r.optString("nm").trim().removeSuffix("역"); val ho = r.optString("hoseon").trim()
                if (nm.isEmpty()) continue
                val l = ireum.getOrPut(nm) { ArrayList() }
                if (ho.isNotEmpty() && ho !in l) l.add(ho)
            }
            when {
                o == null -> kkeut("협회에 닿지 못했습니다. 역 이름은 넣으신 대로 두고 그릴 수 있습니다.")
                ireum.isEmpty() -> kkeut("${yeokBul(q0)}을 서울 지하철 역 목록에서 찾지 못했습니다. 이름을 다시 넣으시거나, 넣으신 대로 그대로 그리셔도 됩니다.")
                ireum.size > 1 -> kkeut("이름이 비슷한 역이 여럿입니다. " + ireum.keys.joinToString(", ") { yeokBul(it) } + ". 역 이름을 끝까지 넣어 주십시오.")
                else -> {
                    val (nm, hos) = ireum.entries.first()
                    yeok = nm; yeokHoseon = hos
                    if (hos.size == 1) hoseon = hos[0] else if (hoseon !in hos) hoseon = ""
                    kkeut(when {
                        hos.size == 1 -> "${hos[0]} ${yeokBul(nm)}입니다. 이제 지금 선 출구 번호를 넣어 주십시오."
                        hos.size > 1 -> "${yeokBul(nm)}은 " + hos.joinToString(", ") + "이 지납니다. 서 계신 출구가 어느 호선 쪽인지 아시면 고르시고, 모르시면 그대로 두셔도 됩니다."
                        else -> "${yeokBul(nm)}입니다. 이제 지금 선 출구 번호를 넣어 주십시오."
                    })
                }
            }
        }
    }

    // MARK: 역 안 큰 단추판과 말

    /** 역 안을 그릴 때의 큰 단추 — 단추 글자가 곧 말로 할 말 */
    val KEUN_DANCHU = listOf("꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임",
        "계단 시작", "계단 끝", "올라가는 계단 시작", "내려가는 계단 시작",
        "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림",
        "엘리베이터 탐", "엘리베이터 내림",
        "개찰구", "넓은 개찰구", "출구", "승강장", "스크린도어",
        "점자블록 갈림", "점자블록 끊김", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴", "기둥", "환승 통로", "화장실", "고객안내센터", "조심할 곳")
    /** 다음 판(이사장님 결정 2026-12-01 「1」 단추 배치) 역 안 큰 단추 묶음 — 걸으며 만나는 차례로, 관계있는 것끼리(KEUN_DANCHU 와 같은 단추) */
    val MUKKEUM = listOf(
        "방향" to listOf("꺾임", "3시 방향으로 꺾임", "9시 방향으로 꺾임", "막다른 길", "3시 방향으로 유턴", "9시 방향으로 유턴"),
        "오르내림" to listOf("계단 시작", "계단 끝", "올라가는 계단 시작", "내려가는 계단 시작",
            "에스컬레이터 올라감", "에스컬레이터 내려감", "에스컬레이터 내림", "엘리베이터 탐", "엘리베이터 내림"),
        "역 시설" to listOf("출구", "개찰구", "넓은 개찰구", "승강장", "스크린도어", "환승 통로"),
        "바닥과 장애물" to listOf("점자블록 갈림", "점자블록 끊김", "기둥", "조심할 곳"),
        "편의 시설" to listOf("화장실", "고객안내센터"))

    /** 역 안에서 더 남길 수 있는 표시(다른 표시 펼치기) — 엘리베이터에서 내린 층 */
    val CHEUNG = listOf("지하 1층", "지하 2층", "지하 3층", "지하 4층", "지하 5층", "지하 6층", "지상 1층", "지상 2층", "지상 3층")
    val MARKS = listOf("넓은 개찰구", "출구", "승강장", "스크린도어", "점자블록 갈림", "기둥", "환승 통로", "화장실", "고객안내센터", "엘리베이터 탐", "엘리베이터 내림") + CHEUNG

    /** 단추 글자를 남길 표시 이름으로 — 개찰구는 길눈이 알던 이름 그대로 */
    fun pyosiIreum(dan: String): String = if (dan == "개찰구") "지하철 개찰구" else dan
    fun danchuIreum(pyo: String): String = if (pyo == "지하철 개찰구") "개찰구" else pyo

    /** 말로 남길 때 알아듣는 다른 말 — 아이폰 JabongYeok.BYEOLCHING 과 같음 */
    val BYEOLCHING: Map<String, String> = mapOf(
        "넓은개찰구" to "넓은 개찰구", "장애인개찰구" to "넓은 개찰구", "휠체어개찰구" to "넓은 개찰구",
        "출구" to "출구", "나가는곳" to "출구",
        "승강장" to "승강장", "타는곳" to "승강장", "플랫폼" to "승강장",
        "스크린도어" to "스크린도어", "안전문" to "스크린도어", "안전도어" to "스크린도어",
        "점자블록갈림" to "점자블록 갈림", "블록갈림" to "점자블록 갈림", "갈림길" to "점자블록 갈림", "갈래길" to "점자블록 갈림", "갈래" to "점자블록 갈림", "갈림" to "점자블록 갈림", "점자블록갈라짐" to "점자블록 갈림",
        "기둥" to "기둥", "환승통로" to "환승 통로", "환승" to "환승 통로", "갈아타는곳" to "환승 통로",
        "화장실" to "화장실", "고객안내센터" to "고객안내센터", "안내센터" to "고객안내센터", "역무실" to "고객안내센터",
        "엘리베이터탐" to "엘리베이터 탐", "엘리베이터탔어" to "엘리베이터 탐", "엘리베이터타" to "엘리베이터 탐", "승강기탐" to "엘리베이터 탐",
        "엘리베이터내림" to "엘리베이터 내림", "엘리베이터내렸어" to "엘리베이터 내림", "엘리베이터에서내" to "엘리베이터 내림", "승강기내림" to "엘리베이터 내림",
        "지하1층" to "지하 1층", "지하2층" to "지하 2층", "지하3층" to "지하 3층", "지하4층" to "지하 4층", "지하5층" to "지하 5층", "지하6층" to "지하 6층",
        "비1층" to "지하 1층", "비2층" to "지하 2층", "비3층" to "지하 3층", "비4층" to "지하 4층",
        "지상1층" to "지상 1층", "지상2층" to "지상 2층", "지상3층" to "지상 3층", "1층" to "지상 1층", "2층" to "지상 2층", "3층" to "지상 3층"
    )

    /** 오르내린 높이를 말로 — 역 한 층은 대개 5미터 안팎 */
    fun nopiMal(nopi: Double): String {
        val m = Math.round(Math.abs(nopi) * 10) / 10.0
        if (Math.abs(nopi) < 1.0) return "높이는 거의 그대로입니다."
        val cheung = Math.round(Math.abs(nopi) / 5.0).toInt()
        return "약 ${m}미터 ${if (nopi > 0) "올라가셨습니다" else "내려가셨습니다"}" + (if (cheung >= 1) ", 한 층을 5미터로 보면 ${cheung}층쯤입니다." else ".")
    }
}
