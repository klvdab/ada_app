// 열차 지켜보기 — 열여섯째 과제(이사장님 12-31 17시 24분 「역을 놓쳤어도 다음역에 도착하면 그 변경된 역을 알아는 봐야」, 아이폰 YeolchaBogi.swift 와 같음)
//   서울 실시간 열차 위치를 받을 때마다 열차마다 어느 역에 언제 있었는지 적어 두었다가, 타신 때 그 역에 있던 열차를 내 열차로 고름
package kr.or.ada.app.gilnun

import kotlin.math.abs

class YeolchaBogi {
    class Bon(var yeok: String, var cheot: Double, var maj: Double, var jeon: String, var jeonMaj: Double, var jong: String)
    private val deul = HashMap<String, Bon>()

    fun biugi() { deul.clear() }

    fun neoki(id: String, yeok: String, jong: String, now: Double) {
        if (id.isEmpty() || yeok.isEmpty()) return
        val b = deul[id]
        if (b == null) { deul[id] = Bon(yeok, now, now, "", 0.0, jong); return }
        if (b.yeok != yeok) { b.jeon = b.yeok; b.jeonMaj = b.maj; b.yeok = yeok; b.cheot = now }
        b.maj = now; b.jong = jong
    }

    /** ttae 에 yeok 에서 타신 열차. daeum 은 바로 다음 역, bang 은 방면. 하나로 가려지지 않으면 null(엉뚱한 열차를 붙잡지 않음) */
    fun tan(yeok: String, daeum: String, bang: String, ttae: Double, now: Double): String? {
        // 그 역에 있다가 다음 역으로 넘어간 열차 — 타신 때와 가장 가까운 것
        val gan = deul.filter { (_, b) -> now - b.maj <= 60 && b.yeok == daeum && b.jeon == yeok && b.jeonMaj >= ttae - 60 && b.cheot >= ttae - 5 }
        if (gan.isNotEmpty()) return gan.minByOrNull { abs(it.value.jeonMaj - ttae) }?.key
        // 아직 그 역에 있는 열차 — 방면이 같고 하나뿐일 때만. 다음 역 쪽에서 온 열차는 반대 방향
        val iss = deul.filter { (_, b) -> now - b.maj <= 30 && b.yeok == yeok && b.cheot <= ttae + 40 && b.jeon != daeum && bang.isNotEmpty() && b.jong == bang }
        return if (iss.size == 1) iss.keys.first() else null
    }
}
