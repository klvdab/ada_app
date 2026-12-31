// 안드로이드 길눈 — 지하철(묶음 b1, 아이폰 JihacheolEngine.swift·JihacheolView.swift 를 같은 잣대·같은 말로 옮김)
// 타는 역까지 걷기, 열차에 탄 것 알아채기, 지나는 역마다 알리기, 갈아타기, 내릴 역, 나갈 출구.
// 웹 길눈 tamseung.js 1.1(2026-09-18 이사장님 지시 "지하철을 타고 오는데 역 이름을 하나도 말해 주지 않더라")을 앱으로 옮긴 것.
// 지나는 역은 세 겹으로 헤아립니다.
//   ① 서울 실시간 열차 위치(yeok.php a=silsi) — 우리가 탄 열차를 잡아 역마다 알림
//   ② 폰 흔들림(가속도계)으로 섰다 떠나는 것을 세어 몇 번째 역인지 헤아림(통신이 끊겨도 됨)
//   ③ 역 사이 걸리는 시간으로 셈함
// 타는 역 출구에 닿은 뒤 열차가 움직이는데 걸음이 없으면 "탔다"고 보고 저절로 역 알림을 시작합니다(손을 쓰지 않게).
// 나스: yeok.php a=gakkaun(가까운 역), a=gil(역에서 역까지), a=chulgu(가까운 출구), a=silsi(실시간 열차 위치)
// 아이폰과 다른 점: 가속도 값은 안드로이드가 초제곱 미터로 주므로 중력(9.80665)으로 나누어 아이폰과 같은 잣대(흔들림 0.056)로 셈.
//   걸음은 Wichi.georeumSu 를 씀
package kr.or.ada.app.gilnun

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import android.view.View
import org.json.JSONArray
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

object JihacheolEngine : SensorEventListener {
    private val main = Handler(Looper.getMainLooper())
    private var ctx: Context? = null
    private var sm: SensorManager? = null
    private var gasokKyeojim = false

    private val chang = ArrayList<Double>()
    private var dallim = false
    private var seonTtae = 0L
    private var dallimSijak = 0L
    private var dallimGeoreum = 0
    /** 2.502.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 흔들린 때의 쪽 기록(때, 흔들린 밀리초, 그때 걸음 수) — 45초 안에서 모아 셈 */
    private val tabeumChang = ArrayList<Triple<Long, Long, Int>>()
    private var tabeumJeon = 0L
    private var yeolcha = ""
    /** 2.9.0 실시간이 내 열차를 마지막으로 확인해 준 때 — 90초가 지나면 다른 셈이 다시 맡음 */
    private var silsiHwagin = 0L
    private var silsiJal: Boolean
        get() = yeolcha.isNotEmpty() && System.currentTimeMillis() - silsiHwagin < 90000
        set(v) { if (!v) silsiHwagin = 0L }
    private var tamTtae = 0L
    private var huboJikyeo = HashMap<String, Int>()
    private var silsiMot = 0
    private var majimak = System.currentTimeMillis()
    private var hwanJa: List<Int> = emptyList()
    private var hoseon = ""
    /** 2.502.0 (261206, 이사장님 발안·승인) 타신 역에서 열린 문 — 열차가 가는 쪽을 12시로 3 또는 9, 모르면 null */
    private var tanSi: Int? = null
    private var kkeut = ""
    private var from = ""
    var dolgo = false
        private set
    private var tabeumGamsi = false
    /** 열다섯째 과제 역 감지(이사장님 12-31 17시 18분 「지하철역 감지 못하는건 여전하더만」, 두 폰 같음) — 갈아타려고 내리신 뒤 다음 열차에 타신 것을 알 때까지 역을 세지 않음
     *  (12-31 충무로에서 4호선을 기다리시는 동안 시간만으로 명동·회현을 넘겨, 회현역을 6분 일찍 말함) */
    private var galaTagi = false
    private var galaTtae = 0L
    private var galaYeojjum = false
    private var gotMalHan = -9
    /** 열여섯째 과제(이사장님 12-31 17시 24분·26분, 두 폰 같음) — 몇 역 지났는지 세는 것이 아니라 지금 어느 역인지를 찾음 */
    private val bogi = YeolchaBogi()
    private var tanI = -9          // 타신 역 번호와 때
    private var tanTtae = 0L
    private var dwiSu = 0          // 내 열차가 센 역보다 뒤에 있다고 이어서 온 번수
    private var silsiMureum = 0L
    /** 내리시거나 갈아타실 역이라고 말한 뒤 — 걸음 없이 열차가 다시 떠나면 못 내리신 것 */
    private var jinaYeok = ""
    private var jinaTtae = 0L
    private var jinaGeoreum = 0
    private var jinaHo = ""
    private var jinaBang = ""
    private var jinaYeolcha = ""
    private var dallimAp = 0L      // 지금 달리기 전에 서 있던 밀리초
    private var silsiMutneunJung = false
    private var sedae = 0
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 앱을 다시 켜서 이어 가는 중(탄 때를 모름) — 땅 위로 나온 것을 15초 걷기로만 봄 */
    private var ieoGamTamMoreum = false

    /** 2.32.0 세대 번호를 올림(탈것을 바로잡으실 때 — 늦게 돌아온 지하철 길 찾기를 버림) */
    fun sedaeOllim() { sedae += 1 }

    // 2.516.7 (261226-A151, 이사장님 승인 「그래」, 아이폰과 같음) 폰이 잡은 자리로 역 맞추기
    private val mt = YeokMatchum()
    /** 지금 센 역이 위치·실시간·말씀으로 확인된 것인가(거짓이면 짐작) */
    private var hwaginDoem = true
    /** 내리실 역까지 짐작으로만 센 상태 — 끝내지 않고 위치가 확인되기를 기다림 */
    var kkeutJjimjak = false
        private set
    private var silsiEopseumMal = false
    private fun choNow() = System.currentTimeMillis() / 1000.0
    private fun jinanCho() = (System.currentTimeMillis() - majimak) / 1000.0
    private fun gibonCho(g: JihaGil) = if (g.jina.isEmpty()) 130.0 else max(60.0, (g.bun * 60).toDouble() / g.jina.size)
    private fun jjimjakNeom(): Boolean {
        val g = gil ?: return false
        return g.i + 1 < g.jina.size && mt.neomgyeodo(g.i + 1, jinanCho(), gibonCho(g), choNow())
    }

    /** 서버가 역 자리를 주지 않을 때 — 가까운 역 자료로 한 역씩 따라가며 자리를 모음 */
    private fun jariJunbi() {
        val y = yj.jigeum ?: return
        val g = y.jiha ?: return
        if (g.jari != null) return
        val nm = g.from + ">" + g.jina.joinToString(",")
        val alm = HashMap<String, Pair<Double, Double>>()
        fun damgi(la: Double, lo: Double, ieo: () -> Unit) = gakkaunDeul(la, lo) { l ->
            for (r in l) if (!alm.containsKey(r.yeok)) alm[r.yeok] = r.lat to r.lon
            ieo()
        }
        val ipguItda = kotlin.math.abs(g.ipgu.lat) > 1
        val jari = ArrayList<Pair<Double, Double>?>()
        val cho = ArrayList<Double>()
        var jeon: Pair<Double, Double>? = null
        fun hana(k: Int) {
            if (k >= g.jina.size) {
                val gg = gil ?: return
                if (gg.jari != null || gg.from + ">" + gg.jina.joinToString(",") != nm) return
                val su = jari.count { it != null }
                Girok.namgi("jiha_jari", mapOf("su" to su, "jeon" to g.jina.size))
                if (su == 0) return
                yj.jihaNoki(gg.copy(jari = jari, cho = cho))
                mt.jari = jari; mt.cho = cho
                return
            }
            val n = ireum(g.jina[k])
            fun neoki() {
                val j = alm[n]
                val p = jeon
                cho.add(if (j != null && p != null && (jari.isEmpty() || jari.last() != null)) 60 * (1 + YeokMatchum.geori(p.first, p.second, j.first, j.second) / 900) else 0.0)
                jari.add(j)
                if (j != null) jeon = j
                hana(k + 1)
            }
            val p = jeon
            // 2.516.8 가까운 역은 여덟 곳까지만 와서 강 건너 압구정처럼 빠지는 역이 있음 — 이름으로 찾아 앞 역에서 가장 가까운 것
            fun ireumeuro() {
                val b = jeon
                if (alm[n] != null || b == null) { neoki(); return }
                Tongsin.json("yeok.php", mapOf("a" to "chatgi", "q" to n)) { o ->
                    val a = o?.optJSONArray("rows")
                    var best: Pair<Double, Double>? = null
                    var bd = 40000.0
                    if (a != null) for (i in 0 until a.length()) {
                        val r = a.optJSONObject(i) ?: continue
                        if (Jeomjido.gul(r, "nm") != n) continue
                        val la = Jeomjido.su(r, "lat") ?: continue
                        val lo = Jeomjido.su(r, "lon") ?: continue
                        val d = YeokMatchum.geori(b.first, b.second, la, lo)
                        if (d < bd) { bd = d; best = la to lo }
                    }
                    best?.let { alm[n] = it }
                    neoki()
                }
            }
            if (alm[n] == null && p != null) damgi(p.first, p.second) { ireumeuro() } else neoki()
        }
        val sijakHal = {
            damgi(y.mokjeok.lat, y.mokjeok.lon) {
                jeon = alm[ireum(g.from)] ?: if (ipguItda) g.ipgu.lat to g.ipgu.lon else null
                hana(0)
            }
        }
        if (ipguItda) damgi(g.ipgu.lat, g.ipgu.lon) { sijakHal() } else sijakHal()
    }

    /** 폰이 자리를 새로 잡을 때마다(땅속 와이파이·기지국 자리도) 가는 길의 역과 맞대어 봄 */
    fun wichiMatchugi(la: Double, lo: Double, oc: Double) {
        if (!dolgo) return
        val y = yj.jigeum ?: return
        val g = y.jiha ?: return
        if (y.danggye != Danggye.TANEUN_JUNG || g.kkeutnam) return
        val kkaji = hwanJa.firstOrNull { it > g.i } ?: (g.jina.size - 1)
        val k = mt.wichi(la, lo, oc, choNow(), g.i, kkaji) ?: return
        if (k == g.i) {
            mt.hwagin(k, choNow())
            if (!hwaginDoem) {
                Girok.namgi("jiha_wichi_matda", mapOf("i" to k))
                if (kkeutJjimjak || hwanJa.contains(k)) yeokRo(k, false) else hwaginDoem = true   // 내리실 역·갈아타실 역은 확인되면 또렷이 다시 알림
            }
            return
        }
        Girok.namgi("jiha_wichi_matchum", mapOf("jeon" to g.i, "i" to k, "oc" to oc.toInt()))
        yeokRo(k, k < g.i)
    }

    /** k 번째 역으로 맞추고 그 역을 알림(확인된 역) */
    private fun yeokRo(k: Int, dwiro: Boolean) {
        val g0 = gil ?: return
        if (k != g0.i + 1) {
            val g = g0.copy(i = k - 1)
            yj.jihaNoki(g)
            junbi(g)
        }
        hanYeok(hwakin = true, apMal = if (dwiro) "역을 바로잡습니다. 지금은 " else "")
    }

    private val yj get() = YeojeongEngine
    val gil: JihaGil? get() = yj.jigeum?.jiha

    /** 2.503.0 「교대역 부산1호선」 → "부산" (부산·대구·대전·광주 도시철도). 서울·수도권이면 null */
    fun jiyeok(ireum: String): String? {
        val k = ireum.indexOf("역 ")
        if (k < 0) return null
        val dwi = ireum.substring(k + 2)
        if (dwi.contains("동해선") || dwi.contains("김해")) return "부산"   // 부산 동해선·부산김해경전철
        return listOf("부산", "대구", "대전", "광주").firstOrNull { dwi.contains(it) }
    }

    fun ireum(n: String): String = if (n.endsWith("역")) n.dropLast(1) else n

    fun sijak(c: Context) {
        ctx = c.applicationContext
        sm = c.applicationContext.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        // 2.9.0 탈것이 섰다가 떠남으로도 역을 셈
        TalgeotGamji.seotdaTteonam = { t ->
            if (dolgo && !galaTagi && t >= 8 && t <= 120 && !silsiJal && jjimjakNeom()) hanYeok()   // 2.516.7 40초마다 넘기던 것 → 역 사이 걸리는 시간
        }
        // 2.9.0 기압으로 땅속에 내려가신 것을 알면 — 타는 역 근처면 역에 닿은 것으로
        TalgeotGamji.jihaJinip = {
            val y = yj.jigeum
            val g = y?.jiha
            if (y != null && g != null && y.danggye == Danggye.TANEUN_GOT_KKAJI && !g.ipguDochak) {
                val w = TalgeotGamji.jisangJari ?: Wichi.jigeum
                if (w == null || Wichi.geori(w.lat, w.lon, g.ipgu.lat, g.ipgu.lon) <= 300) {
                    Girok.namgi("jiha_ipgu_gido")
                    ipguDochak()
                }
            }
        }
    }

    /** 2.9.0 가장 가까운 역까지의 거리(미터) */
    fun gakkaunYeokGeori(lat: Double, lon: Double, kkeut: (Double?) -> Unit) {
        gakkaun(lat, lon) { y -> kkeut(y?.let { Wichi.geori(lat, lon, it.lat, it.lon) }) }
    }

    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 이용자가 지하철로 바로잡으심 — 짐작으로 시작한 안내가 아니므로 땅 위 구간(동호대교 등)에서 차로 되돌리지 않음(아이폰과 같음) */
    fun jadongPulgi() { jungganJadong = false }

    /** 2.9.0 이미 열차를 타고 가는 중에 시작 — 땅속으로 내려가기 전 땅 위 자리에서 가까운 역을 타는 역으로 */
    /** 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) jadong: 저절로 짐작해 시작했는가 — 이용자가 지하철이라고 하신 때(false)는 차로 저절로 되돌리지 않음(아이폰과 같음) */
    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 타신 역을 짐작할 믿을 만한 자리가 없어 여쭤야 함 — 이 말로 돌려줌 */
    const val TAN_YEOK_MUREUM = "?tanyeok"
    val TAN_YEOK_MAL: String
        get() = (if (TalgeotGamji.jiha) "땅속이라 위성이 닿지 않아 지금 자리를 확실히 알 수 없습니다." else "지금 자리를 확실히 알 수 없어 타실 역을 정하지 못했습니다.") +
            " 약수역에서 탈 거야처럼 타실 역을 말씀해 주십시오."
    /** 2.73.0 중간에 지하철 길을 찾는 중 */
    var chatneunJung = false
        private set

    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24) 「6호선 탔어」처럼 말씀하신 호선 — 타는 역을 고를 때 그 호선 역을 앞에 둠(10분 동안) */
    private var hoseonHint0: String? = null
    private var hoseonHintTtae = 0L
    var hoseonHint: String?
        get() = if (hoseonHintTtae > 0L && System.currentTimeMillis() - hoseonHintTtae < 600_000L) hoseonHint0 else null
        set(v) { hoseonHint0 = v; hoseonHintTtae = if (v == null) 0L else System.currentTimeMillis() }

    /** 2.73.0 (261024-A61) jadong — buteoYeok: 이용자가 말씀하신 타신 역(있으면 그 역에서) */
    fun jungganSijak(mok: Jangso, jadong: Boolean = true, buteoYeok: String? = null, kkeut: (Boolean, String) -> Unit) {
        // 2.73.0 (261024-A61) 땅속으로 내려가기 전 위성이 확실히 잡은 자리(1시간 안)만 타신 역을 짐작하는 데 씀 — 와이파이 짐작 자리로는 짐작하지 않고 여쭘
        val now = System.currentTimeMillis()
        val buteo = listOf(TalgeotGamji.jisangJari, TalgeotGamji.chaSijakJari, Wichi.jigeum)
            .firstOrNull { it != null && !it.jjimjak && now - it.ttae < 3_600_000L && it.ochae <= 65 }
        if (buteoYeok == null && buteo == null) {
            Girok.namgi("jiha_tanyeok_mureum", mapOf("jjimjak" to (Wichi.jigeum?.jjimjak ?: true)))
            kkeut(false, TAN_YEOK_MUREUM)
            return
        }
        val ho = hoseonHint
        chatneunJung = true
        val sd = sedae   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 찾는 사이 멈추거나 차로 바로잡으셨으면 버림
        gilChatgi(mok, buteo, buteoYeok, ho) { gg, k ->
            chatneunJung = false
            val y = yj.jigeum
            if (sd != sedae || y == null || (y.barojabeum && y.talgeot != Talgeot.JIHACHEOL)) {
                Girok.namgi("jiha_junggan_beorim")
                return@gilChatgi
            }
            if (gg == null) { kkeut(false, k); return@gilChatgi }
            val g = gg.copy(ipguDochak = true)
            AnnaeEngine.jihacheolGagi(mok, g, malEopsi = true)
            Girok.namgi("jiha_junggan", mapOf("from" to g.from, "to" to g.to))
            kkeut(true, "${g.from}역에서 타신 것으로 보고 ${g.to}역까지 역을 알려 드립니다.")
            tatda(jadong, buteoYeok == null)
            jungganJadong = jadong   // 2.32.0 (261009-A20) 이용자가 바로잡으신 지하철은 false — 땅 위 구간에서 차로 되돌리지 않음(아이폰과 같음)
        }
    }

    // MARK: 길 찾기

    private class Yeok(val yeok: String, val ireum: String, val lat: Double, val lon: Double)

    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24) 역 이름 바로잡기 — 「약수역」「6호선 약수」를 지하철 길 자료의 이름(약수)으로. 호선을 주시면 그 호선에 있는 역만 */
    fun yeokIreum(q0: String, hoseon: String? = null, kkeut: (String?) -> Unit) {
        var q = q0.replace(" ", "")
        Regex("^[0-9]{1,2}호선").find(q)?.let { q = q.removeRange(it.range) }
        for (k in listOf("지하철역", "전철역", "역")) if (q.endsWith(k) && q.length > k.length) { q = q.dropLast(k.length); break }
        if (q.isEmpty()) { kkeut(null); return }
        Tongsin.json("yeok.php", mapOf("a" to "chatgi", "q" to q)) { o ->
            val a = o?.optJSONArray("rows")
            if (a == null || a.length() == 0) { kkeut(null); return@json }
            val nms = ArrayList<String>()
            for (i in 0 until a.length()) {
                val r = a.optJSONObject(i) ?: continue
                if (hoseon != null && Jeomjido.gul(r, "hoseon") != hoseon) continue
                if (!r.has("nm") || r.isNull("nm")) continue
                nms.add(Jeomjido.gul(r, "nm"))
            }
            // 이름이 같거나 앞이 같은 역만(엉뚱한 역으로 맞추지 않게)
            kkeut(nms.firstOrNull { it == q } ?: nms.firstOrNull { it.startsWith(q) })
        }
    }

    /** 지금 자리에서 목적지까지 지하철 길 — (길, 못 찾은 까닭). 결과는 화면 줄에서
     *  2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 가까운 역 하나만 보고 실패하던 것을 바로잡음 — 가까운 역 여럿 가운데 지하철 길 자료에 있는 역을 차례로 대 보고,
     *  말씀하신 호선이 있으면 그 호선 역을 먼저, 타신 역을 말씀하셨으면(buteoYeok) 그 역에서
     *  (6호선 땅속에서 엉뚱하게 잡힌 자리 옆의 경춘선 신내역을 골라 「그 역 이름을 자료에서 찾지 못했습니다」로 하루 내내 역 안내를 못 하던 일) */
    fun gilChatgi(mok: Jangso, buteo: Jari? = null, buteoYeok: String? = null, hoseon: String? = null, kkeut: (JihaGil?, String) -> Unit) {
        if (buteoYeok != null) {
            val by = buteoYeok
            // 그 역의 자리(그 역까지 걷는 안내에 씀) — 못 받으면 0
            val ieo: (String?) -> Unit = { n ->
                if (n == null) kkeut(null, "$by${if (by.endsWith("역")) "" else "역"}을 지하철 역 자료에서 찾지 못했습니다.")
                else Chatgi.jangso(n + "역") { l ->
                    val f = l?.firstOrNull { it.ireum.contains(n) }
                    gilChatgi2(null, mok, listOf(Yeok(n, n + "역", f?.lat ?: 0.0, f?.lon ?: 0.0)), buteoYeok, hoseon, kkeut)
                }
            }
            yeokIreum(by, hoseon) { n0 ->
                if (n0 == null && hoseon != null) yeokIreum(by) { n -> ieo(n) } else ieo(n0)
            }
            return
        }
        val w0 = buteo ?: Wichi.jigeum
        // 2.73.0 (261024-A61) 와이파이로 짐작한 자리나 자리가 없을 때(땅속)는 타실 역을 정하지 않음 — 여쭘
        //   땅 위에서 10분 안에 위성이 확실히 잡은 자리가 있으면 그것을 씀(집 안 와이파이 자리로 묻지 않게, 아이폰과 같음)
        val mm = Wichi.majimakMideum
        val w = if ((w0 == null || w0.jjimjak) && !TalgeotGamji.jiha && mm != null && System.currentTimeMillis() - mm.ttae < 600_000L) mm else w0
        if (w == null || w.jjimjak) {
            Girok.namgi("jiha_tanyeok_mureum", mapOf("gil" to true))
            kkeut(null, TAN_YEOK_MUREUM)
            return
        }
        gakkaunDeul(w.lat, w.lon) { l ->
            var fromDeul = l
            if (hoseon != null) {
                val ap = fromDeul.filter { it.ireum.contains(hoseon) }
                fromDeul = ap + fromDeul.filter { !it.ireum.contains(hoseon) }
            }
            gilChatgi2(w, mok, fromDeul, null, hoseon, kkeut)
        }
    }

    private fun gilChatgi2(w: Jari?, mok: Jangso, fromDeul: List<Yeok>, buteoYeok: String?, hoseon: String?, kkeut: (JihaGil?, String) -> Unit) {
        gakkaunDeul(mok.lat, mok.lon) { tl ->
            val toDeul = tl.take(3)
            if (fromDeul.isEmpty() || toDeul.isEmpty()) { kkeut(null, "가까운 역을 받지 못했습니다. 통신이 끊겼을 수 있습니다."); return@gakkaunDeul }
            val ssang = ArrayList<Pair<Yeok, Yeok>>()
            for (f in fromDeul.take(5)) for (t in toDeul) if (f.yeok != t.yeok) ssang.add(f to t)
            var bon = 0
            fun machim(o: org.json.JSONObject?, fr: Yeok, to: Yeok) {
                Girok.namgi("jiha_gil_chatgi", mapOf("from" to fr.yeok, "to" to to.yeok, "ok" to (o != null), "bon" to bon,
                    "hubo" to fromDeul.take(5).joinToString(",") { it.yeok }, "son" to (buteoYeok != null), "ho" to (hoseon ?: "")))
                if (o == null) {
                    if (fromDeul.size == 1 && toDeul.any { it.yeok == fromDeul[0].yeok }) {
                        kkeut(null, "타실 역과 내리실 역이 같은 ${fromDeul[0].yeok}역입니다. 걸어가시는 편이 낫습니다.")
                    } else {
                        kkeut(null, "${fromDeul[0].yeok}역에서 ${toDeul[0].yeok}역까지 가는 길을 찾지 못했습니다.")
                    }
                    return
                }
                gilMandeulgi(o, if (buteoYeok == null) w else null, mok, fr, to, kkeut)
            }
            fun dae(k: Int) {
                if (k >= ssang.size) { machim(null, fromDeul[0], toDeul[0]); return }
                val (f, t) = ssang[k]
                bon += 1
                // 2.503.0 (261208, 아이폰과 같음) 지방 도시철도 — 역 이름 뒤 노선으로 지역을 알려 줌
                val q = HashMap(mapOf("a" to "gil", "from" to f.yeok, "to" to t.yeok))
                (jiyeok(f.ireum) ?: jiyeok(t.ireum))?.let { q["jiyeok"] = it }
                Tongsin.json("yeok.php", q) { o ->
                    if (o != null && o.optBoolean("ok", false)) machim(o, f, t) else dae(k + 1)
                }
            }
            dae(0)
        }
    }

    private fun gilMandeulgi(o: org.json.JSONObject, w: Jari?, mok: Jangso, fr: Yeok, to: Yeok, kkeut: (JihaGil?, String) -> Unit) {
        val jina = strList(o.optJSONArray("jina"))
        val gugan = ArrayList<JihaGugan>()
        val ga = o.optJSONArray("gugan")
        if (ga != null) for (i in 0 until ga.length()) {
            val k = ga.optJSONObject(i) ?: continue
            gugan.add(JihaGugan(Jeomjido.gul(k, "hoseon"), Jeomjido.gul(k, "bangmyeon"), strList(k.optJSONArray("jina"))))
        }
        if (jina.isEmpty()) { kkeut(null, "지나는 역을 받지 못했습니다."); return }
        val bun = (Jeomjido.su(o, "bun") ?: (jina.size * 2).toDouble()).toInt()
        val mal = Jeomjido.gul(o, "mal")
        // 들어갈 출구(지금 자리에서 가장 가까운 출구), 나갈 출구(목적지에서 가장 가까운 출구) — 타신 역을 말씀하셨으면 그 역 이름으로
        val naegi: (Jangso) -> Unit = { ipgu ->
            chulgu(mok.lat, mok.lon) { c2 ->
                val naeril = c2?.ireum ?: ""
                kkeut(JihaGil(fr.yeok, to.yeok, mal, bun, jina, gugan, ipgu,
                    if (naeril.contains(to.yeok)) naeril else "", false, -1, false, jariIlgi(o.optJSONArray("jari"), jina.size), choIlgi(o.optJSONArray("cho"), jina.size)), "")
            }
        }
        val gibon = Jangso(fr.ireum, "", fr.lat, fr.lon)
        if (w == null) { naegi(gibon); return }
        chulgu(w.lat, w.lon) { c -> naegi(if (c != null && c.ireum.contains(fr.yeok)) c else gibon) }
    }

    /** 2.73.0 가까운 역 여럿(가까운 차례) */
    private fun gakkaunDeul(lat: Double, lon: Double, kkeut: (List<Yeok>) -> Unit) {
        Tongsin.json("yeok.php", mapOf("a" to "gakkaun", "lat" to Chatgi.f6(lat), "lon" to Chatgi.f6(lon))) { o ->
            val a = o?.optJSONArray("rows")
            val l = ArrayList<Yeok>()
            if (a != null) for (i in 0 until a.length()) {
                val r = a.optJSONObject(i) ?: continue
                val la = Jeomjido.su(r, "lat") ?: continue
                val lo = Jeomjido.su(r, "lon") ?: continue
                l.add(Yeok(Jeomjido.gul(r, "yeok"), Jeomjido.gul(r, "ireum"), la, lo))
            }
            kkeut(l)
        }
    }

    private fun jariIlgi(a: JSONArray?, n: Int): List<Pair<Double, Double>?>? {
        if (a == null || a.length() != n) return null
        val r = (0 until n).map { k -> a.optJSONArray(k)?.let { if (it.length() >= 2) it.optDouble(0) to it.optDouble(1) else null } }
        return if (r.all { it != null && !it.first.isNaN() && !it.second.isNaN() }) r else null
    }
    private fun choIlgi(a: JSONArray?, n: Int): List<Double>? {
        if (a == null || a.length() != n) return null
        val r = (0 until n).map { a.optDouble(it) }
        return if (r.none { it.isNaN() }) r else null
    }

    private fun strList(a: JSONArray?): List<String> =
        if (a == null) emptyList() else (0 until a.length()).map { a.optString(it, "") }

    private fun gakkaun(lat: Double, lon: Double, kkeut: (Yeok?) -> Unit) {
        Tongsin.json("yeok.php", mapOf("a" to "gakkaun", "lat" to Chatgi.f6(lat), "lon" to Chatgi.f6(lon))) { o ->
            val r = o?.optJSONArray("rows")?.optJSONObject(0)
            val la = r?.let { Jeomjido.su(it, "lat") }
            val lo = r?.let { Jeomjido.su(it, "lon") }
            if (r == null || la == null || lo == null) { kkeut(null); return@json }
            kkeut(Yeok(Jeomjido.gul(r, "yeok"), Jeomjido.gul(r, "ireum"), la, lo))
        }
    }

    private fun chulgu(lat: Double, lon: Double, kkeut: (Jangso?) -> Unit) {
        Tongsin.json("yeok.php", mapOf("a" to "chulgu", "lat" to Chatgi.f6(lat), "lon" to Chatgi.f6(lon))) { o ->
            val r = o?.optJSONArray("rows")?.optJSONObject(0)
            val la = r?.let { Jeomjido.su(it, "lat") }
            val lo = r?.let { Jeomjido.su(it, "lon") }
            if (r == null || la == null || lo == null) { kkeut(null); return@json }
            kkeut(Jangso(Jeomjido.gul(r, "ireum"), "", la, lo))
        }
    }

    // MARK: 타기와 역 알림

    /** 타는 역 출구에 닿음 — 이제 열차가 움직이면 저절로 역 알림을 시작 */
    /** 2.62.0 (261017-A50, 이사장님 승인 2026-10-17) 다음 열차가 몇 분 뒤에 오는지 — 웹 길눈 jicheol.html(빌드 260926-11)에서 옮김(아이폰 2.92.0과 같음).
     *  타는 역의 실시간 도착(yeok.php a=dochak, 서울 열린데이터)에서 내 호선·방면 열차 가운데 가장 먼저 오는 것 */
    /** 2.503.0 열차 시간표로 다음 열차 — 실시간이 아님을 함께 말씀드림(인천 2호선처럼 서울 실시간에 없는 역도 여기로) */
    fun siganMal(gg: JihaGugan, yeok: String, kkeut: (String?) -> Unit) {
        val ho = gg.hoseon.replace(" ", "")
        val dn = gg.jina.firstOrNull()?.let { ireum(it) } ?: ""
        Tongsin.json("sigan.php", mapOf("a" to "daeum", "ho" to ho, "yeok" to yeok, "daeum" to dn, "bangmyeon" to gg.bangmyeon)) { o ->
            val m = o?.optString("mal", "") ?: ""
            if (o == null || !o.optBoolean("ok", false) || m.isEmpty()) { kkeut(null); return@json }
            Girok.namgi("jiha_sigan", mapOf("ho" to ho, "yeok" to yeok))
            val bang = if (gg.bangmyeon.isEmpty()) "" else " ${gg.bangmyeon} 방면"
            kkeut("${gg.hoseon}$bang 열차는 $m")
        }
    }

    fun daeumYeolchaMal(g: JihaGil, kkeut: (String?) -> Unit) {
        val gg = g.gugan.firstOrNull() ?: run { kkeut(null); return }
        val yeok = if (g.from.endsWith("역")) g.from.dropLast(1) else g.from
        // 2.503.0 (261208 대클, 이사장님 승인 「1」 14시 32분, 아이폰과 같음) 서울 밖(부산·대구·광주·대전·인천)은 실시간 도착 정보가 없어 열차 시간표로 — 나스 sigan.php
        val hoJ = gg.hoseon.replace(" ", "")
        if (hoJ == "인천선" || Regex("^(부산|대구|광주|대전|인천)[1-4]호선$").matches(hoJ)) { siganMal(gg, yeok, kkeut); return }
        Tongsin.json("yeok.php", mapOf("a" to "dochak", "yeok" to yeok)) { o ->
            val rows = o?.optJSONArray("rows")
            if (rows == null || rows.length() == 0) { siganMal(gg, yeok, kkeut); return@json }
            val ho = gg.hoseon.replace(" ", "")
            val bang = gg.bangmyeon.replace("방면", "").replace("행", "").trim()
            var best: org.json.JSONObject? = null; var bestCho = 0.0
            for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val rh = r.optString("hoseon").replace(" ", "")
                if (ho.isNotEmpty() && rh.isNotEmpty() && rh != ho) continue
                val rb = r.optString("bangmyeon")
                if (bang.isNotEmpty() && !rb.contains(bang)) continue
                val cho = r.optDouble("cho", 9999.0)
                if (best == null || cho < bestCho) { best = r; bestCho = cho }
            }
            val b = best ?: run { kkeut(null); return@json }
            val rb = b.optString("bangmyeon")
            val haeng = rb.split(" - ").firstOrNull() ?: rb
            val ml = b.optString("mal")
            val sigan = when {
                ml.contains("전역") -> "전 역을 떠났습니다"
                ml.contains("진입") || ml.contains("도착") -> "곧 들어옵니다"
                bestCho < 9999 -> { val bun = bestCho.toInt() / 60; val c = bestCho.toInt() % 60; (if (bun > 0) "${bun}분" else "") + (if (c > 0) " ${c}초" else "") + " 뒤에 옵니다" }
                else -> ml
            }
            kkeut("다음 $ho $haeng 열차는 ${sigan.trim()}.")
        }
    }

    fun ipguDochak() {
        val g0 = gil ?: return
        val g = g0.copy(ipguDochak = true)
        yj.jihaNoki(g)
        tabeumGamsi = true
        heundeullimSijak()
        jariJunbi()
        val gg = g.gugan.firstOrNull()
        val bang = if ((gg?.bangmyeon ?: "").isEmpty()) "" else " ${gg?.bangmyeon} 방면"
        Sori.mal("${g.ipgu.ireum}입니다. 들어가셔서 ${gg?.hoseon ?: ""}$bang 열차를 타십시오. 열차가 움직이면 저절로 역 알림을 시작합니다.")
        daeumYeolchaMal(g) { m -> if (m != null) Sori.mal(m) }   // 2.62.0 다음 열차가 몇 분 뒤에 오는지 이어서
        Girok.namgi("jiha_ipgu")
    }

    /** 열차에 탔습니다 — 누르셔도 되고, 저절로도 됨 */
    /** 2.31.0 역 입구를 거치지 않고 "이미 타고 가는 중"으로 짐작해 시작한 역 알림인가(아이폰과 같음) */
    var jungganJadong = false
        private set(v) {
            field = v
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 여정 기록에도 담아 앱을 다시 켜도 이어 감
            if ((yj.jigeum?.jungganJadong ?: false) != v) yj.jungganJadongNoki(v)
        }

    /** 갈아탄 열차에 타심 — 처음 역으로 되돌리지 않고 갈아탄 역에서 이어 셈 */
    private fun galaTatda(jadong: Boolean) {
        val g = gil ?: return
        galaTagi = false
        tabeumGamsi = false
        tabeumChang.clear()
        majimak = System.currentTimeMillis() - (if (jadong) 30000 else 0)
        jinaJiugi()
        tanI = g.i; tanTtae = majimak
        mt.hwagin(g.i, majimak / 1000.0)
        hwaginDoem = true
        Girok.namgi("jiha_gala_tam", mapOf("jadong" to jadong, "i" to g.i))
        val da = if (g.i + 1 < g.jina.size) " 다음은 ${ireum(g.jina[g.i + 1])}역입니다." else ""
        Sori.mal((if (jadong) "열차가 움직이는 것 같습니다. " else "") + "${hoseon}에 타신 것으로 알겠습니다.$da ${g.to}역까지 ${g.jina.size - 1 - g.i} 정거장 남았습니다.")
        silsi()
    }

    fun tatda(jadong: Boolean, tanYeokMal: Boolean = false) {
        if (dolgo && galaTagi) { galaTatda(jadong); return }
        jungganJadong = false
        ieoGamTamMoreum = false
        val g0 = gil ?: return
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 이용자가 「지하철 탔어」라 하시거나 「열차에 탔습니다」를 누르신 때는
        //   바로잡기와 같게 — 늦게 돌아온 길 찾기를 버리고 콜 차 못 박기(3시간)를 풂(아이폰과 같음)
        if (!jadong) {
            sedaeOllim()
            ChaBureugi.kolPulgi("barojapgi")
        }
        val g = g0.copy(i = -1, kkeutnam = false, ipguDochak = true)
        yj.jihaNoki(g)
        yj.talgeotJeonghagi(Talgeot.JIHACHEOL, true)
        yj.danggyeBakkugi(Danggye.TANEUN_JUNG)
        junbi(g)
        majimak = System.currentTimeMillis()
        tamTtae = majimak
        jinaJiugi()
        tanI = -1; tanTtae = majimak - (if (jadong) 30000 else 0)
        silsiEopseumMal = false
        val apmal = if (jadong) "열차가 움직이는 것 같습니다. " else ""
        val dwimal = if (jadong) " 지하철이 아니면 택시야라고 말씀해 주십시오." else ""   // 2.31.0 단정하지 않고 바로잡는 말을 함께
        // 2.73.0 (261024-A61, 아이폰 2.105.0과 같음) 타신 역을 짐작했으면 그 역을 밝히고 바로잡는 말을 알려 드림
        val tanMal = if (tanYeokMal) "${g.from}역에서 타신 것으로 압니다. 다르면 약수역에서 탔어처럼 말씀해 주십시오. " else ""
        Sori.mal(apmal + tanMal + "역 알림을 시작합니다. 내리실 역은 ${g.to}역, ${g.jina.size} 정거장 뒤입니다." + (if (g.bun > 0) " 약 ${g.bun}분 걸립니다." else "") + " 지나는 역마다 알려 드립니다." + dwimal)
        Girok.namgi("jiha_tam", mapOf("jadong" to jadong))
        dolligi()
    }

    /** 앱을 껐다 켰을 때 타고 가던 중이면 이어 감 */
    fun ieoGagi() {
        val y = yj.jigeum ?: return
        val g = y.jiha ?: return
        if (y.danggye == Danggye.TANEUN_JUNG && !g.kkeutnam) {
            junbi(g)
            majimak = System.currentTimeMillis()
            dolligi()
            // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 짐작으로 시작한 안내였는지 되살리고, 탄 때를 모르니 땅 위로 나온 것은 15초 걷기로만 봄
            jungganJadong = y.jungganJadong
            ieoGamTamMoreum = true
        } else if (y.danggye == Danggye.TANEUN_GOT_KKAJI && g.ipguDochak) {
            tabeumGamsi = true
            heundeullimSijak()
        }
    }

    fun meomchugi() {
        jungganJadong = false
        ieoGamTamMoreum = false
        dolgo = false
        tabeumGamsi = false
        jinaJiugi()
        sedae += 1
        main.removeCallbacks(poller)
        main.removeCallbacks(ticker)
        gasokKkeugi()
        MunHwagin.dochak()   // 2.502.0 내릴 때 기록은 25초 뒤 마침
    }

    private fun junbi(g: JihaGil) {
        val hj = ArrayList<Int>()
        var nu = -1
        if (g.gugan.size > 1) {
            for (gi in 0 until g.gugan.size - 1) {
                nu += g.gugan[gi].jina.size
                hj.add(nu)
            }
        }
        hwanJa = hj
        // 이미 지난 역 뒤의 구간으로 호선을 맞춤
        var gu = 0
        for ((k, h) in hwanJa.withIndex()) if (g.i >= h) gu = k + 1
        hoseon = if (gu in g.gugan.indices) g.gugan[gu].hoseon else (g.gugan.firstOrNull()?.hoseon ?: "")
        kkeut = if (gu in g.gugan.indices) g.gugan[gu].bangmyeon else ""
        from = if (g.i >= 0 && g.i < g.jina.size) ireum(g.jina[g.i]) else g.from
        tanSi = if (g.i < 0) MunBanghyang.si(hoseon, from) else null   // 2.502.0 가는 중에 이어 맡은 때는 타신 문을 모름
        yeolcha = ""
        silsiJal = false
        silsiMot = 0
        huboJikyeo = HashMap()
        bogi.biugi(); tanI = -9; dwiSu = 0
        mt.saero(g.jari ?: emptyList(), g.cho ?: emptyList(), -1, choNow())
        hwaginDoem = g.i < 0
        kkeutJjimjak = false
        galaTagi = false
        gotMalHan = -9
    }

    private val poller: Runnable = object : Runnable {
        override fun run() { if (!dolgo) return; silsi(); main.postDelayed(this, 20000) }
    }
    private val ticker: Runnable = object : Runnable {
        override fun run() { if (!dolgo) return; sigan(); main.postDelayed(this, 5000) }
    }

    private fun dolligi() {
        dolgo = true
        jariJunbi()
        tabeumGamsi = false
        heundeullimSijak()
        main.removeCallbacks(poller)
        main.removeCallbacks(ticker)
        main.post(poller)
        main.postDelayed(ticker, 5000)
    }

    /** 한 역 지났을 때 */
    private fun hanYeok(malHam: Boolean = true, hwakin: Boolean = false, apMal: String = "") {   // 2.516.7 짐작이면 「쯤」, 짐작만으로는 내리시라고 하지 않음
        if (!dolgo) return
        val g0 = gil ?: return
        if (g0.kkeutnam || g0.jina.isEmpty()) return
        if (!hwakin && g0.i >= g0.jina.size - 1) return
        if (galaTagi) { if (!hwakin) return; galaTagi = false; tabeumGamsi = false }   // 타신 것을 모르면 짐작으로 넘기지 않음. 다음 역이 위치로 확인되면 타신 것
        hwaginDoem = hwakin
        kkeutJjimjak = false
        val ida = if (hwakin) "역입니다." else "역쯤입니다."
        val i = min(g0.i + 1, g0.jina.size - 1)
        var kkeutnam = false
        majimak = System.currentTimeMillis()
        val ji = ireum(g0.jina[i])
        val nam = g0.jina.size - 1 - i
        var mal: String
        val hj = hwanJa.indexOf(i)
        val hj2 = hwanJa.indexOf(i + 1)
        if (hj >= 0 && nam > 0 && hj + 1 < g0.gugan.size) {
            val dg = g0.gugan[hj + 1]
            hoseon = dg.hoseon
            kkeut = dg.bangmyeon
            from = ji
            tanSi = MunBanghyang.si(dg.hoseon, ji)   // 2.502.0 갈아타신 역에서 탈 문
            MunHwagin.dochak()
            jinaSijak(ji, g0.gugan[hj].hoseon, g0.gugan[hj].bangmyeon)
            bogi.biugi(); huboJikyeo = HashMap(); tanI = -9; dwiSu = 0
            yeolcha = ""
            silsiJal = false
            majimak = System.currentTimeMillis()
            galaTagi = true; galaTtae = majimak; galaYeojjum = false   // 갈아탄 열차에 타실 때까지 세지 않음
            tabeumGamsi = true; tabeumChang.clear(); tabeumJeon = 0L
            val bang = if (dg.bangmyeon.isEmpty()) "으로" else " ${dg.bangmyeon} 방면으로"
            mal = "${ji}$ida " + (if (hwakin) "" else "위치로 확인하지 못했으니 차 안 방송을 함께 들어 주십시오. ") + "여기서 내리셔서 ${dg.hoseon}$bang 갈아타십시오. 갈아탄 뒤에도 지나는 역을 이어서 알려 드립니다. 내리실 역까지 $nam 정거장 남았습니다."
        } else if (hj2 >= 0 && nam > 1 && hj2 + 1 < g0.gugan.size) {
            val dn = ireum(g0.jina[i + 1])
            mal = "${ji}$ida 다음 ${dn}역에서 내려 ${g0.gugan[hj2 + 1].hoseon}으로 갈아타십니다. 내리실 준비를 하십시오." + MunBanghyang.mal(dn, hoseon, tanSi)
            if (malHam) Jindong.naerimJeon()   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람 — 갈아타려고 내리는 역도
            MunHwagin.sijakHagi(ctx, dn, MunBanghyang.si(hoseon, dn))
            Ppareun.malhagi(hoseon, dn, ji)
        } else if (nam <= 0 && !hwakin) {
            kkeutJjimjak = true
            mal = "내리실 ${ji}역에 거의 오신 것 같습니다. 위치로 확인하지 못했으니 차 안 방송을 듣고 내려 주십시오."
        } else if (nam <= 0) {
            kkeutnam = true
            mal = "${ji}$ida 내리십시오."
            MunBanghyang.si(hoseon, ji)?.let { mal += " 열차가 가는 쪽을 12시로 보면 ${it}시 쪽 문입니다." }
            MunHwagin.dochak()
            if (g0.naeril.isNotEmpty()) mal += " 내리셔서 ${g0.naeril}로 나가시면 목적지가 가장 가깝습니다."
            mal += " 밖으로 나오시면 남은 길을 걸어서 안내합니다."
        } else if (nam == 1) {
            val dn = ireum(g0.jina[i + 1])
            mal = "${ji}$ida 다음 역에서 내리십니다. 내리실 준비를 하십시오." + MunBanghyang.mal(dn, hoseon, tanSi)
            if (malHam) Jindong.naerimJeon()   // 2.504.0 (261217, 이사장님 발안·승인 「이번」) 내리기 한 정거장 전 알람
            MunHwagin.sijakHagi(ctx, dn, MunBanghyang.si(hoseon, dn))
            Ppareun.malhagi(hoseon, dn, ji)
        } else if (nam == 2) {
            mal = "${ji}$ida 두 역 뒤에 내리십니다."
        } else {
            mal = "${ji}$ida 다음은 ${ireum(g0.jina[i + 1])}역입니다."
        }
        yj.jihaNoki(g0.copy(i = i, kkeutnam = kkeutnam))
        if (hwakin) mt.hwagin(i, choNow())
        if (malHam) Sori.mal(apMal + mal)
        Girok.namgi("jiha_yeok", mapOf("i" to i, "nam" to nam, "hw" to hwakin))
        if (kkeutnam) {
            dolgo = false
            main.removeCallbacks(poller)
            main.removeCallbacks(ticker)
            // 못 내리시고 지나가시는 것을 4분 동안 살핌
            jinaSijak(ji, hoseon, kkeut)
            val t0 = jinaTtae
            main.postDelayed({ if (!dolgo && jinaTtae == t0) { jinaJiugi(); gasokKkeugi() } }, 240000)
        }
    }

    private fun jinaSijak(yeok: String, ho: String, bang: String) {
        jinaYeok = yeok; jinaHo = ho; jinaBang = bang; jinaYeolcha = yeolcha
        jinaTtae = System.currentTimeMillis(); jinaGeoreum = Wichi.georeumSu
    }
    private fun jinaJiugi() { jinaYeok = "" }

    /** 못 내리시고 지나가심 — 타고 계신 열차가 지금 어느 역인지 찾아 거기서 길을 다시 짬 */
    private fun jinachim() {
        val yk = jinaYeok
        jinaJiugi()
        Girok.namgi("jiha_jinachim", mapOf("yeok" to yk, "yeolcha" to jinaYeolcha))
        Sori.mal("열차가 다시 움직이는 것 같습니다. ${yk}역에서 내리지 못하셨으면 다음 역에서 내려 주십시오." + (if (jinaYeolcha.isEmpty()) " 다음 역 이름을 여기는 약수역이야처럼 말씀해 주시면 거기서 다시 안내합니다." else " 다음 역을 알아보겠습니다."))
        if (jinaYeolcha.isNotEmpty()) jinaBoda(yk, jinaHo, jinaBang, jinaYeolcha, sedae, 0)
    }

    private fun jinaBoda(yk: String, ho: String, bang: String, id: String, sd: Int, bon: Int) {
        if (sd != sedae || bon > 24) return
        Tongsin.json("yeok.php", mapOf("a" to "silsi", "hoseon" to ho)) { o ->
            val a = o?.optJSONArray("rows")
            var y = ""
            if (a != null) for (n in 0 until a.length()) a.optJSONObject(n)?.let { if (Jeomjido.gul(it, "yeolcha") == id) y = ireum(Jeomjido.gul(it, "yeok")) }
            main.post {
                if (sd != sedae || yj.jigeum?.danggye != Danggye.TANEUN_JUNG) return@post
                if (y.isEmpty() || y == yk) main.postDelayed({ jinaBoda(yk, ho, bang, id, sd, bon + 1) }, 10000)
                else jinaGil(yk, y, ho, bang)
            }
        }
    }

    private fun jinaGil(yk: String, y: String, ho: String, bang: String) {
        val m = yj.jigeum?.mokjeok ?: return
        val sd = sedae
        gilChatgi(Jangso(m.ireum, m.juso, m.lat, m.lon), buteoYeok = y, hoseon = ho.ifEmpty { null }) { gg, _ ->
            main.post {
                if (sd != sedae || yj.jigeum?.danggye != Danggye.TANEUN_JUNG) return@post
                val ap = "지금 ${y}역입니다. ${yk}역을 지나셨습니다. "
                val a = gg?.gugan?.firstOrNull()
                if (gg == null || a == null || gg.jina.isEmpty()) { Sori.mal(ap + "내리셔서 건너편 열차로 되돌아가십시오."); return@post }
                val g2 = gg.copy(ipguDochak = true, i = -1, kkeutnam = false)
                yj.jihaNoki(g2)
                junbi(g2)
                majimak = System.currentTimeMillis()
                dolligi()
                val geudaero = a.hoseon == ho && a.bangmyeon == bang
                if (!geudaero) { galaTagi = true; galaTtae = majimak; galaYeojjum = false; tabeumGamsi = true; tabeumChang.clear(); tabeumJeon = 0L; jinaGeoreum = Wichi.georeumSu }
                Girok.namgi("jiha_jina_gil", mapOf("yeok" to y, "to" to g2.to, "su" to g2.jina.size))
                Sori.mal(ap + when {
                    geudaero -> "지금 타신 열차 그대로 가시면 됩니다. "
                    a.hoseon == ho -> "여기나 다음 역에서 내리셔서 건너편 ${a.bangmyeon} 방면 열차를 타십시오. "
                    else -> "여기서 내리셔서 ${a.hoseon} ${a.bangmyeon} 방면으로 갈아타십시오. "
                } + "내리실 역은 ${g2.to}역입니다.")
            }
        }
    }

    /** 2.73.0 (261024-A61, 이사장님 지시 2026-10-24, 아이폰 2.105.0과 같음) 「여기는 ○○역이야」 — 가는 길 위의 역이면 그 역으로 맞춤. 맞췄으면 알려 드릴 말, 길 위에 없으면 null */
    fun yeokMatchugi(ireum0: String): String? {
        val y = yj.jigeum ?: return null
        if (y.danggye != Danggye.TANEUN_JUNG) return null
        val g0 = y.jiha ?: return null
        // 2.516.7 도착이라고 말한 뒤에도 바로잡을 수 있게(아이폰과 같음)
        val deul = listOf(ireum(g0.from)) + g0.jina.map { ireum(it) }
        val kk = YeokMatchum.malSok(ireum(ireum0), deul) ?: return null
        val n = deul[kk]
        val idx = kk - 1
        var g = g0.copy(i = idx, kkeutnam = false)
        yj.jihaNoki(g)
        junbi(g)
        majimak = System.currentTimeMillis()
        mt.hwagin(idx - 1, choNow())   // 다음 역 방송을 듣고 말씀하셨을 수 있어 한 역 앞까지는 위치로 되돌릴 수 있게
        hwaginDoem = true
        if (!dolgo) dolligi()
        Girok.namgi("jiha_yeok_matchum", mapOf("yeok" to n, "i" to idx))
        val nam = g.jina.size - 1 - idx
        if (nam <= 0) {
            g = g.copy(kkeutnam = true)
            yj.jihaNoki(g)
            return "${n}역으로 맞췄습니다. 내리실 역입니다. 내리십시오."
        }
        return "${n}역으로 맞췄습니다. ${g.to}역까지 $nam 정거장 남았습니다." + " 다음은 ${ireum(g.jina[idx + 1])}역입니다."
    }

    /** 지금 몇 정거장 남았습니까 */
    /** 2.516.9 (할일장 대클 7번, 이사장님 12-27 18시 2분 「1」, 아이폰과 같음) 열차 안에서 목적지를 바꾸심 —
     *  탄 열차와 센 역은 그대로 두고 지금 역에서 새 목적지까지 다시 짬. 그 뒤 물음은 새 목적지로 답함 */
    fun mokjeokBakkugi(mok: Jangso, dap: (String) -> Unit) {
        val g = gil
        if (!dolgo || g == null) { dap(""); return }
        val jigeumYeok = if (g.i >= 0 && g.i < g.jina.size) ireum(g.jina[g.i]) else g.from
        val ho0 = hoseon; val bang0 = kkeut
        Girok.namgi("jiha_mok_bakkum", mapOf("yeok" to jigeumYeok, "mok" to mok.ireum.take(20)))
        gilChatgi(mok, buteoYeok = jigeumYeok, hoseon = ho0.ifEmpty { null }) { gg, k ->
            main.post {
                if (gg == null || gg.jina.isEmpty()) {
                    dap("${mok.ireum}까지 가는 지하철 길을 찾지 못했습니다. $k 지금 타신 열차의 역 알림은 그대로 이어 갑니다."); return@post
                }
                val g2 = gg.copy(ipguDochak = true, i = -1, kkeutnam = false)
                yj.mokjeokMan(Mokjeok(mok.ireum, mok.lat, mok.lon, mok.juso))
                yj.jihaNoki(g2)
                junbi(g2)
                majimak = System.currentTimeMillis()
                dolligi()
                val n = g2.jina.size
                val ga0 = g2.gugan.firstOrNull()
                var mal = "가시는 곳을 ${mok.ireum}${MalHagi.euro(mok.ireum)} 바꿨습니다. "
                mal += when {
                    ga0 != null && ga0.hoseon != ho0 -> "지금 역 ${jigeumYeok}역에서 내리셔서 ${ga0.hoseon} ${ga0.bangmyeon} 방면으로 갈아타십시오. "
                    ga0 != null && bang0.isNotEmpty() && ga0.bangmyeon != bang0 -> "지금 열차와 반대쪽으로 가셔야 합니다. 다음 역에서 내리셔서 건너편 ${ga0.bangmyeon} 방면 열차를 타십시오. "
                    else -> "지금 타신 열차 그대로 가시면 됩니다. "
                }
                val b = g2.gugan.getOrNull(1); val hw = ga0?.jina?.lastOrNull()
                if (b != null && hw != null) mal += "가다가 ${ireum(hw)}역에서 ${b.hoseon}으로 갈아타십니다. "
                mal += "내리실 역은 ${g2.to}역, $n 정거장 뒤입니다." + (if (g2.bun > 0) " 약 ${g2.bun}분 걸립니다." else "")
                Girok.namgi("jiha_mok_bakkum_doem", mapOf("to" to g2.to, "su" to n, "gugan" to g2.gugan.size))
                dap(mal)
            }
        }
    }

    fun hyeonhwang(): String {
        val y = yj.jigeum ?: return "지금은 지하철로 가고 있지 않습니다."
        val g = y.jiha ?: return "지금은 지하철로 가고 있지 않습니다."
        return when (y.danggye) {
            Danggye.TANEUN_GOT_KKAJI ->
                if (g.ipguDochak) "${g.ipgu.ireum}에 닿았습니다. 열차가 움직이면 저절로 역 알림을 시작합니다. ${g.to}역까지 ${g.jina.size} 정거장입니다."
                else "${g.ipgu.ireum}까지 걸어가는 중입니다. 타신 뒤 ${g.to}역까지 ${g.jina.size} 정거장입니다."
            Danggye.TANEUN_JUNG -> when {
                g.kkeutnam -> "${g.to}역에 닿았습니다. 밖으로 나오시면 남은 길을 걸어서 안내합니다."
                kkeutJjimjak -> "내리실 ${g.to}역에 거의 오신 것 같습니다. 위치로 확인하지 못했으니 차 안 방송을 듣고 내려 주십시오."
                g.i < 0 -> "아직 첫 역을 지나지 않았습니다. ${g.to}역까지 ${g.jina.size} 정거장입니다."
                else -> "${ireum(g.jina[g.i])}역을 지${if (hwaginDoem) "났습니다" else "나신 것으로 짐작합니다"}. ${g.to}역까지 ${g.jina.size - 1 - g.i} 정거장 남았습니다."
            }
            else -> ""
        }
    }

    // ① 실시간 열차 위치
    private fun silsi() {
        if (!dolgo || silsiMutneunJung || majimak > System.currentTimeMillis() || hoseon.isEmpty()) return
        silsiMutneunJung = true
        silsiMureum = System.currentTimeMillis()
        val sd = sedae
        val ho0 = hoseon
        Tongsin.json("yeok.php", mapOf("a" to "silsi", "hoseon" to hoseon)) { o ->
            silsiMutneunJung = false
            if (sd != sedae || ho0 != hoseon) return@json
            val rows = ArrayList<org.json.JSONObject>()
            if (o != null && o.optBoolean("ok", false)) {
                val a = o.optJSONArray("rows")
                if (a != null) for (k in 0 until a.length()) a.optJSONObject(k)?.let { rows.add(it) }
            }
            silsiBatda(rows)
        }
    }

    private fun silsiBatda(rows: List<org.json.JSONObject>) {
        if (!dolgo) return
        for (r in rows) bogi.neoki(Jeomjido.gul(r, "yeolcha"), ireum(Jeomjido.gul(r, "yeok")), ireum(Jeomjido.gul(r, "jong")), choNow())
        if (galaTagi) return   // 타시기 전 — 어느 열차가 언제 그 역에 있었는지만 적어 둠
        val g = gil ?: return
        if (rows.isEmpty()) {
            silsiMot += 1; silsiJal = false
            // 2.516.7 끊긴 것을 말없이 넘기지 않음 — 타실 때마다 한 번
            if (silsiMot == 3 && !silsiEopseumMal) {
                silsiEopseumMal = true
                Girok.namgi("jiha_silsi_eopseum", mapOf("ho" to hoseon))
                Sori.mal("열차 실시간 정보를 받지 못해 폰이 잡은 위치와 시간으로 역을 셉니다. 차 안 방송도 함께 들어 주십시오.")
            }
            return
        }
        silsiMot = 0
        var nae: org.json.JSONObject? = null
        if (yeolcha.isNotEmpty()) {
            nae = rows.firstOrNull { Jeomjido.gul(it, "yeolcha") == yeolcha }
            if (nae == null) { yeolcha = ""; silsiJal = false }   // 붙잡았던 열차가 사라짐
        }
        // 타신 때 그 역에 있던 열차가 으뜸
        if (nae == null && tanI == g.i && g.i + 1 < g.jina.size) {
            val id = bogi.tan(ireum(if (g.i >= 0) g.jina[g.i] else from), ireum(g.jina[g.i + 1]), ireum(kkeut), tanTtae / 1000.0, choNow())
            if (id != null) {
                nae = rows.firstOrNull { Jeomjido.gul(it, "yeolcha") == id }
                if (nae != null) { yeolcha = id; Girok.namgi("jiha_yeolcha", mapOf("yeolcha" to id, "yeok" to Jeomjido.gul(nae!!, "yeok"), "gil" to "tan")) }
            }
        }
        if (nae == null) {
            // 2.9.0 지금 역(지난 역)과 바로 다음 역에 있는 열차만, 가는 방향이 맞는 것만(아이폰 2.40.0과 같음)
            val chatja = ArrayList<String>()
            chatja.add(ireum(if (g.i >= 0 && g.i < g.jina.size) g.jina[g.i] else from))
            // 막 떠나셨는데 벌써 다음 역에 있는 열차는 앞 열차
            if (g.i + 1 < g.jina.size && System.currentTimeMillis() - majimak >= 45000) chatja.add(ireum(g.jina[g.i + 1]))
            val hubo = rows.filter { chatja.contains(ireum(Jeomjido.gul(it, "yeok"))) }.sortedBy { chatja.indexOf(ireum(Jeomjido.gul(it, "yeok"))) }
            if (kkeut.isNotEmpty()) nae = hubo.firstOrNull { ireum(Jeomjido.gul(it, "jong")) == ireum(kkeut) }
            // 방면 이름이 달리 오거나 모를 때 — 후보 열차를 지켜보다가 내 길을 따라 한 역 앞으로 나아간 열차만 붙잡음
            if (nae == null) {
                val sae = HashMap<String, Int>()
                for (r in rows) {
                    val id = Jeomjido.gul(r, "yeolcha")
                    if (id.isEmpty()) continue
                    val y = ireum(Jeomjido.gul(r, "yeok"))
                    val p = if (g.i < 0 && y == ireum(from)) -1 else g.jina.indexOfLast { ireum(it) == y }.let { if (it < 0) null else it } ?: continue
                    sae[id] = p
                    val ap = huboJikyeo[id]
                    if (nae == null && ap != null && p == ap + 1 && p <= g.i + 1) nae = r
                }
                huboJikyeo = sae
            }
            nae?.let {
                yeolcha = Jeomjido.gul(it, "yeolcha")
                Girok.namgi("jiha_yeolcha", mapOf("yeolcha" to yeolcha, "yeok" to Jeomjido.gul(it, "yeok")))
            }
        }
        val n = nae ?: return
        if (yeolcha.isEmpty()) return
        val yeok = ireum(Jeomjido.gul(n, "yeok"))
        val ja = g.jina.indexOfLast { ireum(it) == yeok }
        if (ja < 0 && g.i < 0 && yeok == ireum(from)) return   // 내 열차가 아직 타신 역에 있음
        if (ja < 0) {
            Girok.namgi("jiha_yeolcha_noh", mapOf("kkadak" to "길 밖", "yeok" to yeok))
            yeolcha = ""; silsiJal = false
            return
        }
        // 지나간 시간에 비해 너무 많이 앞서 가면 엉뚱한 열차(역 사이 최소 1분 반)
        //   이미 내 열차로 확인한 열차면 얼마를 앞서 있든 그 역이 지금 역
        val heoyong = 1 + ((System.currentTimeMillis() - majimak) / 90000).toInt()
        if (ja - g.i > heoyong && silsiHwagin == 0L) {
            Girok.namgi("jiha_yeolcha_noh", mapOf("kkadak" to "너무 앞섬", "ap" to (ja - g.i)))
            yeolcha = ""; silsiJal = false
            return
        }
        if (ja == g.i && !hwaginDoem) {
            // 어림했던 역을 열차 위치로 확인 — 내리실 역이거나, 다음 역이 곧이라고 미리 말한 뒤면 바로잡아 다시 말함
            silsiHwagin = System.currentTimeMillis(); dwiSu = 0
            val id = yeolcha
            if (kkeutJjimjak || gotMalHan == g.i) yeokRo(ja, !kkeutJjimjak)
            else { hwaginDoem = true; majimak = System.currentTimeMillis(); mt.hwagin(ja, choNow()) }
            if (dolgo && !galaTagi) { yeolcha = id; silsiHwagin = System.currentTimeMillis() }
            return
        }
        if (ja >= g.i) { silsiHwagin = System.currentTimeMillis(); dwiSu = 0 }
        else if (!hwaginDoem || kkeutJjimjak) {
            // 센 역이 짐작인데 내 열차는 아직 뒤 역에 있음 — 두 번 이어지면 열차가 있는 역으로 바로잡음(12-31 명동에 계신데 회현이라 한 채 버리던 일)
            dwiSu += 1
            if (dwiSu < 2) { main.postDelayed({ silsi() }, 8000); return }
            val id = yeolcha
            Girok.namgi("jiha_silsi_dwiro", mapOf("jeon" to g.i, "i" to ja))
            yeokRo(ja, true)
            if (dolgo && !galaTagi) { yeolcha = id; silsiHwagin = System.currentTimeMillis() }
            return
        }
        var bon = 0
        // 실시간으로 여러 역을 따라잡을 때는 조용히 넘기고 마지막 역(과 갈아타는 역)만 말함
        while ((gil?.i ?: ja) < ja && !(gil?.kkeutnam ?: true) && bon < 12) {
            val daeum = (gil?.i ?: ja) + 1
            val galaTa = hwanJa.contains(daeum)
            hanYeok(daeum >= ja || galaTa, hwakin = true)
            bon += 1
            if (galaTa || !dolgo) break
        }
    }

    // ③ 시간으로 셈하기
    private fun sigan() {
        // 2.9.0 땅 위로 나와 걸으시거나 위성이 다시 잡히면 지하철 안내를 마치고 걷는 안내로
        val g0 = gil
        if (dolgo && g0 != null && !g0.kkeutnam && System.currentTimeMillis() - tamTtae > 120000 &&
            !TalgeotGamji.jiha && TalgeotGamji.chujeong == Talgeot.GEOREUM && TalgeotGamji.wiseongJoeum &&
            // 열두째 과제 — 한강 다리·지상 구간에서 위성이 잡힌 것만으로 나오신 것으로 보지 않고, 정말 걸으실 때만
            GasilNoki.jisangNaom(TalgeotGamji.georeum15cho, Math.max(0.0, (Wichi.jigeum?.sokdo ?: 0).toDouble()) * 3.6, (System.currentTimeMillis() - TalgeotGamji.ppareunTtae) / 1000.0)) {
            Girok.namgi("jiha_kkeut_jisang", mapOf("i" to g0.i))
            meomchugi()
            yj.jihaNoki(g0.copy(kkeutnam = true))
            AnnaeEngine.naeryeotda(true, "땅 위로 나오신 것 같습니다. 지하철 안내를 마치고 남은 길을 걸어서 안내합니다.")
            return
        }
        if (!dolgo) return
        if (galaTagi) {
            if (!galaYeojjum && System.currentTimeMillis() - galaTtae > 240_000) {
                galaYeojjum = true
                Sori.mal("$hoseon 열차에 타셨으면 지하철 탔어라고 말씀해 주십시오. 그때부터 역을 셉니다.")
            }
            return
        }
        val g = gil ?: return
        if (g.kkeutnam) return
        // 내리거나 갈아타실 역에 닿기 앞서 한 번 — 12-31 약수역 알림이 내리신 뒤에야 나오던 일
        if (gotMalHan != g.i && g.i + 1 < g.jina.size && (g.i + 2 == g.jina.size || hwanJa.contains(g.i + 1)) && mt.gotDoch(g.i + 1, jinanCho(), gibonCho(g))) {
            gotMalHan = g.i
            Girok.namgi("jiha_got", mapOf("i" to g.i + 1))
            val w = "${if (g.i + 2 == g.jina.size) "내리실" else "갈아타실"} ${ireum(g.jina[g.i + 1])}역"
            Sori.mal(if (hwaginDoem) "곧 ${w}입니다. 차 안 방송을 듣고 내려 주십시오."
                     else "곧 ${w}일 것 같습니다. 시간으로 어림한 것이니 차 안 방송으로 확인하고 내려 주십시오.")
            Jindong.naerimJeon()
        }
        // 내리거나 갈아타실 역 앞에서는 열차 위치를 더 자주 물음
        if (g.i + 1 < g.jina.size && (g.i + 2 == g.jina.size || hwanJa.contains(g.i + 1)) && System.currentTimeMillis() - silsiMureum >= 10000) silsi()
        if (silsiJal) return
        if (g.i + 1 < g.jina.size && mt.siganNeom(g.i + 1, jinanCho(), gibonCho(g), choNow())) hanYeok()
    }

    // ② 폰 흔들림 — 섰다 떠나기 세기, 탄 것 알아채기
    private fun heundeullimSijak() {
        if (gasokKyeojim) return
        val s = sm ?: return
        val a = s.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) ?: return
        chang.clear()
        dallim = false
        seonTtae = 0L
        gasokKyeojim = s.registerListener(this, a, 50000, main)   // 0.05초마다(아이폰과 같음)
    }

    private fun gasokKkeugi() {
        if (!gasokKyeojim) return
        sm?.unregisterListener(this)
        gasokKyeojim = false
    }

    override fun onAccuracyChanged(s: Sensor?, a: Int) {}

    override fun onSensorChanged(e: SensorEvent) {
        if (e.sensor.type != Sensor.TYPE_ACCELEROMETER) return
        val x = e.values[0].toDouble()
        val y = e.values[1].toDouble()
        val z = e.values[2].toDouble()
        heundeullim(sqrt(x * x + y * y + z * z) / SensorManager.GRAVITY_EARTH)
    }

    private fun heundeullim(k: Double) {
        chang.add(k)
        if (chang.size > 40) chang.removeAt(0)
        if (chang.size < 30) return
        val p = chang.sum() / chang.size
        val pc = sqrt(chang.sumOf { (it - p) * (it - p) } / chang.size)
        val jigeumDallim = pc > 0.056
        val now = System.currentTimeMillis()
        if (dallim && !jigeumDallim) {
            seonTtae = now
            dallim = false
            dallimSijak = 0L
        } else if (!dallim && jigeumDallim) {
            dallim = true
            dallimSijak = now
            dallimGeoreum = Wichi.georeumSu
            dallimAp = if (seonTtae > 0) now - seonTtae else 0L
            if (dolgo && seonTtae > 0) {
                val t = (now - seonTtae) / 1000.0
                if (t > 8 && t < 120 && !silsiJal && !galaTagi && jjimjakNeom()) hanYeok()
            }
            seonTtae = 0L
        }
        // 내리실 역에 섰다가(10초 넘게) 걸음 없이 다시 20초 달림 — 못 내리심
        val anGeoreum = jinaYeok.isNotEmpty() && Wichi.georeumSu - jinaGeoreum <= 5
        if (anGeoreum && dallim && dallimAp >= 10000 && dallimSijak > jinaTtae && now - dallimSijak >= 20000) { jinachim(); return }
        if (galaTagi && Wichi.georeumSu - jinaGeoreum <= 5) return   // 걸음이 없으면 아직 앞 열차 안 — 갈아타신 것으로 보지 않음
        // 타는 역에 닿은 뒤 — 흔들리며 움직이는데 걸음이 없으면 열차에 탄 것(긴 에스컬레이터를 열차로 잘못 알지 않게 30초)
        if ((!dolgo || galaTagi) && tabeumGamsi && dallim && dallimSijak > 0 && now - dallimSijak >= 30000 &&
            Wichi.georeumSu - dallimGeoreum <= 3) {
            tabeumGamsi = false
            tabeumChang.clear()
            tatda(true)
            return
        }
        // 2.502.0 (261207, 이사장님 승인 「1」, 아이폰과 같음) 열차가 역 사이에서 잠깐 덜 흔들려도 — 45초 안에 흔들린 때가 모두 30초를 넘고
        //   걸음이 3걸음 이하, 기압 높이가 2.5미터 넘게 바뀌지 않았으면(에스컬레이터가 아님) 열차에 탄 것
        if ((!dolgo || galaTagi) && tabeumGamsi) {
            val dt = if (tabeumJeon > 0L) minOf(now - tabeumJeon, 200L) else 50L
            tabeumJeon = now
            if (jigeumDallim) tabeumChang.add(Triple(now, dt, Wichi.georeumSu))
            tabeumChang.removeAll { now - it.first > 45000 }
            val hap = tabeumChang.sumOf { it.second }
            val cheot = tabeumChang.firstOrNull()
            if (hap >= 30000 && cheot != null && Wichi.georeumSu - cheot.third <= 3 &&
                TalgeotGamji.nopiByeonhwa30() < 2.5) {
                tabeumGamsi = false
                tabeumChang.clear()
                Girok.namgi("jiha_tam_moeum", mapOf("cho" to (hap / 1000).toInt()))
                tatda(true)
            }
        } else if (tabeumChang.isNotEmpty()) tabeumChang.clear()
    }
}

/** 지하철로 가기 — 가까운 역, 갈아타기, 들어갈 출구와 나갈 출구를 찾아 한 번에 보여 드리고, 누르면 역까지 걷는 안내를 시작 */
class JihacheolGilHwamyeon(private val mok: Jangso) : Hwamyeon("지하철로 가기") {
    private var gil: JihaGil? = null
    private var kkadak = ""
    private var chatneunJung = false
    private var batam = false
    private var t0: GilnunActivity? = null
    private var cheot: View? = null
    private var chojeomHal = false
    private var daeumYeolcha = ""   // 2.62.0 다음 열차
    private var yeolchaDan: android.widget.Button? = null
    private fun yeolchaGeul() = if (daeumYeolcha.isEmpty()) "다음 열차 알아보기" else "$daeumYeolcha 다시 알아보기"

    override fun chaeugi(t: GilnunActivity) {
        t0 = t
        cheot = null
        if (!batam && !chatneunJung) chatgi()
        val g = gil
        if (chatneunJung) {
            t.geul("${mok.ireum}까지 지하철 길을 찾는 중입니다.", true)
        } else if (g != null) {
            cheot = t.danchu("${g.mal} 들어갈 곳은 ${g.ipgu.ireum}입니다 — 이 길로 가기, 역까지 걷는 안내 시작") {
                Jeulgyeo.sseum(mok)
                AnnaeEngine.jihacheolGagi(mok, g)
                t.cheotHwamyeonEuro(null)
            }
            t.danchu("이미 열차에 탔습니다 — 곧장 역 알림 시작") {
                Jeulgyeo.sseum(mok)
                AnnaeEngine.jihacheolGagi(mok, g)
                JihacheolEngine.tatda(false)
                t.cheotHwamyeonEuro(null)
            }
            // 2.62.0 (261017-A50, 이사장님 승인 2026-10-17) 다음 열차가 몇 분 뒤에 오는지(웹 길눈에서 옮김, 아이폰과 같음)
            yeolchaDan = t.danchu(yeolchaGeul()) {
                JihacheolEngine.daeumYeolchaMal(g) { m ->
                    daeumYeolcha = m ?: ""
                    yeolchaDan?.text = yeolchaGeul()
                    Sori.mal(m ?: "지금은 열차 도착 정보를 받지 못했습니다. 서울 지하철만 알려 드릴 수 있습니다.")
                }
            }
            // 2.502.0 (261206, 이사장님 승인 2026-12-06, 아이폰과 같음) 가까운 역 역무원에게 전화 — 여쭙고 네면 겁니다
            t.danchu("가까운 역 역무원에게 전화") { MalHagi.yeokMutgi() }
        } else {
            cheot = t.danchu("$kkadak — 걸어가기로 안내 시작") {
                AnnaeEngine.georeoGagi(mok)
                t.cheotHwamyeonEuro(null)
            }
            t.danchu("다시 찾기") { chatgi(); t.dasiGeurigi() }
        }
    }

    override fun boilttae(t: GilnunActivity) {
        if (!chojeomHal) return
        chojeomHal = false
        cheot?.let { t.chojeomOmgigi(it) }
    }

    private fun chatgi() {
        chatneunJung = true
        JihacheolEngine.gilChatgi(mok) { g, k ->
            gil = g
            kkadak = if (k == JihacheolEngine.TAN_YEOK_MUREUM) JihacheolEngine.TAN_YEOK_MAL else k   // 2.73.0 (261024-A61)
            chatneunJung = false
            batam = true
            if (g == null) Sori.mal(kkadak)   // 찾은 길은 단추 글자로 읽힘 — 못 찾은 까닭만 한 번 말함
            if (g != null) JihacheolEngine.daeumYeolchaMal(g) { m -> daeumYeolcha = m ?: ""; yeolchaDan?.text = yeolchaGeul() }   // 2.62.0 그 자리에서 글자만 바꿈(커서가 흔들리지 않게)
            val t = t0 ?: return@gilChatgi
            chojeomHal = true
            if (t.wiHwamyeon === this) t.dasiGeurigi()
        }
    }
}
