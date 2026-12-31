package kr.or.ada.app.gilnun

/** 2.516.18 여덟째 과제 화면을 만질 때(이사장님 12-30 정하심, 방안 승인 12-31 12시 50분 「그래」, 두 폰 같음)
 *  화면을 만지시면 하던 말은 바로 멈추고, 기다리던 말 가운데 길 안내와 경고만 남겨 두었다가 이어서 말함.
 *  지난 곳을 말하지 않게 길 안내는 8초(걸음·미터를 말하는 것은 3초 — 12-31 13시 6분), 경고는 15초가 지나면 버림. 길 안내는 같은 갈래면 가장 새것 하나만. 안내가 끝나거나 길이 바뀌어도 버림. */
object NamginMal {
    const val ANNAE_CHO = 8.0
    const val GYEONGGO_CHO = 15.0
    /** 걸음·미터를 말하는 길 안내 — 늦으면 남은 걸음이 달라짐 */
    const val GEOREUM_CHO = 3.0
    /** 줄에 선 말 하나의 됨됨이 */
    class Han(val gal: String, val gyeonggo: Boolean, val cho: Double, val t: String)
    /** 부저 뒤에 붙는 경고의 짧은 말 */
    const val GYEONGGO_MAL = "경고말"
    /** 걷고 타는 동안 길눈이 스스로 하는 안내(아이폰 SoriEngine.geotneunAnnae 와 같음) */
    val ANNAE = setOf("AnnaeEngine", "JeomEngine", "YeojeongEngine", "MalgilEngine", "JihacheolEngine", "GichaAnnae", "ChaGeodeul", "ChaMat", "DoeEngine",
        "MunBanghyang", "MunIkkeulgi", "JidoAllim", "JidoGeot", "GanpanAllim", "GeurinBun", "TalgeotGamji", "TalgeotJikimi", "BeoseuTagi", "WichiEngine", "TeokAllim")

    // ── 아홉째 과제 길 안내가 카메라 설명보다 먼저(이사장님 12-31 13시 6분, 두 폰 같음) ──
    /** 카메라 눈이 하는 말(문 찾기·발 앞 계단·앞 거리는 걷는 데 바로 쓰는 말이라 넣지 않음) */
    val NUN = setOf("BogiNun", "NunMal", "HolloJikim", "KeunNun", "KeunNunLive", "GeulIlgi", "SaramGamji", "SangpumIlgi", "JipyeSaek", "Hanmadi", "GarikiIlgi", "BitAlgi", "QrChatgi", "QrView",
        "KeoseoIlgi", "AnmyeonEngine", "AnmyeonView", "GongganBogi", "JodoAllim", "SajinIlgi", "KameraNun", "KameraNunIl", "MetaNun", "NunGwanri", "NunModeu")
    /** 지나는 곳·간판 이름처럼 서두르지 않는 안내 — 카메라 말보다 앞서기는 하되 하던 말을 끊지는 않음 */
    val NEUGEUT = setOf("JidoAllim", "JidoGeot", "GanpanAllim")
    /** 하던 말(jigeum)을 끊고 새 길 안내(sae)부터 할 것인가 — 카메라가 본 위험은 끊지 않음 */
    fun kkeunki(jigeum: String, jigeumGyeonggo: Boolean, sae: String) = !jigeumGyeonggo && jigeum in NUN && sae in ANNAE && sae !in NEUGEUT

    fun geuphan(gal: String, gyeonggo: Boolean) = gyeonggo || gal == GYEONGGO_MAL
    /** 아직 말해도 되는가 — cho 는 그 말이 들어온 뒤 지난 초 */
    fun yuhyo(gal: String, gyeonggo: Boolean, cho: Double, t: String) = cho <= (if (geuphan(gal, gyeonggo)) GYEONGGO_CHO else if (t.contains("걸음") || t.contains("미터")) GEOREUM_CHO else ANNAE_CHO)
    /** 남길 말의 자리(말할 차례대로) — 경고가 먼저 */
    fun goreugi(jul: List<Han>, annae: Set<String> = ANNAE): List<Int> {
        val g = ArrayList<Int>(); val a = ArrayList<Int>()
        for ((i, m) in jul.withIndex()) {
            if (!yuhyo(m.gal, m.gyeonggo, m.cho, m.t)) continue
            if (geuphan(m.gal, m.gyeonggo)) g.add(i)
            else if (m.gal in annae) { a.removeAll { jul[it].gal == m.gal }; a.add(i) }
        }
        return g + a
    }
}
