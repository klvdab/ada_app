// 안드로이드 길눈 — 말로 그린 길(실내, 2.7.0, 묶음 b2 점지도 마저, 대표님 지시). 아이폰 Malgil.swift 2.14.0(이사장님 승인)과 같은 자료, 같은 흐름.
// 이사장님이 몸으로 익혀 말로 적어 두신 실내 길(보기: 사무실 ↔ 집)을 손대지 않고 따라 걷게 합니다.
// ① 폰이 걸음을 세고(가속도, 곧바로) 방향을 보며(자이로 합성 방향) 정해진 걸음에 닿으면 다음 안내를 스스로 말함
// ② 세 걸음 앞에서 다음 할 일을 미리, 방향이 75도 넘게 틀어지면 멈추라고, 예상보다 많이 걸으면 확인하라고 알림
// ③ 엘리베이터는 8초 넘게 멈췄다가 다시 두 걸음 걸으면 내린 것으로 봄. 문처럼 걸음 수가 없는 대목은 네 걸음 걸으면 다음으로
// ④ 나스 음악 열쇠가 있는 폰에만 내줌(/jeom/malgil.php, 지금은 이사장님 한 분). 열쇠는 음악 묶음이 넣는 자리에서 읽음(tkGajyeogi)
package kr.or.ada.app.gilnun

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import android.view.View
import org.json.JSONObject
import kotlin.math.abs
import kotlin.math.sqrt

data class MalgilMok(val id: String, val ireum: String, val gagiSu: Int, val ogiSu: Int)

object MalgilEngine : SensorEventListener {
    private class Dangye(val mal: String, val juui: String, var n: Int, var jong: String, val gak: Double?, var tan: Boolean = false)
    // jong: georeum, gyedan, elev, meomchum, dochak, georeum_dochak

    var mok: List<MalgilMok> = emptyList()
        private set
    var geotneun = false
        private set
    var jemok = ""
        private set
    var jul = ""
        private set
    /** 상태가 바뀌면 한 번(화면이 채움) */
    var byeonhwa: (() -> Unit)? = null

    private var S: List<Dangye> = emptyList()
    private var si = -1
    private var geol = 0
    private var ddo = false
    private var gidaeHeading: Double? = null
    private var bangMal = 0L
    private var bangEotgeum = 0
    private var majimak = ""

    private var ctx: Context? = null
    /** 2.106.0 (261126, 이사장님 「사무실에서 집으로 갔으면 자동으로 집에서 사무실이 되어야」, 아이폰 2.141.0과 같음)
     *  마지막으로 끝까지 걸은 길과 방향 — 다음에는 그 거꾸로(되돌아가는 길)를 먼저 */
    private var jigeumGil: Pair<String, Boolean>? = null
    /** 2.501.0 (261205, 이사장님 건의 13:57 「말로 그리는 그 지도에도 항상 현재 위치부터 시작할 수 있도록」·승인 18:05 「1」, 아이폰과 같음)
     *  ① 시작할 때 「지금 어디 계십니까?」 ② 걷는 중 「지금 ○○이야」·「다음」·「이전 단계」 ③ 걸음 수 없는 대목은 방향을 바꾸시거나 여덟 걸음 ④ 중간에 그만둔 길은 「이어서 갈까요?」 */
    var jariMutneun = false
        private set
    private var jariMutTtae = 0L
    private var ieoseoSi: Int? = null
    private var meomBang: Double? = null
    // 2.504.0 (261210 대클, 이사장님 승인 「1」 9시 37분, 아이폰과 같음) 12-10 아침 출근 길 — 엘리베이터에서 내리신 뒤 걸음을 8분 가까이 세지 못해 다음 안내가 없었고
    //   마지막 일곱 걸음도 세지 못해 도착을 말하지 못한 일. ①폰 만보기(걸음 세기 센서)로 걸음을 함께 셈 ②엘리베이터는 기압계로 층이 바뀐 것을 알고 멈춘 뒤 두 걸음이면 내림
    //   ③45초 넘게 나아감이 없으면 먼저 「지금 어디쯤이세요」 ④걷는 중 단계 이름만 말씀하셔도(지금·여기 없이) 지금이나 다음 두 단계 안이면 그 단계로
    private var pedoCheot = -1f
    private var pedoJigeum = 0
    private var pedoGijun = 0
    /** 2.515.0 (261221, 이사장님 승인 「네」) 엘리베이터에서 내린 때 — 그 뒤 6초 동안 늦게 온 만보기 숫자는 걸음으로 치지 않고 기준으로만 삼음 */
    private var elevNaerinTtae = 0L
    private var nopi = 0.0
    private var nopiCheot: Double? = null
    private var nopiGijun: Double? = null
    private var nopiMaji = 0.0
    private var nopiByeon = 0L
    private var nopiDoem = false
    private var cheungBakkwim = false
    private var elevGeolGijun = 0
    private var jinjeon = 0L
    private var mureumSu = 0
    private var jungMureum = false
    /** 길눈이 여쭙고 대답을 기다리는 중(처음 자리 물음·걷는 중 물음) — 말로 하기가 마이크를 엶 */
    val mutneunJung: Boolean get() = jariMutneun || jungMureum
    private fun majimak(): Pair<String, Boolean>? {
        val p = ctx?.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE) ?: return null
        val id = p.getString("majimak_id", null) ?: return null
        return id to p.getBoolean("majimak_ogi", false)
    }
    /** 이 길에서 먼저 내놓을 방향 — 마지막으로 끝까지 걸은 것이 이 길이면 그 거꾸로, 아니면 가는 길 */
    fun meonjeoOgi(m: MalgilMok): Boolean {
        val mj = majimak() ?: return false
        return m.ogiSu > 0 && mj.first == m.id && !mj.second
    }
    /** 되돌아가는 길(끝까지 걸은 길이 있을 때만) */
    fun doraganeunGil(): Pair<MalgilMok, Boolean>? {
        val mj = majimak() ?: return null
        val m = mok.firstOrNull { it.id == mj.first } ?: return null
        if (m.ogiSu <= 0) return null
        return m to !mj.second
    }
    private var smgr: SensorManager? = null
    private var sm = 9.8
    private var base = 9.8
    private var wi = false
    private var lastStep = 0L
    private var meomchumSijak: Long? = null
    private val main = Handler(Looper.getMainLooper())
    private var dolgo = false
    private val sigye = object : Runnable {
        override fun run() {
            if (!dolgo) return
            dolgi()
            main.postDelayed(this, 1000)
        }
    }

    /** 나스 음악 열쇠 — 음악 묶음이 열쇠를 다른 곳에 두면 이 자리를 바꿔 채움 */
    var tkGajyeogi: () -> String = {
        val c = ctx
        Yeolsoe.eumakTk(c)   // 2.7.0 통합 — 나스 음악 열쇠는 한 도우미로
    }
    private val tk: String get() = tkGajyeogi()
    val yeolsoeItda: Boolean get() = tk.isNotEmpty()

    fun sijak(c: Context) {
        if (ctx == null) ctx = c.applicationContext
        JeomSeol.sijak(c)
    }

    // MARK: 2.64.0 (261017-A52, 이사장님 승인 2026-10-17) 「집에 가자」·「사무실 가자」 — 말로 하기에서 곧바로 쓸 수 있게 목록을 폰에 남겨 둠
    //   (웹 길눈 malbuteugi.js 1.9·malgil_mok.js 0.1에서 옮김, 아이폰 2.94.0과 같음)
    private const val MOK_KI = "gilnunMalgilMok"
    private var mokIlgeum = false

    /** 말로 하기를 세울 때 한 번 — 남겨 둔 목록을 읽고, 열쇠가 있으면 새로 받음 */
    fun mokJunbi(c: Context) {
        if (ctx == null) ctx = c.applicationContext
        if (mokIlgeum) return
        mokIlgeum = true
        if (mok.isEmpty()) try {
            val a = org.json.JSONArray(c.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE).getString(MOK_KI, "[]") ?: "[]")
            val l = ArrayList<MalgilMok>()
            for (i in 0 until a.length()) { val r = a.optJSONObject(i) ?: continue
                l.add(MalgilMok(r.optString("id"), r.optString("ireum"), r.optInt("gagi"), r.optInt("ogi"))) }
            mok = l.filter { it.id.isNotEmpty() }
        } catch (x: Exception) {}
        if (yeolsoeItda) mokBatgi { }
    }

    /** 2.106.0 (261126, 아이폰 2.141.0과 같음) 「사무실(지하 1층 105호) ↔ 집(11층 1111호)」 → 「사무실에서 집으로」(오는 길이면 거꾸로) */
    fun eodiseo(m: MalgilMok, ogi: Boolean): String {
        val nm = m.ireum.split("↔").map { it.substringBefore("(").trim() }
        if (nm.size < 2 || nm[0].isEmpty() || nm[1].isEmpty()) return if (ogi) "오는 길" else "가는 길"
        val a = if (ogi) nm[1] else nm[0]
        val b = if (ogi) nm[0] else nm[1]
        return "${a}에서 $b${ro(b)}"
    }

    private fun ro(w: String): String {
        val c = (w.lastOrNull() ?: return "으로").code - 0xAC00
        return if (c in 0 until 11172 && (c % 28 == 0 || c % 28 == 8)) "로" else "으로"
    }

    /** 말(띄어쓰기 뺀 글)에서 「○○ 가자」를 찾음 — 찾으면 (길, 오는 길인지, 이름) */
    fun malroChatgi(z: String): Triple<MalgilMok, Boolean, String>? {
        if (!yeolsoeItda || geotneun || mok.isEmpty()) return null
        if (!Regex("(가자|갈래|가줘|데려다|안내해|가고싶|갈게)").containsMatchIn(z)) return null
        for (m in mok) {
            val nm = m.ireum.split("↔").map { it.substringBefore("(").filter { ch -> !ch.isWhitespace() } }
            if (nm.size < 2 || nm[0].isEmpty() || nm[1].isEmpty()) continue
            for ((from, to, ogi) in listOf(Triple(nm[0], nm[1], false), Triple(nm[1], nm[0], true))) {
                if (Regex(Regex.escape(to) + "(에|으로|로|까지)?(가자|갈래|가줘|데려|안내|가고|갈게)").containsMatchIn(z))
                    return Triple(m, ogi, "${from}에서 $to${ro(to)}")
            }
        }
        return null
    }

    // MARK: 받기

    /** 목록 — 거짓이면 열쇠가 없거나 닿지 못함 */
    fun mokBatgi(kkeut: (Boolean) -> Unit) {
        if (!yeolsoeItda) { kkeut(false); return }
        Tongsin.json("/jeom/malgil.php", mapOf("a" to "mok", "tk" to tk), 20000) { o ->
            if (o == null || !o.optBoolean("ok", false)) { kkeut(false); return@json }
            val l = ArrayList<MalgilMok>()
            val a = o.optJSONArray("list")
            if (a != null) for (i in 0 until a.length()) {
                val r = a.optJSONObject(i) ?: continue
                val id = r.opt("id") as? String ?: continue
                l.add(MalgilMok(id, (r.opt("ireum") as? String) ?: id, (Jeomjido.su(r, "gagi") ?: 0.0).toInt(), (Jeomjido.su(r, "ogi") ?: 0.0).toInt()))
            }
            mok = l
            // 2.64.0 말로 하기에서 곧바로 쓰도록 남겨 둠
            try {
                val a = org.json.JSONArray()
                l.forEach { a.put(JSONObject().put("id", it.id).put("ireum", it.ireum).put("gagi", it.gagiSu).put("ogi", it.ogiSu)) }
                ctx?.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE)?.edit()?.putString(MOK_KI, a.toString())?.apply()
            } catch (x: Exception) {}
            kkeut(true)
        }
    }

    // MARK: 걷기

    fun sijak(c: Context, m: MalgilMok, ogi: Boolean) {
        sijak(c)
        Tongsin.json("/jeom/malgil.php", mapOf("a" to "get", "id" to m.id, "tk" to tk), 20000) { o ->
            val dan = o?.optJSONObject("gil")?.optJSONArray(if (ogi) "ogi" else "gagi")
            if (dan == null || dan.length() == 0) {
                Sori.mal("길을 받아 오지 못했습니다. 통신과 나스 음악 열쇠를 확인해 주십시오.")
                return@json
            }
            val l = ArrayList<Dangye>()
            for (i in 0 until dan.length()) l.add(pulgi(dan.optJSONObject(i) ?: JSONObject()))
            S = l
            jemok = eodiseo(m, ogi)   // 2.106.0 (261126, 아이폰 2.141.0과 같음) 「사무실에서 집으로」처럼
            geotneun = true
            Wichi.wiseongDolligi()
            umjikKyeogi()
            jigeumGil = m.id to ogi
            Girok.namgi("malgil", mapOf("id" to m.id, "ogi" to ogi))
            si = -1   // 2.501.0 지금 자리를 여쭙는 동안 걸음이 앞 길 단계에 붙지 않게
            ieoseoSi = null
            val p = ctx?.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE)
            if (p != null && p.getString("jungdan_id", null) == m.id && p.getBoolean("jungdan_ogi", false) == ogi) {
                val jsi = p.getInt("jungdan_si", -1)
                if (jsi > 0 && jsi < S.size && System.currentTimeMillis() - p.getLong("jungdan_t", 0L) < 12 * 3600_000L) ieoseoSi = jsi
            }
            jariMutneun = true
            jariMutTtae = System.currentTimeMillis()
            val jsi = ieoseoSi
            val q = if (jsi != null)
                "$jemok, 모두 ${S.size}단계입니다. 지난번 ${jsi + 1}단계, ${yoyak(jsi)}에서 멈추셨습니다. 이어서 가시려면 네, 처음부터는 처음, 다른 곳이면 지금 계신 곳을 말씀해 주십시오."
            else "$jemok, 모두 ${S.size}단계입니다. 지금 어디 계십니까? 계신 곳을 말씀해 주시면 거기서부터 안내합니다. 처음 자리시면 처음이라고 하십시오."
            Girok.namgi("malgil_jari_mureum", mapOf("ieoseo" to ((jsi ?: -1) + 1)))
            MalHagi.malgilJariMutgi(q)
            val ttae = jariMutTtae
            main.postDelayed({
                if (jariMutneun && jariMutTtae == ttae && geotneun) {
                    jariMutneun = false
                    Girok.namgi("malgil_jari_dap", mapOf("dap" to "eopseum", "i" to 1))
                    mal("대답이 없어 처음부터 안내합니다. 걷다가 지금 계신 곳을 말씀하시면 그 단계로 맞춥니다.")
                    main.postDelayed({ dangye(0) }, 4000)
                }
            }, 25000)
            byeonhwa?.invoke()
        }
    }

    fun geuman(malHagi: Boolean = true) {
        if (!geotneun) return
        Girok.namgi("malgil_geuman", mapOf("i" to si + 1, "geol" to geol))
        val g = jigeumGil
        if (g != null && si > 0 && si < S.size - 1) {   // 2.501.0 중간에 그만둔 자리를 남김 — 다음에 「이어서 갈까요?」
            ctx?.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE)?.edit()?.putString("jungdan_id", g.first)?.putBoolean("jungdan_ogi", g.second)
                ?.putInt("jungdan_si", si)?.putLong("jungdan_t", System.currentTimeMillis())?.apply()
        }
        jariMutneun = false
        umjikKkeugi()
        geotneun = false
        si = -1
        jul = ""
        if (malHagi) Sori.mal("말로 적은 나만의 길 안내를 그만둡니다.")
        byeonhwa?.invoke()
    }

    fun dasiDeutgi() {
        Sori.mal(if (majimak.isEmpty()) "들려 드릴 안내가 없습니다." else majimak)
    }

    // MARK: 2.501.0 지금 자리 맞추기(말로, 아이폰과 같음)

    private fun yoyak(i: Int): String {
        if (i < 0 || i >= S.size) return ""
        return S[i].mal.split(",")[0].split(".")[0].take(30)
    }

    private fun ttuk(t: String): String = t.filter { " \t\n.,!?~·'\"".indexOf(it) < 0 }

    /** 말씀에서 곳 이름만 남김 — 「지금 엘리베이터 앞이야」 → 「엘리베이터앞」 */
    private fun gotMal(z0: String): String {
        var z = ttuk(z0)
        for (a in listOf("지금은", "지금", "여기는", "여기가", "여기", "저는", "나는", "제가", "내가")) if (z.startsWith(a)) { z = z.substring(a.length); break }
        for (b in listOf("에도착했어", "도착했어", "에도착", "에왔어", "왔어", "에있어", "있어", "이에요", "예요", "입니다", "이야", "야", "이요", "요", "에서", "에"))
            if (z.endsWith(b) && z.length > b.length + 1) { z = z.substring(0, z.length - b.length); break }
        return z
    }

    /** 두 글에 함께 든 가장 긴 이어진 글자 수 */
    private fun gatEun(a: String, b: String): Int {
        if (a.isEmpty() || b.isEmpty()) return 0
        var best = 0
        var prev = IntArray(b.length + 1)
        for (i in 1..a.length) {
            val cur = IntArray(b.length + 1)
            for (j in 1..b.length) if (a[i - 1] == b[j - 1]) { cur[j] = prev[j - 1] + 1; if (cur[j] > best) best = cur[j] }
            prev = cur
        }
        return best
    }

    /** 말씀하신 곳이 든 단계 — 걷는 중이면 지금 단계와 가까운 쪽을 먼저 */
    private fun danggyeChatgi(z: String): Int? {
        val g = gotMal(z)
        if (g.length < 2) return null
        val pilyo = if (g.length <= 3) g.length else 3
        var bestN = 0
        var bestI = -1
        for (i in S.indices) {
            val n = gatEun(g, ttuk(S[i].juui + S[i].mal))
            if (n < pilyo) continue
            val geori = if (si >= 0) abs(i - si) else i
            val bg = if (si >= 0) abs(bestI - si) else bestI
            if (bestI < 0 || n > bestN || (n == bestN && geori < bg)) { bestN = n; bestI = i }
        }
        return if (bestI >= 0) bestI else null
    }

    /** 말로 하기가 이 길에 대한 말이면 받아 처리하고 참 — 「지금 어디 계십니까」의 대답, 걷는 중의 「다음」·「이전 단계」·「지금 ○○이야」 */
    fun malBatgi(z0: String): Boolean {
        val z = ttuk(z0)
        if (jariMutneun && geotneun) {
            if (System.currentTimeMillis() - jariMutTtae > 120000) { jariMutneun = false; return false }
            val ne = z in listOf("네", "예", "응", "어", "그래", "그래요", "좋아", "네네", "예예", "넵", "넹", "녜") || ((z.startsWith("네") || z.startsWith("예")) && z.length <= 4) || z.startsWith("이어서")
            if (z.contains("처음") && z.length <= 8) {
                jariMutneun = false
                Girok.namgi("malgil_jari_dap", mapOf("dap" to "cheoeum", "i" to 1))
                mal("처음부터 안내합니다.")
                main.postDelayed({ dangye(0) }, 1500)
                return true
            }
            val jsi = ieoseoSi
            if (ne && jsi != null) {
                jariMutneun = false
                Girok.namgi("malgil_jari_dap", mapOf("dap" to "ieoseo", "i" to jsi + 1))
                mal("${jsi + 1}단계부터 이어서 안내합니다.")
                main.postDelayed({ dangye(jsi) }, 1500)
                return true
            }
            val i = danggyeChatgi(z)
            if (i != null) {
                jariMutneun = false
                Girok.namgi("malgil_jari_dap", mapOf("dap" to "mal", "i" to i + 1, "mal" to z.take(30)))
                mal("${i + 1}단계부터 안내합니다.")
                main.postDelayed({ dangye(i) }, 1500)
                return true
            }
            if (ne || (z.startsWith("아니") && z.length <= 6)) {
                jariMutneun = false
                Girok.namgi("malgil_jari_dap", mapOf("dap" to "cheoeum", "i" to 1))
                mal("처음부터 안내합니다.")
                main.postDelayed({ dangye(0) }, 1500)
                return true
            }
            if (z.length <= 20) {
                Girok.namgi("malgil_jari_dap", mapOf("dap" to "mot", "mal" to z.take(30)))
                mal("그곳을 이 길에서 찾지 못했습니다. 다른 말로 말씀해 주시거나, 처음이라고 하십시오.")
                jariMutTtae = System.currentTimeMillis()
                MalHagi.malgilJariMutgi("")
                return true
            }
            return false
        }
        if (!geotneun || si < 0) return false
        // 2.504.0 길눈이 먼저 여쭌 뒤 — 「계속」이면 그대로, 단계 이름만 말씀하셔도 그 단계로
        if (jungMureum && z.length <= 8 && (listOf("계속", "그대로", "괜찮", "가고있").any { z.startsWith(it) } || z in listOf("네", "예", "응", "넵", "네네"))) {
            jungMureum = false; jinjeon = System.currentTimeMillis()
            Girok.namgi("malgil_mureum_dap", mapOf("dap" to "gyesok", "i" to si + 1))
            mal("알겠습니다. ${si + 1}단계를 이어서 안내합니다.")
            return true
        }
        if (z.length <= 10 && listOf("지금", "여기", "다음", "이전", "앞으로", "넘어가", "건너뛰", "전단계", "앞단계", "처음").none { z.startsWith(it) }) {
            val i = danggyeChatgi(z)
            if (i != null && i >= si && i <= si + 2) {
                jungMureum = false
                Girok.namgi("malgil_son", mapOf("mal" to "ireum", "i" to si + 1, "dan" to i + 1, "geol" to geol))
                if (i == si) mal("지금 ${si + 1}단계입니다. " + S[si].mal) else {
                    mal("알겠습니다. ${i + 1}단계로 맞춥니다.")
                    main.postDelayed({ dangye(i) }, 1500)
                }
                return true
            }
        }
        if (z.length <= 8 && listOf("다음", "다음단계", "앞으로", "넘어가", "건너뛰").any { z.startsWith(it) }) {
            Girok.namgi("malgil_son", mapOf("mal" to "daeum", "i" to si + 1, "geol" to geol))
            daeum()
            return true
        }
        if (z.length <= 8 && listOf("이전단계", "전단계", "앞단계", "이전").any { z.startsWith(it) }) {
            Girok.namgi("malgil_son", mapOf("mal" to "ijeon", "i" to si + 1, "geol" to geol))
            if (si > 0) dangye(si - 1) else mal("첫 단계입니다. " + (S.firstOrNull()?.mal ?: ""))
            return true
        }
        if ((z.startsWith("지금") || z.startsWith("여기")) && z.length <= 24) {
            val i = danggyeChatgi(z)
            if (i != null) {
                Girok.namgi("malgil_son", mapOf("mal" to "jari", "i" to si + 1, "dan" to i + 1, "geol" to geol))
                mal("알겠습니다. ${i + 1}단계로 맞춥니다.")
                main.postDelayed({ dangye(i) }, 1500)
                return true
            }
        }
        return false
    }

    // MARK: 단계 풀기(웹과 같은 규칙)

    private fun pulgi(s: JSONObject): Dangye {
        val t = (s.opt("mal") as? String) ?: ""
        val d = Dangye(t, (s.opt("juui") as? String) ?: "", 0, "georeum", sigak(t))
        val b0 = Seoljeong.bopok
        val bocok = if (b0 > 0.3 && b0 < 1.2) b0 else 0.7
        val g = Jeomjido.su(s, "georeum")
        val m = Jeomjido.su(s, "meter")
        if (g != null && g > 0) d.n = g.toInt()
        else if (m != null && m > 0) d.n = Jeomjido.bannol(m / bocok).toInt()
        if (t.contains("계단") && d.n == 0) { d.n = 3; d.jong = "gyedan" }
        val cheung = Regex("층\\s*$|층 단추|단추로\\s*\\d+층|지하\\s*1층").containsMatchIn(t)
        if (cheung && (t.contains("엘리베이터") || t.contains("단추")) && g == null) d.jong = "elev"
        else if (d.n == 0) d.jong = "meomchum"
        if ((s.opt("pyosi") as? String) == "도착") d.jong = if (d.n > 0) "georeum_dochak" else "dochak"
        return d
    }

    /** "9시 방향", "10시 30분 방향" → 몸 기준 도(오른쪽 +) */
    fun sigak(t: String): Double? {
        val r = Regex("(\\d{1,2})\\s*시(\\s*30\\s*분)?\\s*방향").find(t) ?: return null
        val sv = r.value
        val h = sv.takeWhile { it.isDigit() }.toDoubleOrNull() ?: 12.0
        val ban = if (sv.contains("30")) 0.5 else 0.0
        val d = ((h % 12) + ban) * 30
        return if (d > 180) d - 360 else d
    }

    // MARK: 흐름

    private fun dangye(i: Int) {
        if (!geotneun || i >= S.size) return
        bangEotgeum = 0
        if (si >= 0 && si < S.size) Girok.namgi("malgil_neomeogam", mapOf("i" to si + 1, "geol" to geol, "n" to S[si].n))   // 2.106.0 (261126) 단계마다 기록
        si = i; geol = 0; ddo = false
        val k = S[i]
        var tt = (if (k.juui.isEmpty()) "" else k.juui.trim('.', ' ') + ". ") + k.mal
        if (k.jong == "elev") tt += ". 엘리베이터에서 내리셔서 걷기 시작하시면 다음을 알려 드리겠습니다."
        mal(tt)
        jul = "${i + 1}단계 — ${k.mal}"
        val h = Wichi.hapBang
        Girok.namgi("malgil_dangye", mapOf("i" to i + 1, "n" to k.n, "jong" to k.jong, "bang" to h))
        val g = k.gak
        if (g != null && h >= 0) gidaeHeading = (h + g + 360) % 360
        else if (g == null) gidaeHeading = null
        if (k.jong == "dochak") { kkeutnaegi(); return }
        meomBang = if (k.jong == "meomchum" && h >= 0) h else null   // 2.501.0 걸음 수 없는 대목 — 방향을 바꾸시면 넘어감
        meomchumSijak = null
        pedoGijun = pedoJigeum; jinjeon = System.currentTimeMillis(); mureumSu = 0; jungMureum = false
        nopiGijun = if (k.jong == "elev") nopi else null; cheungBakkwim = false; elevGeolGijun = 0
        // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 걷는 동안 단계마다 화면을 다시 그리고 커서를 옮기지 않음 — 톡백이 안내 말과 겹쳐 같은 말을 두 번 하던 일. 다시 그림은 시작·그만·끝에만
    }

    private fun daeum() { if (si + 1 < S.size) dangye(si + 1) else kkeutnaegi() }

    private fun kkeutnaegi() {
        umjikKkeugi()
        geotneun = false
        jul = ""
        Girok.namgi("malgil_kkeut")
        ctx?.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE)?.edit()?.remove("jungdan_id")?.apply()   // 2.501.0 끝까지 걸었으면 이어서 갈 자리는 지움
        jigeumGil?.let { g -> ctx?.getSharedPreferences("gilnun_malgil", Context.MODE_PRIVATE)?.edit()?.putString("majimak_id", g.first)?.putBoolean("majimak_ogi", g.second)?.apply() }
        main.postDelayed({ Sori.mal("닿으셨습니다. 말로 적은 나만의 길 안내를 마칩니다.") }, 2500)
        byeonhwa?.invoke()
    }

    private fun georeum() {
        if (!geotneun || si < 0 || si >= S.size) return
        val k = S[si]
        geol += 1
        jinjeon = System.currentTimeMillis()
        if (k.jong == "georeum" || k.jong == "gyedan" || k.jong == "georeum_dochak") {
            if (k.n >= 6 && geol == k.n - 3 && si + 1 < S.size) {
                val dm = S[si + 1].mal.split(",")[0].split(".")[0]
                mal("세 걸음 뒤, $dm")
            }
            val h = Wichi.hapBang
            val gd = gidaeHeading
            // 2.107.0 (261126, 아이폰 점심 「오는 길」 시험 — 3분 반에 방향 알림 일곱 번) 두 번 이어서 어긋나야 알리고, 차례의 마지막 세 걸음 안에서는 알리지 않음
            if (gd != null && h >= 0 && geol >= 3 && geol % 2 == 1) bangEotgeum = if (abs(DoeEngine.chai(h, gd)) > 75) bangEotgeum + 1 else 0
            if (gd != null && h >= 0 && geol >= 3 && geol % 2 == 1 && bangEotgeum >= 2 && geol <= k.n - 3 &&
                System.currentTimeMillis() - bangMal > 8000) {
                bangEotgeum = 0
                bangMal = System.currentTimeMillis()
                // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 어느 쪽으로 돌아 서실지 시계 방향으로 덧붙임(되짚어 나가기와 같은 셈)
                val s = Jeomjido.sigyeBanghyang(h, gd)
                Girok.namgi("malgil_banghyang", mapOf("i" to si + 1, "geol" to geol, "sigye" to s))
                mal("방향이 다릅니다. 멈추십시오. 가실 쪽을 다시 잡아 주십시오. " + (if (s == 6) "뒤로 돌아서십시오." else "${s}시 방향으로 돌아 서십시오."))   // 2.95.0 (261121-A83, 이사장님 승인 2026-11-21 「1」, 아이폰 2.130.0과 같음)
            }
            if (geol >= k.n) {
                if (k.jong == "georeum_dochak") { kkeutnaegi(); return }
                daeum()
            } else if (geol.toDouble() > k.n * 1.5 + 3 && !ddo) {
                ddo = true
                Girok.namgi("malgil_neomchim", mapOf("i" to si + 1, "geol" to geol, "n" to k.n))
                mal("예상보다 많이 걸으셨습니다. 멈추고 확인하십시오.")
            }
        } else if (k.jong == "meomchum") {
            // 2.501.0 (261205) 네 걸음이면 넘기던 것을 — 방향을 50도 넘게 바꾸시면(두 걸음 뒤부터), 아니면 여덟 걸음에 넘어감. 「다음」이라고 하셔도 넘어감
            val h = Wichi.hapBang
            val mb = meomBang
            if (mb != null && h >= 0 && geol >= 2 && abs(DoeEngine.chai(h, mb)) > 50) {
                Girok.namgi("malgil_meomchum_neomeo", mapOf("i" to si + 1, "geol" to geol, "iyu" to "bang"))
                daeum()
            } else if (geol >= 8) {
                Girok.namgi("malgil_meomchum_neomeo", mapOf("i" to si + 1, "geol" to geol, "iyu" to "geol"))
                daeum()
            }
        }
    }

    /** 엘리베이터처럼 멈췄다가 다시 걷는 대목 — 1초마다 */
    private fun dolgi() {
        if (!geotneun || si < 0 || si >= S.size) return
        val k = S[si]
        val now = System.currentTimeMillis()
        if (k.jong == "elev") {
            val m = meomchumSijak
            if (!k.tan && m != null && now - m > 8000) { k.tan = true; geol = 0; elevGeolGijun = 0; Girok.namgi("malgil_elev_tam", mapOf("i" to si + 1)) }
            // 2.504.0 기압계 — 층이 2.5미터 넘게 바뀌면 탄 것, 높이가 5초 넘게 그대로이면 멈춘 것. 멈춘 뒤 두 걸음이면 내린 것
            val g0 = nopiGijun
            if (g0 != null && abs(nopi - g0) >= 2.5 && !cheungBakkwim) {
                cheungBakkwim = true
                if (!k.tan) { k.tan = true; Girok.namgi("malgil_elev_tam", mapOf("i" to si + 1, "kkadak" to "nopi")) }
                jinjeon = now
            }
            if (cheungBakkwim && now - nopiByeon >= 5000) {
                if (elevGeolGijun == 0) elevGeolGijun = geol + 1
                if (geol - (elevGeolGijun - 1) >= 2) {
                    Girok.namgi("malgil_elev_naerim", mapOf("i" to si + 1, "cheung" to ((nopi - (g0 ?: nopi)) / 3.0).toInt()))
                    elevNaerinTtae = System.currentTimeMillis()
                    daeum(); return
                }
            } else if (cheungBakkwim) elevGeolGijun = 0
            // 기압계가 없는 폰은 예전처럼(멈춘 뒤 두 걸음). 있으면 층이 바뀐 뒤에만 — 엘리베이터에 오르는 두 걸음에 넘어가지 않게
            if (!nopiDoem && k.tan && geol >= 2) { elevNaerinTtae = System.currentTimeMillis(); daeum(); return }
        }
        // 2.504.0 45초 넘게 나아감이 없으면 먼저 여쭘(한 단계에 세 번까지). 엘리베이터는 층이 멈추고 25초가 지나야
        val gidarim = if (k.jong == "elev") 25000L else 45000L
        val elevJunbi = k.jong != "elev" || (cheungBakkwim && now - nopiByeon >= gidarim) || (k.tan && !nopiDoem) ||
            (k.tan && !cheungBakkwim && now - jinjeon > 180000)
        if (!jariMutneun && !jungMureum && mureumSu < 3 && elevJunbi && now - jinjeon > gidarim) {
            mureumSu += 1; jungMureum = true; jinjeon = now
            Girok.namgi("malgil_mureum", mapOf("i" to si + 1, "geol" to geol, "beon" to mureumSu))
            MalHagi.malgilJariMutgi("${si + 1}단계, ${yoyak(si)} 중입니다. 지금 어디쯤이세요? 다음이라고 하시거나 계신 곳을 말씀해 주십시오. 그대로 가실 때는 계속이라고 하십시오.")
            main.postDelayed({ jungMureum = false }, 30000)
        }
    }

    /** 2.504.0 만보기가 센 걸음이 흔들림 셈보다 둘 넘게 많으면 그만큼 채움 */
    private fun pedoChaeum() {
        if (!geotneun || si < 0 || si >= S.size) return
        // 2.515.0 엘리베이터에서 내린 뒤 6초 안에 늦게 온 만보기 숫자 — 새 단계에 채우지 않음(아이폰과 같음, 261221)
        if (elevNaerinTtae > 0 && System.currentTimeMillis() - elevNaerinTtae < 6000) {
            val p0 = pedoJigeum - pedoGijun
            if (p0 > geol) { Girok.namgi("malgil_pedo_gijun_dasi", mapOf("i" to si + 1, "beorim" to p0 - geol)); pedoGijun = pedoJigeum - geol }
            return
        }
        val p = pedoJigeum - pedoGijun
        if (p <= geol + 1) return
        val si0 = si; val eop = p - geol
        var k = 0
        while (geotneun && si == si0 && geol < p && k < 80) { georeum(); k++ }
        Girok.namgi("malgil_pedo_chaeum", mapOf("i" to si0 + 1, "chaeum" to eop))
    }

    // MARK: 걸음 감지 — 가속도(웹·아이폰과 같은 셈, 곧바로). 안드로이드 값은 이미 초제곱 미터

    override fun onSensorChanged(e: SensorEvent) {
        if (e.sensor.type == Sensor.TYPE_STEP_COUNTER) {
            val v = e.values[0]
            if (pedoCheot < 0) pedoCheot = v
            pedoJigeum = (v - pedoCheot).toInt()
            pedoChaeum()
            return
        }
        if (e.sensor.type == Sensor.TYPE_PRESSURE) {
            val a = SensorManager.getAltitude(SensorManager.PRESSURE_STANDARD_ATMOSPHERE, e.values[0]).toDouble()
            val c0 = nopiCheot ?: a.also { nopiCheot = it }
            nopi = a - c0
            if (abs(nopi - nopiMaji) > 0.3) { nopiMaji = nopi; nopiByeon = System.currentTimeMillis() }
            return
        }
        val x = e.values[0].toDouble()
        val y = e.values[1].toDouble()
        val z = e.values[2].toDouble()
        val m = sqrt(x * x + y * y + z * z)
        val now = System.currentTimeMillis()
        sm = sm * 0.75 + m * 0.25
        base = base * 0.98 + m * 0.02
        if (!wi && sm > base + 1.1 && now - lastStep > 330) {
            wi = true; lastStep = now; georeum()
        } else if (wi && sm < base + 0.3) wi = false
        if (abs(sm - base) < 0.35) {
            if (meomchumSijak == null) meomchumSijak = now
        } else if (now - lastStep < 1500) meomchumSijak = null
    }

    override fun onAccuracyChanged(s: Sensor?, a: Int) {}

    private fun umjikKyeogi() {
        sm = 9.8; base = 9.8; wi = false; meomchumSijak = null
        val c = ctx
        val s = c?.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        smgr = s
        s?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)?.let { s.registerListener(this, it, 1_000_000 / 50, main) }
        pedoCheot = -1f; pedoJigeum = 0; pedoGijun = 0
        s?.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)?.let { s.registerListener(this, it, SensorManager.SENSOR_DELAY_NORMAL, main) }
        nopi = 0.0; nopiCheot = null; nopiMaji = 0.0; nopiByeon = System.currentTimeMillis()
        val ps = s?.getDefaultSensor(Sensor.TYPE_PRESSURE)
        nopiDoem = ps != null
        ps?.let { s.registerListener(this, it, 500_000, main) }
        main.removeCallbacks(sigye)
        dolgo = true
        main.postDelayed(sigye, 1000)
    }

    private fun umjikKkeugi() {
        smgr?.unregisterListener(this)
        smgr = null
        dolgo = false
        main.removeCallbacks(sigye)
    }

    private fun mal(t: String) {
        majimak = t
        Sori.mal(t)
    }
}

/** 말로 그린 길 화면 */
class MalgilHwamyeon : Hwamyeon("말로 적은 나만의 길") {
    private var sangtae = if (MalgilEngine.mok.isNotEmpty()) 1 else 0   // 0 받는 중, 1 받음
    private var cheot: View? = null
    private var chojeomHal = true
    private var pyeol = false
    private var batneun = false

    override fun chaeugi(t: GilnunActivity) {
        val e = MalgilEngine
        e.sijak(t)
        e.byeonhwa = { if (t.wiHwamyeon === this) { chojeomHal = true; t.dasiGeurigi() } }
        cheot = null
        if (!e.geotneun && e.yeolsoeItda && e.mok.isEmpty() && sangtae == 0 && !batneun) batgi(t)
        if (e.geotneun) {
            cheot = t.danchu("지금 단계 다시 듣기") { e.dasiDeutgi() }   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 단계마다 바뀌던 글자를 고정(아이폰과 같게)
            t.danchu("안내 그만 — ${e.jemok}") { e.geuman() }
        } else if (!e.yeolsoeItda) {
            cheot = t.geul("말로 적은 나만의 길은 나스 열쇠를 넣은 폰에서만 쓰실 수 있습니다. 음악·방송 탭의 길 위의 음악에서 열쇠를 한 번 넣어 주십시오.")
        } else if (sangtae == 0) {
            cheot = t.geul("말로 적은 나만의 길을 받는 중입니다.")
        } else if (e.mok.isEmpty()) {
            cheot = t.danchu("말로 적은 나만의 길을 받지 못했습니다 — 다시 받기") { sangtae = 0; batgi(t); t.dasiGeurigi() }
        } else {
            for (m in e.mok) {
                // 2.106.0 (261126) 어디서 어디로인지, 되돌아가는 길을 맨 위에(커서도 거기)
                val a = e.meonjeoOgi(m)
                val doraga = e.doraganeunGil()?.first?.id == m.id
                val v = t.danchu("${MalgilEngine.eodiseo(m, a)} 걷기 — ${if (a) m.ogiSu else m.gagiSu}단계" + (if (doraga) ", 되돌아가는 길" else "")) { e.sijak(t, m, a) }
                if (cheot == null) cheot = v
                if (m.ogiSu > 0) t.danchu("${MalgilEngine.eodiseo(m, !a)} 걷기 — ${if (!a) m.ogiSu else m.gagiSu}단계") { e.sijak(t, m, !a) }
            }
        }
        t.danchu(if (pyeol) "알아 두실 것 접기" else "알아 두실 것 펼치기") { pyeol = !pyeol; t.dasiGeurigi() }
        if (pyeol) t.geul("몸으로 익혀 말로 적어 둔 실내 길을 손대지 않고 따라 걷게 해 드립니다. 한 번 두드리시면 그 뒤로는 폰이 걸음을 세고 방향을 보며, 정해진 걸음에 닿으면 다음 안내를 스스로 말씀드립니다. 세 걸음 앞에서 다음 할 일을 미리 알려 드리고, 방향이 크게 틀어지면 멈추시라고 하며 몇 시 방향으로 돌아 서실지를, 예상보다 많이 걸으시면 확인하시라고 알려 드립니다. 엘리베이터는 기압계로 층이 바뀐 것을 알고, 멈춘 뒤 두 걸음을 걸으시면 내리신 것으로 봅니다(기압계가 없는 폰은 멈췄다가 다시 걸으시면). 걸음은 폰의 흔들림과 만보기로 함께 셉니다. 45초 넘게 안내가 나아가지 않으면 길눈이 먼저 지금 어디쯤이신지 여쭙습니다. 다음, 계신 곳, 또는 계속이라고 대답해 주십시오. 걷는 중에는 엘리베이터처럼 단계 이름만 말씀하셔도 그 단계로 맞춥니다. 말로 하기에서 다시라고 하시면 지금 안내를 다시, 그만이라고 하시면 멈춥니다. 길을 시작하면 길눈이 지금 어디 계신지 여쭙습니다. 사무실 문 앞, 엘리베이터 앞처럼 말씀하시면 그곳이 든 단계부터 안내하고, 처음이라고 하시면 처음부터 안내합니다. 걷다가 안내가 실제 자리와 어긋나면 지금 엘리베이터 앞이야처럼 말씀하십시오. 그 단계로 바로 맞춥니다. 다음이라고 하시면 다음 단계로, 이전 단계라고 하시면 앞 단계로 갑니다. 문처럼 걸음 수가 없는 대목은 방향을 바꾸시거나 여덟 걸음을 걸으시면 다음으로 넘어갑니다. 중간에 그만두신 길은 다음에 시작할 때 이어서 갈지 여쭙습니다. 폰을 몸에 지니고 평소처럼 걸으십시오.")   // 2.87.0 / 2.57.0 (261016-I41 / 261016-A45, 이사장님 승인 2026-10-16) 말로 그린 길 방향 안내
    }

    override fun boilttae(t: GilnunActivity) {
        if (!chojeomHal) return
        chojeomHal = false
        cheot?.let { t.chojeomOmgigi(it) }
    }

    private fun batgi(t: GilnunActivity) {
        batneun = true
        MalgilEngine.mokBatgi {
            batneun = false
            sangtae = 1
            chojeomHal = true
            if (t.wiHwamyeon === this) t.dasiGeurigi()
        }
    }
}
