// 2.516.14 할일장 53 (이사장님 12-28 18시 31분 「카드도 사진을 찍어서 인식하는게 어떨까해 뒷면 cvc도 찍어서 인식하게」, 18시 33분 「그래. 그게 좋겠다」, 아이폰과 같은 셈)
//   카드 앞뒤 면을 찍으면 폰 안의 글자 읽기(ML Kit)로 카드 번호·유효기간·뒷면 세 자리·카드사 이름을 찾음.
//   사진은 남기지 않음 — 카메라 장면에서 숫자만 읽고 버림. 바깥으로 보내는 것 없음. 기록에는 찾았는지만(숫자 없음).
//   카드 번호는 끝자리 셈(룬 셈)이 맞는 것만 받음 — 잘못 읽은 번호를 담지 않게.
package kr.or.ada.app.gilnun

internal object KadeuIlgi {
    class Gyeol(var beonho: String = "", var yuhyo: String = "", var cvc: String = "", var ireum: String = "") {
        val binna get() = beonho.isEmpty() && yuhyo.isEmpty() && cvc.isEmpty()
        fun hapchigi(o: Gyeol) {
            if (beonho.isEmpty()) beonho = o.beonho
            if (yuhyo.isEmpty()) yuhyo = o.yuhyo
            if (cvc.isEmpty()) cvc = o.cvc
            if (ireum.isEmpty()) ireum = o.ireum
        }
    }

    private val amb = mapOf('O' to '0', 'o' to '0', 'D' to '0', 'Q' to '0', 'I' to '1', 'l' to '1', '|' to '1', 'i' to '1',
        'S' to '5', 's' to '5', 'B' to '8', 'Z' to '2', 'z' to '2')
    private fun sut(c: Char) = c in '0'..'9'

    /** 숫자가 대부분인 줄만 헷갈리는 글자(O→0, I→1 등)를 숫자로 */
    fun norm(l: String): String {
        if (l.isEmpty()) return l
        val c = l.count { sut(it) || amb.containsKey(it) || it in " -/" }
        val su = l.count { sut(it) }
        if (c.toDouble() / l.length < 0.7 || su < 3) return l
        return l.map { amb[it] ?: it }.joinToString("")
    }

    fun luhn(s: String): Boolean {
        var t = 0
        s.reversed().forEachIndexed { i, ch ->
            if (!sut(ch)) return false
            var d = ch - '0'
            if (i % 2 == 1) { d *= 2; if (d > 9) d -= 9 }
            t += d
        }
        return t % 10 == 0
    }

    val ireumMok = listOf(
        "카카오" to "카카오뱅크카드", "토스" to "토스뱅크카드", "케이뱅크" to "케이뱅크카드",
        "신한" to "신한카드", "SHINHAN" to "신한카드", "국민" to "KB국민카드", "KB" to "KB국민카드",
        "삼성" to "삼성카드", "SAMSUNG" to "삼성카드", "현대" to "현대카드", "HYUNDAI" to "현대카드",
        "롯데" to "롯데카드", "LOTTE" to "롯데카드", "하나" to "하나카드", "HANA" to "하나카드",
        "우리" to "우리카드", "WOORI" to "우리카드", "농협" to "NH농협카드", "NH" to "NH농협카드",
        "비씨" to "BC카드", "BC" to "BC카드", "씨티" to "씨티카드", "CITI" to "씨티카드",
        "IBK" to "IBK기업카드", "기업" to "IBK기업카드", "수협" to "수협카드", "우체국" to "우체국카드",
        "새마을" to "새마을금고카드", "신협" to "신협카드", "광주" to "광주카드", "전북" to "전북카드", "제주" to "제주카드")

    private val yuP = Regex("(?<!\\d)(0[1-9]|1[0-2])\\s?[/\\-.]\\s?(?:20)?(\\d{2})(?!\\d)")
    private val beonP = Regex("\\d[\\d \\-]{10,30}\\d")
    private val seP = Regex("(?<!\\d)\\d{3}(?!\\d)")
    private val seomyeongP = Regex("^\\D*\\d{4}\\s+(\\d{3})\\D*$")
    private val cvcMal = Regex("cvc|cvv|cvn|보안|security", RegexOption.IGNORE_CASE)

    /** 읽은 줄들(위에서 아래 차례)에서 찾기 — 아이폰 KadeuIlgi.chatgi 와 같은 셈 */
    fun chatgi(jul0: List<String>): Gyeol {
        val n = jul0.map { norm(it) }
        val hubo = n + (0 until maxOf(0, n.size - 1)).map { n[it] + " " + n[it + 1] }
        val g = Gyeol()
        fun jeom(c: String) = (if (c.length == 16) 100 else 0) + c.length
        // 카드 번호 — 숫자 묶음을 이어 13~19자리, 끝자리 셈이 맞는 것(16자리를 먼저)
        for (h in hubo) for (m in beonP.findAll(h)) {
            val gr = m.value.split(' ', '-').filter { it.isNotEmpty() }
            for (i in gr.indices) for (j in i + 1..gr.size) {
                val c = gr.subList(i, j).joinToString("")
                if (c.length !in 13..19 || c.toSet().size <= 2 || !luhn(c)) continue
                if (g.beonho.isEmpty() || jeom(c) > jeom(g.beonho)) g.beonho = c
            }
        }
        // 유효기간 — 월/년, 가장 늦은 것
        var ysc = -1
        for (h in n) for (m in yuP.findAll(h)) {
            val mm = m.groupValues[1].toIntOrNull() ?: continue
            val yy = m.groupValues[2].toIntOrNull() ?: continue
            if (yy in 20..45 && yy * 100 + mm > ysc) { ysc = yy * 100 + mm; g.yuhyo = m.groupValues[1] + m.groupValues[2] }
        }
        // 뒷면 세 자리 — ① CVC·보안 글자 옆 ② 서명란 「끝 네 자리 + 세 자리」 ③ 세 자리만 있는 짧은 줄이 하나뿐일 때
        run kkeut@{
            n.forEachIndexed { i, h ->
                if (!cvcMal.containsMatchIn(h)) return@forEachIndexed
                for (hh in listOf(h) + (if (i + 1 < n.size) listOf(n[i + 1]) else emptyList())) {
                    val m = seP.findAll(hh.replace(yuP, " ")).lastOrNull()
                    if (m != null) { g.cvc = m.value; return@kkeut }
                }
            }
        }
        if (g.cvc.isEmpty()) for (h in n) { val m = seomyeongP.find(h); if (m != null) { g.cvc = m.groupValues[1]; break } }
        if (g.cvc.isEmpty()) {
            val c = n.filter { it.trim().length <= 6 && it.count { ch -> sut(ch) } == 3 }.map { it.filter { ch -> sut(ch) } }
            if (c.size == 1) g.cvc = c[0]
        }
        val mo = jul0.joinToString("").uppercase().replace(" ", "")
        ireumMok.firstOrNull { mo.contains(it.first) }?.let { g.ireum = it.second }
        return g
    }
}
