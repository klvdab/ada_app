// 2.516.18 (할일장 대클 68, 이사장님 12-29 17시 22분·18시 4분 「짧게 말하기 승인」, 아이폰과 같음)
//   말 길이를 짧게로 하시면 방향 말을 「3시로」처럼 방향 먼저·꾸밈말 없이 바꿈. 위험 경고는 손대지 않음. 모든 말이 Sori.mal 을 거쳐 나감
package kr.or.ada.app.gilnun

object Jjalge {
    val kyeojim: Boolean get() = try { AnnaeSeoljeong.malGili == 1 } catch (e: Exception) { false }

    private val ppael = listOf("방향이 어긋났습니다.", "방향이 어긋났습니다", "방향이 다릅니다.", "가실 쪽을 다시 잡아 주십시오.", "가실 쪽을 다시 잡아 주세요.")
    private val gyuchik = listOf(
        Regex("뒤로,? ?6시 방향으로 돌아 ?서[가-힣]*") to "6시로",
        Regex("뒤로 돌아 ?서십시오") to "6시로",
        Regex("([0-9]{1,2})시 방향에 ([가-힣A-Za-z0-9 ]{1,14}?)(이|가|은|는)? ?있습니다") to "$1시 $2",
        Regex("([0-9]{1,2})시 방향으로 (?:(?!걸음|미터|킬로)[가-힣 ]){0,12}?(십시오|세요|습니다|니다)") to "$1시로",
        Regex("([0-9]{1,2})시 방향입니다") to "$1시",
        Regex("([0-9]{1,2})시 방향(으로|에서|의|에)?") to "$1시",
    )

    fun juri(t: String, geup: MalGeup): String {
        if (!kyeojim || geup == MalGeup.GYEONGGO || !(t.contains("시") || t.contains("방향"))) return t
        var s = t
        for (p in ppael) s = s.replace(p, "")
        for ((a, b) in gyuchik) s = a.replace(s, b)
        val jul = ArrayList<String>()
        for (m in s.split(". ")) { val x = m.trim(); if (x.isNotEmpty() && jul.lastOrNull()?.trim('.', ' ') != x.trim('.', ' ')) jul.add(x) }
        s = jul.joinToString(". ").replace("  ", " ").trim()
        return if (s.isEmpty()) t else s
    }
}
