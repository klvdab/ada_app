// 2.515.0 (261223-A143, 이사장님 12-23 14시 44분 메타 안경 시험, 아이폰과 같음) 전체 읽기 — 천천히 훑으시는 동안 보인 글을 모아(GeulMoa) 처음부터 끝까지 한 번에 읽음
package kr.or.ada.app.gilnun

object JeoncheIlgi {
    private val main = android.os.Handler(android.os.Looper.getMainLooper())
    var moeuneun = false
        private set
    /** 카메라 눈이 꺼져 있을 때 시키셨으면 켜진 뒤 시작 */
    private var yeyakT = 0L
    var yeyak: Boolean
        get() = System.currentTimeMillis() - yeyakT < 20000   // 20초 안에 켜졌을 때만
        set(v) { yeyakT = if (v) System.currentTimeMillis() else 0L }
    private var moa = GeulMoa()
    private var beon = 0
    private var sijakT = 0L
    private var saeT = 0L
    private var soriT = 0L
    private var gyeonuT = 0L
    private var ilgiT = 0L
    private var jangT = 0L
    private val namEun = ArrayList<String>()

    /** 모으거나 읽는 동안에는 사람·물건 말이 끼어들지 않게(위험 경고는 그대로) */
    val jongyong: Boolean get() {
        if (moeuneun) return true
        if (ilgiT == 0L) return false
        if (System.currentTimeMillis() - ilgiT < 1500 || Sori.malhaneunJung) return true
        ilgiT = 0L
        return false
    }

    fun sijak() {
        yeyak = false
        if (!BogiNun.kyeojim || moeuneun) return
        moa = GeulMoa(); namEun.clear(); ilgiT = 0L; beon += 1
        sijakT = System.currentTimeMillis(); saeT = sijakT
        moeuneun = true
        NunMal.biugi()
        Sori.mal("전체 읽기입니다. 글 위를 12시 쪽에서 6시 쪽으로 천천히 훑어 주십시오. 새 글을 볼 때마다 소리가 납니다. 새 글이 없으면 모아서 읽어 드립니다.")
        Girok.namgi("jeonche_ilgi", mapOf("sijak" to true))
        val b = beon
        jang(b); main.postDelayed({ boda(b) }, 500)
        BogiNun.byeonhwa?.invoke()
    }

    private fun jang(b: Int) {
        if (!moeuneun || b != beon) return
        jangT = System.currentTimeMillis()
        BogiNun.hanJangBatgi { j ->
            GeulIlgi.ilgiTeul(j.inputImage(), j.garo, j.sero) { l ->
                j.kkeut()
                val w = j.garo.toDouble(); val h = j.sero.toDouble()
                val k = l.filter { it.mal.length >= 2 }.map { GeulMoa.Kan(it.mal, it.teul.left / w, it.teul.top / h, it.teul.right / w, it.teul.bottom / h) }
                val jallim = if (k.any { it.x1 > 0.985 }) "3시 쪽" else if (k.any { it.x0 < 0.015 }) "9시 쪽" else null
                main.post {
                    if (moeuneun && b == beon) { batgi(GeulMoa.charye(k).map { it.mal }, jallim); main.postDelayed({ jang(b) }, 500) }
                }
            }
        }
    }

    private fun batgi(l: List<String>, jallim: String?) {
        val now = System.currentTimeMillis()
        if (moa.deo(l) > 0) {
            saeT = now
            if (now - soriT > 1000) { soriT = now; Eum.naegi(EumJong.HWAKSIN) }
        }
        if (jallim != null && now - gyeonuT > 5000 && !Sori.malhaneunJung) { gyeonuT = now; Sori.mal("${jallim}에 글이 더 있습니다.") }
    }

    private fun boda(b: Int) {
        if (!moeuneun || b != beon) return
        val now = System.currentTimeMillis()
        if (now - sijakT > 120000) { kkeutnaegi(); return }
        if (now - sijakT > 12000 && !Sori.malhaneunJung && (if (moa.su > 0) now - saeT > 6000 else now - sijakT > 30000)) { kkeutnaegi(); return }
        if (now - jangT > 5000) jang(b)   // 장면을 놓쳤으면 다시 청함
        main.postDelayed({ boda(b) }, 500)
    }

    /** 모으기를 마치고 읽음 — 새 글이 6초 없을 때, 단추를 다시 누르실 때, 「다 봤어」·「읽어 줘」 */
    fun kkeutnaegi() {
        if (!moeuneun) return
        kkeugi()
        val l = moa.gyeolgwa()
        Girok.namgi("jeonche_ilgi", mapOf("jul" to l.size, "cho" to ((System.currentTimeMillis() - sijakT) / 1000).toInt()))
        if (l.isEmpty()) { Sori.mal("읽을 글자를 찾지 못했습니다. 글에서 두 뼘쯤 떼고 밝은 곳에서 다시 해 주십시오."); return }
        namEun.clear()
        val t = StringBuilder()
        for (x in l) { if (t.length + x.length > 2000 && t.isNotEmpty()) { namEun.add(t.toString()); t.setLength(0) }; t.append(x).append(". ") }
        namEun.add(t.toString())
        daeum("모두 ${l.size}줄입니다. ")
    }

    /** 「나머지 읽어 줘」 — 긴 글의 다음 토막 */
    fun daeum(ap: String = "") {
        if (namEun.isEmpty()) { Sori.mal("남은 글이 없습니다."); return }
        val t = namEun.removeAt(0)
        ilgiT = System.currentTimeMillis()
        BogiNun.bangeum(t)
        Sori.mal(ap + t + (if (namEun.isEmpty()) " 끝까지 읽었습니다." else " 글이 더 있습니다. 나머지 읽어 줘라고 하십시오."))
    }

    fun kkeugi() {
        if (!moeuneun) return
        moeuneun = false; beon += 1
        BogiNun.byeonhwa?.invoke()
    }

    /** 말 — z 는 띄어쓰기를 뺀 말 */
    fun mal(z: String) = z.length <= 16 && (listOf("전체읽", "전체를읽", "전체다읽", "전체내용", "책자읽", "책자를읽", "책자전체").any { z.contains(it) } ||
        (BogiNun.kyeojim && listOf("모두읽", "다읽어", "끝까지읽").any { z.contains(it) })) &&
        listOf("메일", "뉴스", "기사", "문자", "공지", "일정", "소식").none { z.contains(it) }
}
