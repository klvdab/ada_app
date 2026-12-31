package kr.or.ada.app.gilnun

/** 2.516.18 열두째 과제 끝난 가실 곳 놓기·다리 위 지하철(이사장님 12-31 16시 58분 「하고 싶은대로 해」, 두 폰 같음)
 *  12-31 이사장님 기록에서 — 3호선이 한강 다리를 건널 때 걷는 안내로 바꿈, 되돌아오는 차에서 「길에서 벗어났습니다」 12번,
 *  도착한 곳으로 다시 안내, 약수역에 내린 뒤 약수역으로 다시 안내, 한자리에서 같은 방향 말 70번 */
object GasilNoki {
    /** 지하철에서 땅 위로 나와 걷고 계신가 — 위성만 잡힌 것(다리 위·지상 구간)으로는 보지 않음. 15초 넘게 걸으시고, 느리고, 1분 안에 빠르게 달린 적이 없을 때만 */
    fun jisangNaom(georeum15: Boolean, kmh: Double, ppareunDwi: Double) = georeum15 && kmh < 8 && ppareunDwi > 60

    private val YEOK = Regex("^(\\S+?)역\\s*([0-9가-힣.]*선)?$")
    /** 가실 곳이 내린 역 그 자체인가(「약수역 6호선」과 약수) — 출구를 말씀하셨으면 그 출구까지 안내 */
    fun yeokGeuJache(mok: String, naerin: String): Boolean {
        val m = YEOK.find(mok.trim()) ?: return false
        return m.groupValues[1] == naerin.trim().removeSuffix("역")
    }

    /** 도착한 뒤 그 가실 곳을 놓을 때인가 — 10분이 지났거나 200미터 넘게 떠나심 */
    fun dochakNoki(jinanCho: Double, geori: Double?) = jinanCho > 600 || (geori != null && geori > 200)

    /** 차 안 길 벗어남 — 가실 곳에서 거듭 멀어지면 가실 곳이 바뀌셨는지 한 번 여쭙고 되풀이하지 않음 */
    class Meol {
        enum class Mal { BOTONG, YEOJJUM, JOYONG, DASI }
        var joyong = false; private set
        private var su = 0; private var ap = -1.0; private var mak = 0.0; private var malTtae = 0.0
        /** 길에서 벗어났을 때 — naerim: 「내리셔도 좋습니다」를 이미 말했는가, now: 초 */
        fun beoseo(d: Double, naerim: Boolean, now: Double): Mal {
            if (joyong) { if (naerim || now - malTtae < 300) return Mal.JOYONG; malTtae = now; return Mal.DASI }
            su = if (ap >= 0 && d > ap + 100) su + 1 else 0
            ap = d
            if (su >= (if (naerim) 1 else 2)) { joyong = true; mak = d; malTtae = now; return Mal.YEOJJUM }
            return Mal.BOTONG
        }
        /** 다시 300미터 넘게 가까워지면 보통 안내로 */
        fun boda(d: Double) { if (!joyong) return; if (d > mak) mak = d; if (d < mak - 300) biugi() }
        fun biugi() { joyong = false; su = 0; ap = -1.0 }
    }

    /** 걷는 중 「길은 몇 시 방향입니다」 — 한자리에서 같은 방향이면 두 번까지만. 세 걸음 걷거나 몸을 돌리시면 다시 말함 */
    class Gateun {
        private var s = -1; private var g = 0; private var la = 0.0; private var lo = 0.0; private var su = 0
        fun malhalkka(si: Int, georeum: Int, la1: Double, lo1: Double, ochae: Double): Boolean {
            val umjik = Math.hypot((la1 - la) * 111000, (lo1 - lo) * 88000)
            if (si == s && georeum - g in 0..2 && umjik < Math.max(10.0, ochae)) { su += 1; return su < 2 }
            s = si; g = georeum; la = la1; lo = lo1; su = 0
            return true
        }
    }
}
