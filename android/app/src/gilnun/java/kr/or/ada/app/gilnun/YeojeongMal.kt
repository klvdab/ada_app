// 안드로이드 길눈 — 말로 하기에서 여정 다루기(묶음 b1, 아이폰 MalHagi.swift 의 여정·탈것·즐겨찾기 부분을 같은 말로)
// MalHagi.kt 는 함께 쓰는 파일이라 여기서 고치지 않고, 이 부품을 MalHagi.cheori 가 부르게 합니다(통합 쪽지 _tonghap/b1_yeojeong.md).
//   meonjeo      — 여정 끝·도착, "점지도로 걸을까요"의 대답(MalHagi 0번 하던 일 멈추기 바로 뒤에서 부름)
//   myeongryeong — 내렸어·탔어·얼마나 걸려·지금 가는 길·즐겨찾기·탈것만 말씀하심·어떻게 가실지의 대답
//   gagi         — 찾은 곳으로 탈것에 맞춰 안내 시작(걸어서면 맞는 점지도를 먼저 여쭘)
// 아이폰과 다른 점: 차를 요청할까요 묻기 대신, 차로 가실 때 "복지콜에 전화해 줘"로 이 지역 센터를 부를 수 있다고 알려 드림(2.8.0 교통편 부르기)
package kr.or.ada.app.gilnun

object YeojeongMal {
    private enum class Mureum { EOPSEUM, JEOM, BANGSIK, CHA, KOL }   // 2.53.0 (261016-A41, 이사장님 승인 2026-10-16 「2」) CHA 차를 요청할까요, KOL 어디에 전화할까요(아이폰과 같음)

    private var mureum = Mureum.EOPSEUM
    private var mureumTtae = 0L
    /** 말씀하신 가실 곳(아직 여정이 없을 때) */
    var mok: Jangso? = null
        private set
    /** 탈것만 먼저 말씀하셨을 때 기억 */
    private var talgeotDaegi: Talgeot? = null
    /** 2.39.0 (261013-A27, 이사장님 승인 2026-10-13, 아이폰 2.67.0과 같음) 걷는 안내 중 열차를 타신 것 같아 가실 곳을 여쭌 때 — 10분 안에 정하시면 열차 안으로 봄 */
    var yeolchaAnTtae = 0L
    /** 2.39.0 다음에 정하실 목적지에 쓸 탈것을 미리 정해 둠(「전철역」만 말씀하신 뒤 → 지하철) */
    fun talgeotDaegiNoki(t: Talgeot?) { talgeotDaegi = t }
    /** 2.39.0 「어떻게 가실까요」를 여쭙던 중인가(2분 안) — 전화로 끊긴 물음을 다시 여쭐 때 */
    fun bangsikMutneunJung(): Boolean = mureum == Mureum.BANGSIK && System.currentTimeMillis() - mureumTtae < 120_000L
    fun bangsikDasiYeojjum() { yeoJjum(Mureum.BANGSIK) }
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) mok 을 정한 때 — 여정이 없으면 3분 안의 것만 씀(아이폰과 같음) */
    private var mokTtae = 0L

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 기억해 둔 가실 곳 — 여정이 있거나, 이번 물음 흐름에서 3분 안에 정한 것만
     *  (여정이 끝난 뒤 「택시 탔어」「걸어가자」로 옛 목적지를 향해 안내를 시작하던 일) */
    val mokSaengsaeng: Jangso?
        get() {
            val m = mok ?: return null
            return if (YeojeongEngine.jigeum != null || System.currentTimeMillis() - mokTtae < 180_000) m else null
        }

    /** 2.516.18 열한째 과제 가실 곳 하나로 연결하기(이사장님 12-31 16:20 「1」, 두 폰 같음) — 찾아서 여쭌 곳을 같은 자리에 적음. 「걸어서」·「지하철로」·「택시로」·「택시 탔어」·「다른 길 알려 줘」가 모두 이곳으로.
     *  가시는 곳이 이미 있으면 적지 않음(바꿀지 먼저 여쭘) */
    fun chajeunNoki(j: Jangso) {
        if (YeojeongEngine.jigeum != null) return
        mok = j; mokTtae = System.currentTimeMillis()
    }
    /** 그곳이 아니라고 하셨거나 그만두심 — 적어 둔 곳을 지움(가시는 중이면 그대로) */
    fun chajeunJiugi() { if (YeojeongEngine.jigeum == null) mok = null }

    /** 하던 일 멈추기 때 — 묻던 말과 기다리던 목적지·탈것을 모두 비움 */
    fun mureumChoGihwa() {
        mureum = Mureum.EOPSEUM
        mok = null
        talgeotDaegi = null
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 전화·「그만」·「됐어」 때 — 묻던 말(점지도로 걸을까요·어떻게 가실까요)만 비움(아이폰 hwaginBiugi 와 같음) */
    fun mureumBiugi() {
        mureum = Mureum.EOPSEUM
    }

    /** 2.516.18 「어떻게 가실까요?」를 여쭙고 2분이 지나지 않았는가 */
    val bangsikMutneunJung: Boolean get() = mureum == Mureum.BANGSIK && System.currentTimeMillis() - mureumTtae < 120000L

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「점지도로 걸을까요」를 여쭌 때(여쭌 것이 없으면 0) — 마지막에 여쭌 물음을 가리는 데 씀 */
    /** 2.53.0 (261016-A41, 이사장님 승인 2026-10-16 「2」) 「차를 요청할까요」·「어디에 전화할까요」를 여쭌 때(없으면 0) */
    fun chaMureumTtae(): Long = if (mureum == Mureum.CHA || mureum == Mureum.KOL) mureumTtae else 0L

    fun jeomMureumTtae(): Long = if (mureum == Mureum.JEOM && JeomEngine.muleum != null) mureumTtae else 0L

    /** 2.109.0 점지도 먼저 — 말로 하기 밖(걷기 관문·걷는 중 다시 찾기)에서 점지도를 여쭐 때도 「네」를 점지도로 알아듣게(아이폰 2.144.0) */
    fun jeomMureumAllim(q: String) {
        yeoJjum(Mureum.JEOM)
        Sori.mal(q, MalGeup.ANNAE)
    }

    /** 2.502.0 (261207) 말로 하기 안에서 점지도를 여쭐 때 — 물음만 적어 두고 말은 말로 하기 대답이 함 */
    fun jeomMureumNoki() { yeoJjum(Mureum.JEOM) }

    private fun yeoJjum(m: Mureum) {
        mureum = m
        mureumTtae = System.currentTimeMillis()
        ChaBureugi.mureumBiugi()   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 새로 여쭈었으니 차 부르기의 묵은 물음을 거둠(아이폰과 같음)
    }

    private fun hwalseong(): GilnunActivity? = MalHagi.hwalseong?.get()

    /** 2.99.0 (261123) 차를 이미 부르셨거나 기다리시는 중이라는 말(콜 이름이 든 말은 뺌) */
    fun chaGidarimMal(z0: String): Boolean {
        val z = z0.filter { !" \t\n.,!?~·'\"".contains(it) }
        // 2.100.0 (261125, 아이폰 2.135.0과 같음) 「기다리라고 했다」 — 차 낱말이 없어도 차 기다림으로
        if (z.contains("기다리라고") || z.contains("기다리라니까") || z.contains("기다리래")) return true
        if (z.contains("콜")) return false
        val cha = listOf("차", "택시", "카카오", "기사").any { z.contains(it) } && !z.contains("차례")
        if (listOf("타면알려", "타면말", "타면얘기", "타면이야기").any { z.contains(it) }) return true
        if (cha && z.endsWith("타면") && z.length <= 6) return true
        if (cha && listOf("불렀", "잡았", "오고있", "온대", "온다고").any { z.contains(it) }) return true
        if (cha && listOf("기다리는중", "기다리고있", "기다려", "기다릴").any { z.contains(it) } && !z.contains("기다려줘")) return true
        return false
    }

    /** 여정 끝·도착, 점지도로 걸을까요의 대답 — 하면 참 */
    fun meonjeo(alts: List<String>, z: String, dap: (String, Boolean) -> Unit, jeomDap: Boolean = true, chaDap: Boolean = false): Boolean {
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 묻던 말을 잊는 때를 아이폰과 맞춤 — 점지도로 걸을까요는 1분, 어떻게 가실까요는 2분
        val sumyeong = if (mureum == Mureum.JEOM) 60000L else 120000L
        if (System.currentTimeMillis() - mureumTtae > sumyeong) mureum = Mureum.EOPSEUM
        val s = MalSajeon
        val y = YeojeongEngine.jigeum
        // 2.99.0 (261123) 「차 불렀어」·「차 기다리는 중」·「차 타면 알려 줄게」 — 아이폰 2.134.0과 같음(콜 이름이 든 말은 아래 콜 형편 알림으로)
        if (chaGidarimMal(z)) {
            mureum = Mureum.EOPSEUM
            Girok.namgi("cha_gidarim")
            val mk = y?.mokjeok?.ireum ?: ""
            dap("알겠습니다. 차를 기다리시는 것으로 알겠습니다. 차에 타시면 길눈이 저절로 알아채 " + (if (mk.isEmpty()) "" else "${mk}까지 ") + "차 안 안내를 시작합니다. 차에 탔어라고 말씀하셔도 됩니다.", false)
            return true
        }
        // 2.53.0 (261016-A41, 이사장님 승인 2026-10-16 「2」) 「차를 요청할까요」·「어디에 전화할까요」의 대답 — 콜 이름이면 곧장 걸고, 네면 어디에 걸지 여쭘(아이폰과 같음)
        if (mureum == Mureum.CHA || mureum == Mureum.KOL) {
            val o = NnKol.jaryo
            val jong = when { s.itda(alts, "kol_jangaein") -> "jangaein"; s.itda(alts, "kol_nabi") -> "nabi"; s.itda(alts, "kol_bokji") -> "bokji"; z.contains("콜택시") -> "jangaein"; else -> null }
            val k = (if (jong != null) KolJiyeok.chatgi(o, jong) else null) ?: KolJiyeok.ireumChatgi(o, alts)
            if (k != null) {
                mureum = Mureum.EOPSEUM
                Girok.namgi("malhagi_kol_georeum", mapOf("ireum" to k.ireum))
                ChaBureugi.geolgi(k, false, dap)
                return true
            }
            if (jong != null) {
                mureum = Mureum.EOPSEUM
                dap(if (KolJiyeok.mok(o).isEmpty()) KolJiyeok.mal(o) else "그 콜은 이 지역 목록에 없습니다. 콜 번호 알려 줘라고 말씀하시면 이 지역 번호를 읽어 드립니다.", false)
                return true
            }
            if (chaDap && z.length <= 10) {
                val hd = MalHagi.hwaginDap(alts)
                if (mureum == Mureum.CHA && hd == HwaginDap.YE) {
                    yeoJjum(Mureum.KOL)
                    val l = KolJiyeok.mok(o)
                    dap(if (l.isEmpty()) KolJiyeok.mal(o) else KolJiyeok.mal(o) + " 어디에 전화할까요? " + l.take(5).joinToString(", ") { it.ireum } + " 가운데 말씀해 주십시오. 복지콜이라고만 하셔도 이 지역 센터로 겁니다.", l.isNotEmpty())
                    return true
                }
                if (hd == HwaginDap.ANI) {
                    mureum = Mureum.EOPSEUM
                    dap("알겠습니다. 차에 타시면 차에 탔어라고 말씀해 주십시오.", false)
                    return true
                }
            }
        }
        // 여정 끝내기(여정이 있을 때만 — 없으면 MalHagi 의 따라 걷기 끝으로 넘김)
        if (y != null && (MalHagi.kkeutMal(z) || (s.itda(alts, "yeojeong_kkeut") && !z.contains("끝나")))) {   // 2.516.18 「안내 종료」·「종료해 줘」도
            mureum = Mureum.EOPSEUM
            MunIkkeulgi.meomchugi()
            if (MalgilEngine.geotneun) MalgilEngine.geuman(false)
            if (DoeEngine.sangtae == DoeEngine.Sangtae.ANNAE) DoeEngine.annaeGeuman()
            dap("", false)
            AnnaeEngine.kkeut()
            // 열한째 과제 — 안내 끝이면 가실 곳·탈것·먼 길 계획·여쭙던 말도 함께 지움
            mok = null; talgeotDaegi = null
            GilGyehoek.geuman("annae_kkeut"); MalHagi.chajeunMureumBiugi()
            return true
        }
        // 도착 — "도착", "도착했어", "다 왔어"를 목적지 이름으로 찾지 않고 여정 끝내기로(이사장님 승인 1)
        val dochakMal = setOf("도착", "도착했어", "도착했다", "도착했어요", "도착했습니다", "도착이야", "도착했네", "다왔어", "다왔다", "다왔어요", "다왔습니다", "다왔네", "도착완료", "여기도착")
        if (y != null && (dochakMal.contains(z) || (z.startsWith("도착") && z.length <= 6 && !z.contains("까지") && !z.contains("시간")))) {
            mureum = Mureum.EOPSEUM
            dap("도착하셨습니다. 여정을 마칩니다.", false)
            AnnaeEngine.kkeut()
            mok = null; talgeotDaegi = null   // 열한째 과제 — 닿은 곳을 다시 가실 곳으로 잡지 않게(먼 길 계획의 다음 차례는 그대로)
            return true
        }
        // 점지도로 걸을까요의 대답
        if (JeomEngine.muleum != null) {
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 네·아니오는 말 전체로만, 그리고 마지막에 여쭌 물음이 이것일 때만(jeomDap)
            val hd0 = if (jeomDap) MalHagi.hwaginDap(alts) else null
            val ye0 = hd0 == HwaginDap.YE
            val ani0 = hd0 == HwaginDap.ANI
            if (z.contains("위성") || (mureum == Mureum.JEOM && ani0 && !ye0 && z.length <= 10)) {
                mureum = Mureum.EOPSEUM
                // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 떠나기 전 「아니요」는 시작하지 않음. 「위성」이나 걷던 중 「아니요」는 점지도로 안내한다는 한마디만(엔진이 말함)
                if (ani0 && !z.contains("위성") && JeomEngine.muleum?.geotdeon != true) {
                    Girok.namgi("jeom_ani")
                    JeomEngine.muleumJiugi()
                    YeojeongEngine.kkeut()
                    Sori.meomchugi()
                    dap("알겠습니다. 시작하지 않겠습니다.", false)
                    return true
                }
                dap("", false)
                JeomEngine.muleumDap(false)
                return true
            }
            // 2.109.0 여러 점지도 가운데 고르기 — 「A급」「에이급」「둘째」「두 번째」「2번」
            val hb = JeomEngine.muleum?.hubo ?: emptyList()
            if (hb.size > 1) {
                val zz = z.lowercase()
                var k: Int? = null
                val deung = listOf("A" to listOf("a급", "에이급"), "B" to listOf("b급", "비급"), "C" to listOf("c급", "씨급", "시급"))
                for ((d, ms) in deung) if (ms.any { zz.contains(it) }) { val i = hb.indexOfFirst { it.deunggeup == d }; if (i >= 0) k = i }
                if (k == null) {
                    k = when {
                        zz.contains("셋째") || zz.contains("세번째") || zz.contains("3번") -> 2
                        zz.contains("둘째") || zz.contains("두번째") || zz.contains("2번") -> 1
                        zz.contains("첫째") || zz.contains("첫번째") || zz.contains("1번") -> 0
                        else -> null
                    }
                }
                val kk = k
                if (kk != null && kk < hb.size) {
                    mureum = Mureum.EOPSEUM
                    dap((if (hb[kk].deunggeup.isEmpty()) "" else hb[kk].deunggeup + "급 ") + "점지도로 걷습니다.", false)
                    JeomEngine.muleumGoreugi(kk)
                    return true
                }
            }
            if (z.contains("점지도") || (mureum == Mureum.JEOM && ye0 && !ani0 && z.length <= 10)) {
                mureum = Mureum.EOPSEUM
                dap("점지도로 걷습니다.", false)
                JeomEngine.muleumDap(true)
                return true
            }
        }
        return false
    }

    /** 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 엘리베이터·에스컬레이터 말인가(z 는 띄어쓰기를 뺀 말) */
    fun seunggangiMal(z: String): Boolean =
        listOf("엘리베이터", "엘레베이터", "엘리베이타", "엘레베이타", "엘베", "앨베", "승강기", "에스컬레이터", "에스컬레이타", "에스컬", "에스칼", "무빙워크", "리프트").any { z.contains(it) }

    /** 여정 명령 — 하면 참 */
    fun myeongryeong(alts: List<String>, z: String, dap: (String, Boolean) -> Unit): Boolean {
        val s = MalSajeon
        val y = YeojeongEngine.jigeum
        val tg = talgeotChatgi(z)
        // 어떻게 가실지 여쭌 말의 대답 — "지하철로", "버스로"
        val m0 = mok
        if (mureum == Mureum.BANGSIK && m0 != null && tg != null && z.length <= 10) {
            mureum = Mureum.EOPSEUM
            gagi(m0, tg, dap)
            return true
        }
        // 2.515.0 (261223-A143, 아이폰과 같음) 「엘베 내렸어」도 같음 — 걷는 안내나 역으로 가는 안내를 끊지 않음
        if (s.itda(alts, "naerim") && seunggangiMal(z) && !MalHagi.mureumMal(z) && y?.danggye != Danggye.TANEUN_JUNG) {
            dap(if (y == null) "네, 알겠습니다." else "네, 알겠습니다. 하던 안내를 그대로 계속합니다.", false)
            return true
        }
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「나왔어」 갈래는 말 전체이거나 짧은 말의 끝일 때만 내림(「소리가 안 나왔어」는 내림 아님, 아이폰과 같음)
        // 2.503.0 (261207) 「서울역 하차 시 어느 방향으로 나가」처럼 묻는 말이면 「내렸다」로 보지 않음(아이폰과 같음)
        if (!MalHagi.mureumMal(z) && (s.itda(alts, "naerim") || s.naoatdaMal(alts))) {
            // 2.516.17 (할일장 대클 15번, 아이폰과 같음) 달리는 중이면 택시 요금도 끝내지 않고 한 번 더 여쭘
            if (y != null && (y.danggye == Danggye.TANEUN_JUNG || y.danggye == Danggye.TANEUN_GOT_KKAJI) && AnnaeEngine.naerimHwaginPillyo(true)) { dap("", false); return true }
            // 2.504.0 (261212, 이사장님 승인 「다 넣어야지」, 아이폰과 같음) 택시 요금을 세던 중이면 다 센 요금을 말씀드림
            val yo = TaxiMiteo.kkeut(true)
            if (y != null && (y.danggye == Danggye.TANEUN_JUNG || y.danggye == Danggye.TANEUN_GOT_KKAJI)) {
                dap(yo, false)
                AnnaeEngine.naeryeotda()
                hwalseong()?.cheotHwamyeonEuro(null)
            } else {
                dap(if (yo.isEmpty()) "지금 타고 가시는 여정이 없습니다. 가실 곳을 말씀해 주시면 안내하겠습니다." else yo, false)
            }
            return true
        }
        // 2.60.0 (261017-A48, 이사장님 승인 2026-10-17) 「탈것 바꿔」·「탈것 목록」 — 첫 화면의 탈것 목록을 펼침(아이폰 2.90.0과 같음)
        val zt = z.replace(" ", "")
        if (zt.contains("탈것") && (zt.contains("바꿔") || zt.contains("바꾸") || zt.contains("목록") || zt.contains("고를") || zt.contains("골라"))) {
            if (y != null && (y.danggye == Danggye.TANEUN_JUNG || y.danggye == Danggye.NAM_EUN_GIL || (y.jiha != null && y.danggye == Danggye.TANEUN_GOT_KKAJI))) {
                YeojeongEngine.talgeotMokrokPyeolgi(false)
                hwalseong()?.cheotHwamyeonEuro(null)
                val tn = Annae.talgeotIreum(y.talgeot)
                val al = if (y.danggye == Danggye.NAM_EUN_GIL || y.talgeot == Talgeot.GEOREUM) "걷고 계신 것으로" else "$tn${Annae.eulReul(tn)} 타고 계신 것으로"
                dap("탈것 목록을 펼쳤습니다. 지금은 $al 알고 있습니다. 첫 화면 맨 위 단추 아래에서 고르시거나, 기차 탔어처럼 말씀해 주십시오.", false)
            } else {
                dap("지금 가시는 여정이 없습니다. 가실 곳을 말씀해 주시면 안내하겠습니다.", false)
            }
            return true
        }
        // 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 12-23 「엘베 탔어」를 차에 타신 것으로 알던 일 — 엘리베이터·에스컬레이터는 걷는 길의 하나
        if (s.itda(alts, "tatda") && seunggangiMal(z) && !MalHagi.mureumMal(z)) {
            Girok.namgi("seunggangi_tatda", mapOf("danggye" to (y?.danggye?.toString() ?: "eopseum")))
            if (y != null && y.danggye == Danggye.TANEUN_JUNG && (y.talgeot == Talgeot.CHA || y.talgeot == Talgeot.BEOSEU)) {
                dap("", false)
                if (AnnaeEngine.naerimHwaginPillyo(true)) return true   // 2.516.17 달리는 중이면 한 번 더 여쭘
                AnnaeEngine.naeryeotda(mal = "차에서 내려 걸으시는 것으로 알겠습니다. 점지도가 있는지 확인해 드리겠습니다.")
            } else dap(if (y == null) "네, 알겠습니다." else "네, 알겠습니다. 하던 안내를 그대로 계속합니다.", false)
            return true
        }
        if (s.itda(alts, "tatda")) {
            val m = mokSaengsaeng   // 2.32.0 여정이 없으면 3분 안에 정한 곳만(끝난 여정의 옛 목적지로 가지 않게, 아이폰과 같음)
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 「차에 탔어」「택시 탔어」는 여정에 지하철 길이 있어도 늘 차 안 안내로.
            //   지하철 역 알림은 「지하철 탔어」「열차 탔어」「전철 탔어」라고 하실 때만(아이폰과 같음)
            // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 「6호선 탔어」도 지하철로 — 예전에는 호선을 몰라 차 안 안내로 넘어갔음
            val hoMal = MalHagi.hoseonMal(z)
            if (hoMal != null) JihacheolEngine.hoseonHint = hoMal
            val jihaMal = z.contains("지하철") || z.contains("열차") || z.contains("전철") || hoMal != null ||
                listOf("신분당", "경의중앙", "공항철도", "수인분당", "경춘선", "우이신설", "신림선", "김포골드", "서해선").any { z.contains(it) }
            // 열셋째 과제 — 「여기는 고속터미널역이야」라고 알려 주신 자리나 땅속에서 「탔어」만 하시면 지하철(버스를 기다리시던 중이면 버스)
            val yeokEseo = (TalgeotGamji.jiha || Wichi.jigeum?.sonJari == true) && !z.contains("차") && !z.contains("택시") && !z.contains("버스") && y?.beoseu == null
            val beoseuMal = !jihaMal && z.contains("버스") && !z.contains("고속버스")
            val chaMal = !jihaMal && !beoseuMal && (z.contains("차") || z.contains("택시"))
            val jihaRo = jihaMal || yeokEseo
            // 2.504.0 (261212) 「택시 탔어」 — 드라이빙 모드면 택시 요금을 세기 시작(아이폰과 같음)
            if (chaMal && z.contains("택시") && AnnaeSeoljeong.deuraibingDoem) TaxiMiteo.sijak()
            if (y != null) {
                dap("", false)
                when {
                    jihaRo -> if (y.jiha != null) JihacheolEngine.tatda(false) else AnnaeEngine.talgeotBarojapgi(Talgeot.JIHACHEOL)
                    beoseuMal || (!chaMal && y.beoseu != null) ->
                        if (y.beoseu != null) AnnaeEngine.beoseuTatda() else { AnnaeEngine.talgeotBarojapgi(Talgeot.BEOSEU); BeoseuTagi.tanHu() }
                    else -> AnnaeEngine.chaTatda()
                }
                hwalseong()?.cheotHwamyeonEuro(null)
            } else if (m != null && jihaRo) {
                MalHagi.chajeunMureumBiugi()
                dap("", false)
                YeojeongEngine.jeonghagi(Mokjeok(m.ireum, m.lat, m.lon, m.juso))
                AnnaeEngine.talgeotBarojapgi(Talgeot.JIHACHEOL)
                hwalseong()?.cheotHwamyeonEuro(null)
            } else if (m != null) {
                MalHagi.chajeunMureumBiugi()   // 열한째 과제 — 여쭙던 말을 거두고 그곳으로
                dap("", false)
                AnnaeEngine.chaTagi(m)
                hwalseong()?.cheotHwamyeonEuro(null)
            } else {
                talgeotDaegi = Talgeot.CHA
                dap("차 안 안내를 하겠습니다. ${Seoljeong.ho}, 어디로 가십니까?", true)
            }
            return true
        }
        // 2.84.0 (261027-A72, 이사장님 승인 2026-10-27 「1」, 아이폰 2.119.0과 같음) 「얼마나 걸릴까」, 「시간이 얼마나」도. 「○○까지」가 있으면 가실 곳을 정하지 않으셨어도 그곳을 찾아 답함
        if (s.itda(alts, "sigan") || MalHagi.siganMal(z)) {
            val t = alts.firstOrNull() ?: ""
            val q = MalHagi.kkajiGot(t)
            if (q != null) {
                val yi = y?.let { MalSajeon.ttuk(it.mokjeok.ireum) }
                val qz = MalSajeon.ttuk(q)
                if (yi == null || !(yi.contains(qz) || qz.contains(yi))) { MalHagi.kkajiSiganDap(q, t, dap); return true }
            }
            if (y == null) dap("아직 가시는 곳이 없습니다. ${Seoljeong.ho}, 어디로 가실까요?", true)
            else geollineunDap(dap)   // 2.62.0
            return true
        }
        if (s.itda(alts, "jigeum_gil") || s.itda(alts, "charye")) {
            if (y != null) {
                dap("", false)
                AnnaeEngine.hyeonhwang()
            } else {
                dap("지금 가시는 길이 없습니다. ${Seoljeong.ho}, 어디로 가실까요?", true)
            }
            return true
        }
        if (s.itda(alts, "jeulgyeo_mok")) {
            val l = Jeulgyeo.mokrok.take(5).map { it.ireum }
            if (l.isEmpty()) {
                dap("즐겨찾기가 비어 있습니다. 가시는 곳에서 즐겨찾기에 담아 줘라고 말씀하시면 담아 둡니다.", false)
            } else {
                dap("즐겨찾기에 담긴 곳은 ${l.joinToString(", ")}입니다. ${Seoljeong.ho}, 어디로 가실까요?", true)
            }
            return true
        }
        if (s.itda(alts, "jeulgyeo_dam")) {
            val j: Jangso? = y?.mokjeok?.jangso ?: mok
            if (j != null) {
                if (Jeulgyeo.damgi(j)) dap("${j.ireum}${MalHagi.eul(j.ireum)} 즐겨찾기에 담았습니다.", false)
                else dap("${j.ireum}${MalHagi.eun(j.ireum)} 이미 즐겨찾기에 있습니다.", false)
            } else {
                dap("담을 곳이 없습니다. 먼저 가실 곳을 말씀해 주십시오.", false)
            }
            return true
        }
        // 탈것만 말씀하심 — "걸어가자", "지하철로 가자"
        if (tg != null && z.length <= 8) {
            val m = mokSaengsaeng   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 여정이 없으면 3분 안에 정한 곳만(아이폰과 같음)
            if (y != null) {
                if (tg == Talgeot.GEOREUM) {
                    dap("", false)
                    if (y.danggye == Danggye.TANEUN_JUNG) { if (!AnnaeEngine.naerimHwaginPillyo(true)) AnnaeEngine.naeryeotda() } else AnnaeEngine.georeoGagi()
                    hwalseong()?.cheotHwamyeonEuro(null)
                } else {
                    gagi(y.mokjeok.jangso, tg, dap)
                }
            } else if (m != null) {
                MalHagi.chajeunMureumBiugi()   // 열한째 과제 — 여쭙던 말을 거두고 그곳으로
                gagi(m, tg, dap)
            } else {
                talgeotDaegi = tg
                dap("${Seoljeong.ho}, 어디로 가실지 먼저 말씀해 주십시오.", true)
            }
            return true
        }
        return false
    }

    /** 즐겨찾기 이름이 말 속에 있으면 그곳(긴 이름부터) — MalHagi 가 가실 곳을 찾기 전에 볼 수 있음 */
    fun jeulgyeoChatgi(z: String): Jangso? {
        val l = Jeulgyeo.mokrok.sortedByDescending { it.ireum.length }
        return l.firstOrNull { val nz = MalSajeon.ttuk(it.ireum); nz.length >= 2 && z.contains(nz) }?.jangso
    }

    /** 탈것에 맞춰 안내 시작 — 대답을 먼저 하고 안내 엔진을 움직임(말 차례가 맞게). tg0 이 없으면 말 속에서 찾은 것이나 기억한 것 */
    fun gagi(j: Jangso, tg0: Talgeot?, dap: (String, Boolean) -> Unit, apMal: String = "") {
        // 2.516.9 (할일장 대클 7번, 아이폰과 같음) 지하철을 타고 가시는 중에 목적지를 바꾸시면 — 지하철 상태를 이어 가며 새 목적지로
        val yj0 = YeojeongEngine.jigeum
        if ((tg0 == null || tg0 == Talgeot.JIHACHEOL) && yj0 != null && yj0.danggye == Danggye.TANEUN_JUNG && YeojeongEngine.talgeot == Talgeot.JIHACHEOL && JihacheolEngine.dolgo) {
            mok = j; mokTtae = System.currentTimeMillis()
            Jeulgyeo.sseum(j)
            dap(apMal + "지금 타신 열차에서 ${j.ireum}까지 길을 다시 찾습니다.", false)
            JihacheolEngine.mokjeokBakkugi(j) { m -> if (m.isNotEmpty()) Sori.mal(m) }
            return
        }
        mok = j
        mokTtae = System.currentTimeMillis()
        Jeulgyeo.sseum(j)
        val w = Wichi.jigeum
        val d: Double? = if (w != null) Wichi.geori(w.lat, w.lon, j.lat, j.lon) else null
        val yj = YeojeongEngine
        val yy = yj.jigeum
        yj.talgeotSaeroBogi()   // 2.31.0 묵은 탈것 판단을 지우고 새로 봄(이사장님 승인 2026-10-09)
        val taneunJung = yj.sokdoChujeong != Talgeot.GEOREUM || (yy != null && yy.danggye == Danggye.TANEUN_JUNG && yy.jiha == null && yj.choegeunTalgeotUmjigim)
        var tg = tg0 ?: talgeotDaegi
        talgeotDaegi = null
        // 2.39.0 가까운 역(1.5킬로미터 안)까지 지하철로 가실 수는 없으므로 걸어서(아이폰 2.67.0과 같음)
        if (tg == Talgeot.JIHACHEOL && d != null && d < 1500 && j.ireum.contains("역") && yeolchaAnTtae == 0L) tg = Talgeot.GEOREUM
        if (tg == null) {
            if (taneunJung) tg = yj.jikimTalgeot ?: (if (yj.sokdoChujeong == Talgeot.JIHACHEOL) Talgeot.JIHACHEOL else Talgeot.CHA)   // 2.9.0 땅속이면 지하철로, 2.36.0 기차·배 지킴이면 그 탈것
            else if (d == null || d <= 3000) tg = Talgeot.GEOREUM   // 걷기 기준 3킬로미터(이사장님 12-12)
        }
        val mk = Mokjeok(j.ireum, j.lat, j.lon, j.juso)
        val a = hwalseong()
        // 2.107.0 (261126, 이사장님 승인 「첫단계부터 끝까지 꼼꼼하게 해보자」, 아이폰 2.142.0과 같음) 탈것을 말씀하지 않으셨고 타고 가는 중이 아닌데,
        //   길을 물으셨거나 30킬로미터 넘게 멀거나 바다 건너 섬이면 — 무엇을 타고 갈지 여쭙지 않고 길눈이 가장 알맞은 길을 짜서 여쭘
        if (tg0 == null && !taneunJung && d != null) {
            val mureoNa = System.currentTimeMillis() - GilGyehoek.gilMureumTtae < 120_000L
            val sm = Seom.chatgi(j)
            val seomGa = sm != null && !Seom.anIn(sm, Wichi.jigeum)
            val jageunSeomGa = GilGyehoek.jejuInga(j.lat, j.lon) && d > 1200
            if ((mureoNa && d > 1200) || d > 30_000 || seomGa || (jageunSeomGa && mureoNa)) {
                GilGyehoek.gilMureumTtae = 0L
                if (MalHagi.gyehoekJean(j, dap, apMal)) return
            }
        }
        if (tg == null) {
            yj.jeonghagi(mk)
            a?.cheotHwamyeonEuro(null)
            yeoJjum(Mureum.BANGSIK)
            dap(apMal + "걸어가시기에는 먼 곳입니다. ${Seoljeong.ho}, 차로, 지하철로, 버스로 가운데 어떻게 가실까요?", true)
            return
        }
        when (tg) {
            Talgeot.GEOREUM -> {
                // 맞는 점지도가 있으면 묻지 않고 점지도로(12-10). 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) — 마이크는 여럿 가운데 고르실 수 있을 때만
                a?.cheotHwamyeonEuro(null)
                AnnaeEngine.georeoGagiBoda(j) { q ->
                    if (q != null) {
                        yeoJjum(Mureum.JEOM)
                        dap(apMal + q, (JeomEngine.muleum?.hubo?.size ?: 0) > 1)
                    } else {
                        dap(apMal, false)
                    }
                }
            }
            Talgeot.CHA, Talgeot.GICHA, Talgeot.GOSOKBEOSEU, Talgeot.SEONBAK -> {
                if (taneunJung) {
                    dap(apMal + "타고 가시는 중이니 ${if (tg == Talgeot.CHA) "차" else tg.ireum} 안 안내로 연결합니다.", false)
                    AnnaeEngine.chaTagi(j)
                } else {
                    yj.jeonghagi(mk)
                    yeoJjum(Mureum.CHA)   // 2.53.0 (261016-A41, 이사장님 승인 2026-10-16 「2」) 아이폰과 같이 여쭘
                    dap(apMal + "차를 요청할까요? 이미 차가 있으시면 타신 뒤 차에 탔어라고 말씀해 주십시오.", true)
                }
                a?.cheotHwamyeonEuro(null)
            }
            Talgeot.JIHACHEOL -> {
                // 2.9.0 이미 열차를 타고 가는 중이면 역 입구 안내를 건너뛰고 곧장 역 알림(아이폰 2.40.0과 같음)
                // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 땅속 승강장에 서 계실 때 곧장 역 알림을 시작하던 일 —
                //   움직임 감지기가 지하철로 보고 30초 안에 탈것이 실제로 움직였을 때만 타고 가는 중으로 봄.
                //   아니면 역 입구에 닿은 것으로 보아(ipguDochak) 열차가 움직이면 저절로 역 알림을 시작(아이폰과 같음)
                val umjigimNa = TalgeotGamji.majimakTalgeot > 0 && System.currentTimeMillis() - TalgeotGamji.majimakTalgeot < 30_000
                // 2.39.0 걷는 안내 중 열차를 타신 것 같아 가실 곳을 여쭌 뒤면(10분 안) 열차 안으로 봄(아이폰 2.67.0과 같음)
                val yeolchaAn = yeolchaAnTtae > 0 && System.currentTimeMillis() - yeolchaAnTtae < 600_000L
                yeolchaAnTtae = 0L
                if ((TalgeotGamji.chujeong == Talgeot.JIHACHEOL && umjigimNa) || yeolchaAn) {
                    Sori.mal(apMal + "타고 가시는 중이니 지하철 길을 찾아 곧장 역 알림을 시작합니다.", MalGeup.JEONGBO)
                    // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 이용자가 지하철로 가자고 하셨으니 짐작 안내가 아님(땅 위 구간에서 차로 되돌리지 않음, 아이폰과 같음)
                    JihacheolEngine.jungganSijak(j, false) { ok, mal ->
                        hwalseong()?.cheotHwamyeonEuro(null)
                        if (!ok) {
                            // 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 역 안내를 못 시작하면 목적지와 지하철을 담아 두고 타신 역을 여쭘
                            yj.jeonghagi(mk)
                            yj.talgeotBarojapgi(Talgeot.JIHACHEOL)
                            yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
                            TalgeotGamji.barojapgi(Talgeot.JIHACHEOL)
                            MalHagi.tanYeokNoki()
                            dap((if (mal == JihacheolEngine.TAN_YEOK_MUREUM) "" else "$mal ") + "어느 역에서 타셨습니까? 약수역처럼 말씀해 주십시오.", true)
                            return@jungganSijak
                        }
                        dap(mal, false)
                    }
                    return
                }
                val ttangsok = TalgeotGamji.jiha
                val buteo: Jari? = if (ttangsok) TalgeotGamji.jisangJari else null
                Sori.mal(apMal + "지하철 길을 찾는 중입니다.", MalGeup.JEONGBO)
                JihacheolEngine.gilChatgi(j, buteo) { gg, k ->
                    if (gg != null) {
                        if (ttangsok) {
                            // 이미 땅속(역 안) — 걷는 안내 없이 역 입구에 닿은 것으로
                            dap(gg.mal, false)
                            AnnaeEngine.jihacheolGagi(j, gg, true)
                            JihacheolEngine.ipguDochak()
                        } else {
                            dap("${gg.mal} 들어갈 곳은 ${gg.ipgu.ireum}입니다.", false)
                            AnnaeEngine.jihacheolGagi(j, gg)
                        }
                        hwalseong()?.cheotHwamyeonEuro(null)
                    } else {
                        yj.jeonghagi(mk)
                        if (k == JihacheolEngine.TAN_YEOK_MUREUM) {
                            // 2.73.0 (261024-A61, 아이폰 2.105.0과 같음) 땅속이라 자리를 믿을 수 없으면 타실 역을 여쭘
                            yj.talgeotBarojapgi(Talgeot.JIHACHEOL)
                            mureum = Mureum.EOPSEUM
                            MalHagi.tanYeokNoki()
                            dap(JihacheolEngine.TAN_YEOK_MAL, true)
                            return@gilChatgi
                        }
                        yeoJjum(Mureum.BANGSIK)
                        dap("$k 걸어서, 차로, 버스로 가운데 어떻게 가실까요?", true)
                    }
                }
            }
            Talgeot.BEOSEU -> {
                if (w == null) {
                    dap(apMal + "아직 위치를 잡는 중이라 가까운 정류장을 찾지 못했습니다. 잠시 뒤 다시 말씀해 주십시오.", false)
                    return
                }
                Sori.mal(apMal + "타실 버스를 찾는 중입니다.", MalGeup.JEONGBO)
                // 2.516.19 (할일장 대클 114번, 아이폰과 같음) 가장 가까운 정류장만 말하던 것 — 몇 번 버스를 어디서 타고 어디서 내리는지부터
                Beoseu.hanBeon(w.lat, w.lon, j.lat, j.lon) { h ->
                if (h != null) {
                    Girok.namgi("beoseu_gil", mapOf("noseon" to h.noseon, "tal" to h.tal.ireum, "naeril" to h.naeril.ireum))
                    dap(h.mal, false)
                    AnnaeEngine.beoseuGagi(j, h.tal)
                    BeoseuTagi.miriJeong(h)
                    hwalseong()?.cheotHwamyeonEuro(null)
                    return@hanBeon
                }
                Beoseu.gakkaun(w.lat, w.lon) { r ->
                    val jr = r?.firstOrNull()
                    if (jr != null) {
                        dap("한 번에 가는 버스를 찾지 못했습니다. 가장 가까운 정류장은 ${Beoseu.julMal(jr)}입니다.", false)
                        AnnaeEngine.beoseuGagi(j, jr)
                        hwalseong()?.cheotHwamyeonEuro(null)
                    } else {
                        yj.jeonghagi(mk)
                        yeoJjum(Mureum.BANGSIK)
                        dap("가까운 정류장을 찾지 못했습니다. 걸어서, 차로, 지하철로 가운데 어떻게 가실까요?", true)
                    }
                }
                }
            }
        }
    }

    /** 말 속의 탈것(아이폰 talgeotChatgi) — z 는 MalSajeon.ttuk 한 말 */
    fun talgeotChatgi(z: String): Talgeot? {
        if (z.contains("지하철") || z.contains("전철")) return Talgeot.JIHACHEOL
        if (z.contains("버스") && !z.contains("버스터미널") && !z.contains("고속버스")) return Talgeot.BEOSEU
        if (z.contains("걸어") || z.contains("도보") || z.contains("걷자")) { AnnaeEngine.georeoMalTtae = System.currentTimeMillis(); return Talgeot.GEOREUM }
        if (z.contains("택시") || z.contains("차타고") || z.startsWith("차로") || z.contains("차로가") || z.contains("타고가")) return Talgeot.CHA
        return null
    }

    /** 남은 거리와 대략 걸리는 시간(길 막힘은 넣지 못한 셈) */
    /** 2.62.0 (261017-A50, 이사장님 승인 2026-10-17) 「차에 탔어, 집까지 얼마나 걸리겠니」 — 차로 가시면 지금 길 상황(카카오 길찾기, 협회 서버 sigan.php)으로,
     *  기차는 맞춘 열차의 도착 예정 시각으로 답함(웹 길눈 2026-09-17에서 옮김, 아이폰과 같음). 못 받으면 예전처럼 거리로 어림 */
    private fun geollineunDap(dap: (String, Boolean) -> Unit) {
        val y = YeojeongEngine.jigeum; val w = Wichi.jigeum
        if (y == null || w == null) { dap(geollineunMal(), false); return }
        val t = YeojeongEngine.talgeot
        val dy = GichaAnnae.dochakYejeong
        if (t == Talgeot.GICHA && dy != null) {
            dap("타신 열차는 ${dy.first}에 ${GichaAnnae.sigakMalHagi(dy.second)}에 도착할 예정입니다. " + geollineunMal().replace(" 길 막힘은 넣지 못한 셈입니다.", ""), false)
            return
        }
        val meon = Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
        if (!(t == Talgeot.CHA || t == Talgeot.BEOSEU || t == Talgeot.GOSOKBEOSEU || (t == Talgeot.GEOREUM && meon > 3000))) { dap(geollineunMal(), false); return }
        val f = { v: Double -> String.format(java.util.Locale.US, "%.6f", v) }
        Tongsin.json("sigan.php", mapOf("la1" to f(w.lat), "lo1" to f(w.lon), "la2" to f(y.mokjeok.lat), "lo2" to f(y.mokjeok.lon))) { o ->
            if (o == null || !o.optBoolean("ok", false) || !o.has("sec")) { dap(geollineunMal(), false); return@json }
            val bun = Math.max(1, Math.round(o.optDouble("sec") / 60).toInt())
            val bunMal = if (bun < 60) "${bun}분" else if (bun % 60 == 0) "${bun / 60}시간" else "${bun / 60}시간 ${bun % 60}분"
            val deo = if (t == Talgeot.BEOSEU) " 버스는 정류장마다 서므로 이보다 더 걸립니다." else ""
            dap("${y.mokjeok.ireum}까지 차로 가는 길로 ${Annae.geoMal(o.optDouble("meter"))}, 지금 길 상황으로 약 $bunMal 걸립니다.$deo", false)
        }
    }

    fun geollineunMal(): String {
        val y = YeojeongEngine.jigeum ?: return "아직 가시는 곳이 없습니다."
        val w = Wichi.jigeum ?: return "아직 위치를 잡는 중입니다. 잠시 뒤 다시 물어 주십시오."
        val d = Wichi.geori(w.lat, w.lon, y.mokjeok.lat, y.mokjeok.lon)
        val t = YeojeongEngine.talgeot
        val (sokdo, doragam) = when (t) {
            Talgeot.GEOREUM -> 1.1 to 1.3
            Talgeot.JIHACHEOL -> 8.5 to 1.3
            Talgeot.BEOSEU -> 5.0 to 1.4
            Talgeot.GICHA -> 25.0 to 1.2
            Talgeot.GOSOKBEOSEU -> 20.0 to 1.2
            Talgeot.SEONBAK -> 8.0 to 1.15   // 2.36.0 배(시속 약 29킬로미터)
            Talgeot.CHA -> 7.0 to 1.35
        }
        val bun = maxOf(1, Math.round(d * doragam / sokdo / 60).toInt())
        val bunMal = if (bun < 60) "${bun}분" else (if (bun % 60 == 0) "${bun / 60}시간" else "${bun / 60}시간 ${bun % 60}분")
        val tal = if (t == Talgeot.GEOREUM) "걸어서" else "${t.ireum}${ro(t.ireum)}"
        return "${y.mokjeok.ireum}까지 남은 거리는 ${Annae.geoMal(d)}, $tal 대략 $bunMal 걸립니다. 길 막힘은 넣지 못한 셈입니다."
    }

    /** 으로·로 — 받침이 없거나 ㄹ 받침이면 로 */
    private fun ro(w: String): String {
        val ch = w.lastOrNull() ?: return "로"
        val c = ch.code - 0xAC00
        if (c < 0 || c >= 11172) return "로"
        val j = c % 28
        return if (j == 0 || j == 8) "로" else "으로"
    }
}
