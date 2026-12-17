// 안드로이드 자봉 2.43.0 (261129-A40, 이사장님 지시 2026-11-29 「보폭은 보통·빠르게·아주 천천히 세 번, 이유는 충분히 설명」) — 보폭 세 번 재기
// 아이폰 JabongBopok.swift 와 같음.
//   · 같은 거리를 보통 → 빠르게 → 아주 천천히 세 번 걸어, 걸음 수·걸린 초·보폭을 모두 남김
//   · 점지도는 보통 걸음 보폭으로 셈하고, 세 값은 그린 길과 함께 협회로 보내 길손님 빠르기에 맞춰 고칠 때 씀(5단계)
//   · 빠르게가 보통보다 빠르지 않거나 아주 천천히가 보통보다 느리지 않으면 그 차례를 다시 걷게 함
//   · 걸어 잴 곳이 없을 때만 키로 어림(키 × 0.415) — 어림한 것은 bopokGeunwon 「ki」로 남겨 협회가 알게 함
package kr.or.ada.app.jabong

import android.content.Context
import kr.or.ada.app.gilnun.Seoljeong
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.roundToInt

object JbBopok {
    val BBAREUGI = listOf("보통", "빠르게", "아주 천천히")
    val KEY = listOf("botong", "ppareun", "cheoncheon")

    const val WAE = "왜 세 번 재나요. 길손님은 혼자 걸으실 때 봉사자님보다 천천히 걷는 일이 많습니다. 같은 10미터라도 천천히 걸으면 한 걸음이 짧아져 걸음 수가 늘어납니다. " +
        "그래서 보통, 빠르게, 아주 천천히 세 번 재 둡니다. 걸음 빠르기에 따라 보폭이 어떻게 바뀌는지 알면, 점지도의 거리를 바르게 셈하고 길눈이 길손님 걸음에 맞춰 걸음 수를 알려 드릴 수 있습니다. " +
        "잴 곳은 줄자나 바닥 표시로 거리를 미리 재 둔 곳이어야 합니다. 출발점에서 단추를 누르고, 곧게, 도착점까지 정확히 걸어 주십시오. 점지도의 정확도는 봉사자님의 바른 걸음에서 시작합니다."

    private fun d(c: Context) = c.getSharedPreferences("jabong", Context.MODE_PRIVATE)

    /** 보폭을 어떻게 얻었나 — jaem3(세 번 잼), ki(키로 어림), ipryeok(직접 넣음), 빈 글자(예전 판에서 잼) */
    fun geunwon(c: Context): String = d(c).getString("jb.bopokGeunwon", "") ?: ""

    /** 세 번 잰 기록 — {geori, botong:{n,cho,bopok}, ppareun, cheoncheon, nal} */
    fun sebeon(c: Context): JSONObject? = try { d(c).getString("jb.bopok3", null)?.let { JSONObject(it) } } catch (e: Exception) { null }

    fun damgi(c: Context, bopok: Double, geun: String, sebeon: JSONObject? = null) {
        Seoljeong.bopok = bopok
        val e = d(c).edit().putString("jb.bopokGeunwon", geun)
        if (sebeon != null) e.putString("jb.bopok3", sebeon.toString())
        e.apply()
    }

    /** 2.505.0 (261218-A50, 이사장님 승인 12-18) 줄자 없이 — 지하철 승강장 같은 번호 문에서 두 칸 */
    const val SEUNGGANGJANG = "서울 지하철 1호선부터 8호선은 한 칸이 이어지는 자리까지 20미터입니다. 안전문이 있는 승강장에서, 보기를 들어 4 다시 2번 문 앞에 서서 시작하고 6 다시 2번 문 앞에서 마치시면 두 칸, 40미터입니다. 시작과 끝의 뒷번호가 같아야 합니다. 안전문에 바짝 붙지 마시고, 열차가 드나들지 않을 때 걸으십시오."
    /** 보통 걸음이 이상하게 짧거나 길면 거리를 되물음(12-17 제기동 길이 40센티미터로 잘못 잡혀 거리가 609미터 대신 392미터로 나온 일) */
    fun isanghanga(b: Double) = b < 0.45 || b > 0.95

    fun cm(b: Double) = (b * 100).roundToInt()

    /** 화면 맨 위 — 지금 보폭이 무엇으로 정해졌는지 */
    fun jigeumMal(c: Context): String {
        if (!Seoljeong.bopokJaem || Seoljeong.bopok <= 0.2) return "아직 보폭을 재지 않으셨습니다. 점지도를 그리기 전에 세 번 재 주십시오."
        val s = sebeon(c)
        return when (geunwon(c)) {
            "jaem3" -> if (s != null) "지금 보폭은 보통 걸음 ${cm(Seoljeong.bopok)}센티미터입니다. 빠르게 ${cm(s.optJSONObject("ppareun")?.optDouble("bopok") ?: 0.0)}센티미터, 아주 천천히 ${cm(s.optJSONObject("cheoncheon")?.optDouble("bopok") ?: 0.0)}센티미터로 세 번 재 두셨습니다."
                       else "지금 보폭은 ${cm(Seoljeong.bopok)}센티미터입니다."
            "ki" -> "지금 보폭은 키로 어림한 ${cm(Seoljeong.bopok)}센티미터입니다. 어림이라 정확하지 않습니다. 걸어 잴 곳이 생기면 꼭 세 번 재 주십시오."
            "ipryeok" -> "지금 보폭은 직접 넣으신 ${cm(Seoljeong.bopok)}센티미터입니다. 세 번 걸어 재 두시면 더 정확합니다."
            else -> "지금 보폭은 ${cm(Seoljeong.bopok)}센티미터입니다. 이번 판부터는 보통, 빠르게, 아주 천천히 세 번 잽니다. 한 번 다시 재 주십시오."
        }
    }

    /** 빠르기 확인 — 빠르게는 보통보다 5퍼센트 넘게 빨라야, 아주 천천히는 15퍼센트 넘게 느려야 함. 맞지 않으면 다시 걸을 말 */
    fun bbareugiHwagin(beon: Int, cho: Double, botongCho: Double?): String? {
        if (botongCho == null || botongCho <= 0) return null
        if (beon == 1 && cho > botongCho * 0.95) return "보통 걸음은 ${botongCho.roundToInt()}초, 이번은 ${cho.roundToInt()}초로 빠르지 않았습니다. 출발점으로 돌아가 조금 더 빠르게, 그러나 뛰지는 마시고 다시 걸어 주십시오."
        if (beon == 2 && cho < botongCho * 1.15) return "보통 걸음은 ${botongCho.roundToInt()}초, 이번은 ${cho.roundToInt()}초로 충분히 천천히가 아니었습니다. 출발점으로 돌아가 길손님이 조심스럽게 걷듯 아주 천천히 다시 걸어 주십시오."
        return null
    }

    fun daeumMal(beon: Int): String = when (beon) {
        1 -> "이제 출발점으로 돌아가 2번째, 빠르게 걸어 주십시오. 평소보다 빠르게 걷되 뛰지는 마십시오."
        2 -> "이제 출발점으로 돌아가 3번째, 아주 천천히 걸어 주십시오. 길손님이 흰지팡이로 살피며 조심스럽게 걷듯 천천히 걸어 주십시오."
        else -> ""
    }

    /** 세 번을 묶어 남김 — han: 차례대로 {n,cho,bopok} 셋 */
    fun mukgi(geori: Double, han: List<JSONObject>, beop: String = "jaengot"): JSONObject = JSONObject().apply {
        put("geori", geori); put("beop", beop)   // beop — jaengot(미리 재 둔 곳), kamera(카메라로 잰 거리, 차례마다 geori 가 다름)
        for (i in 0 until 3) put(KEY[i], han[i])
        put("nal", SimpleDateFormat("yyyy-MM-dd", Locale.KOREA).format(Date()))
    }

    fun majimMal(s: JSONObject): String {
        val sb = StringBuilder("세 번 다 재었습니다.")
        for (i in 0 until 3) {
            val o = s.optJSONObject(KEY[i]) ?: continue
            sb.append(" ${BBAREUGI[i]} ${o.optInt("n")}걸음 ${o.optDouble("cho").roundToInt()}초, 보폭 ${cm(o.optDouble("bopok"))}센티미터.")
        }
        val bo = s.optJSONObject("botong")?.optDouble("bopok") ?: 0.0
        sb.append(" 점지도를 그리실 때는 보통 걸음 보폭 ${cm(bo)}센티미터로 셉니다. 세 값은 그리신 길과 함께 협회로 보내져, 길손님 걸음 빠르기에 맞춰 거리를 고치는 데 쓰입니다.")
        val pp = s.optJSONObject("ppareun")?.optDouble("bopok") ?: 0.0
        val ch = s.optJSONObject("cheoncheon")?.optDouble("bopok") ?: 0.0
        if (pp > 0 && ch > 0 && pp < ch) sb.append(" 다만 빠르게 걸으실 때 보폭이 아주 천천히 걸으실 때보다 짧게 나왔습니다. 보통은 반대입니다. 한 번 더 재 보시면 좋겠습니다.")
        return sb.toString()
    }

    /** 키로 어림 — 키 × 0.415 */
    fun kiEorim(kiCm: Double): Double = kiCm * 0.415 / 100.0
}
