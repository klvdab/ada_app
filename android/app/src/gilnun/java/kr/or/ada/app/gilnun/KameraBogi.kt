// 카메라 눈 — 함께 보기 (2.511.0, 빌드 261220-A131, 대클, 이사장님 지시 2026-12-20 11시 50분 「각종 기능들을 다 모아서 서로 상반돼는 부분이 없도록 조율해주고 카메라가 여러기능에 적응할 수 있는 환경을 만들어 놓자」)
// 아이폰 Nun.swift·BogiNun.swift 와 같은 짜임새·같은 말.
//   눈(Kamera)   : 장면을 대 줌. 지금은 폰 카메라, 나중에 원샷·안경은 NunBakkat 으로 끼움
//   일꾼(각 기능) : 글자·사람·바코드·지폐와 색·한마디 — 함께 볼 때는 BogiNun 이 장면을 나누어 줌
//   뇌(NunNoe)   : 여럿이 알리려 할 때 무엇을 먼저 말할지 고름. 바꿔 끼울 수 있음
// 장면은 폰 안에서만 쓰고 곧바로 버림.
package kr.or.ada.app.gilnun

import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.view.View
import android.widget.Button

/** 폰 밖의 눈 — 원샷, 안경 같은 카메라. 켜면 장면을 Kamera.neoki 로 넣어 줌 */
interface NunBakkat {
    val ireum: String
    fun kyeogi(kkeut: (Boolean) -> Unit)
    fun kkeugi()
}

/** 알리고 싶은 말의 종류 — 뒤로 갈수록 먼저 */
enum class NunJong { HANMADI, SAEK, GEUL, SANGPUM, DON, SARAM, WIHEOM }

class NunHubo(val jong: NunJong, val mal: String, val ttae: Long) {
    /** 이만큼 지나면 때를 놓친 말이라 버림(밀리초) */
    val sumyeong: Long get() = when (jong) {
        NunJong.WIHEOM, NunJong.SARAM -> 2000L
        NunJong.GEUL -> 4000L
        else -> 8000L
    }
}

/** 무엇을 말할지 고르는 뇌 — 바꿔 끼울 수 있음 */
interface NunNoe {
    fun goreugi(hubo: List<NunHubo>): Int?
    fun kkeunki(jigeum: NunHubo, sae: NunHubo, chaek: Boolean): Boolean
}

/** 폰 안의 차례표 — 다가오는 사람 → 사람 → 지폐 → 상품 → 글자 → 색 → 한마디 */
class PonNoe : NunNoe {
    override fun goreugi(hubo: List<NunHubo>): Int? {
        var k = -1
        for (i in hubo.indices) if (k < 0 || hubo[i].jong > hubo[k].jong || (hubo[i].jong == hubo[k].jong && hubo[i].ttae > hubo[k].ttae)) k = i
        return if (k < 0) null else k
    }
    override fun kkeunki(jigeum: NunHubo, sae: NunHubo, chaek: Boolean): Boolean {
        if (sae.jong == NunJong.WIHEOM) return false      // 경고는 말소리 쪽에서 저절로 먼저 나옴
        if (jigeum.jong == NunJong.HANMADI || jigeum.jong == NunJong.SAEK) return sae.jong >= NunJong.GEUL
        if (jigeum.jong != NunJong.GEUL || chaek) return false
        return sae.jong >= NunJong.GEUL                   // 새로 비친 것이 먼저
    }
}

/** 눈의 입 — 함께 볼 때는 뇌가 고른 말만 하나씩. 한 가지만 볼 때는 그대로(화면 줄에서만) */
object NunMal {
    private val main = Handler(Looper.getMainLooper())
    var noe: NunNoe = PonNoe()
    var boineunGeul: Set<String> = emptySet()
    private val julseo = ArrayList<NunHubo>()
    private val chaekJul = ArrayList<String>()
    private var jigeum: NunHubo? = null
    private var malT = 0L
    private var geulT = 0L
    private var daAllim = true
    private var donda = false
    private val sigye = object : Runnable {
        override fun run() { donda = false; dolgi() }
    }

    fun deo(t: String, jong: NunJong, g: MalGeup = MalGeup.ANNAE, sseuGi: Boolean = false) {
        if (!KameraNun.kameraMal && !sseuGi) return
        if ((JeoncheIlgi.jongyong || GongganBogi.jongyong || KeoseoIlgi.jongyong) && jong != NunJong.WIHEOM) return   // 2.515.0 (261223-A143) 전체 읽기 중에는 끼어들지 않음
        val b = BogiNun
        if (!b.kyeojim && !(jong == NunJong.GEUL && b.chaek && g == MalGeup.ANNAE && !sseuGi)) {
            Sori.mal(t, if (jong == NunJong.WIHEOM) MalGeup.GYEONGGO else g)
            HolloJikim.malham()
            girok(NunHubo(jong, t, System.currentTimeMillis()))   // 2.514.0 (아이폰과 같음)
            return
        }
        if (g == MalGeup.JEONGBO) return   // 함께 볼 때는 곁가지 알림을 하지 않음
        val now = System.currentTimeMillis()
        if (jong == NunJong.GEUL && b.chaek) {
            chaekJul.add(t); geulT = now; daAllim = false
            dolgi(); return
        }
        val k = jigeum
        if (jong == NunJong.GEUL && k != null && k.jong == NunJong.GEUL && malhaneun() && geulBoim(k.mal)) {
            chaekJul.add(t); dolgi(); return   // 읽던 글이 아직 앞에 있으면 새로 보인 줄은 그다음에
        }
        val h = NunHubo(jong, t, now)
        if (jong == NunJong.GEUL) chaekJul.clear()
        julseo.removeAll { it.jong == jong }
        julseo.add(h)
        if (k != null && malhaneun() && noe.kkeunki(k, h, b.chaek)) {
            Sori.meomchugi()
            jigeum = null; malT = 0L
        }
        dolgi()
    }

    fun biugi() {
        julseo.clear(); chaekJul.clear(); jigeum = null; boineunGeul = emptySet(); daAllim = true
        main.removeCallbacks(sigye); donda = false
    }

    private fun geulBoim(m: String) = m.split(". ").any { boineunGeul.contains(GeulIlgi.ttuk(it)) }
    private fun malhaneun() = Sori.malhaneunJung || System.currentTimeMillis() - malT < 600

    private fun dolgi() {
        val now = System.currentTimeMillis()
        julseo.removeAll { now - it.ttae > it.sumyeong }
        if (!malhaneun()) {
            jigeum = null
            // 기다리던 글이 이미 앞에서 사라졌으면 뒤늦게 읽지 않음(책 읽기는 끝까지)
            if (!BogiNun.chaek) chaekJul.removeAll { !geulBoim(it) }
            val i = noe.goreugi(julseo)
            if (i != null) malgi(julseo.removeAt(i))
            else if (chaekJul.isNotEmpty()) malgi(NunHubo(NunJong.GEUL, chaekJul.removeAt(0), now))
            else if (BogiNun.chaek && !daAllim && now - geulT > 3000) {
                daAllim = true
                Sori.mal("보이는 글을 다 읽었습니다. 다음 쪽으로 넘겨 주십시오.")
            }
        }
        val deo = julseo.isNotEmpty() || chaekJul.isNotEmpty() || (BogiNun.chaek && !daAllim)
        if (deo && !donda) { donda = true; main.postDelayed(sigye, 200) }
    }

    private fun malgi(h: NunHubo) {
        jigeum = h
        malT = System.currentTimeMillis()
        Sori.mal(h.mal, if (h.jong == NunJong.WIHEOM) MalGeup.GYEONGGO else MalGeup.ANNAE)
        BogiNun.bangeum(h.mal)
        girok(h)
    }

    private fun girok(h: NunHubo) {
        // 2.512.0 무엇을 알렸는지 기록 — 글은 몇 줄·몇 글자인지만, 카드와 신분증은 이름도 남기지 않음
        val jeokeul = when (h.jong) {
            NunJong.GEUL -> "글 ${h.mal.split(". ").size}줄 ${h.mal.length}자"
            NunJong.DON -> if (h.mal.contains("지폐")) h.mal else "카드나 신분증"
            else -> h.mal.take(60)
        }
        Girok.namgi("nun_mal", mapOf("jong" to h.jong.name.lowercase(), "mal" to jeokeul))
    }
}

/** 2.514.0 (아이폰 HolloJikim과 같음) 한 가지만 켜셨을 때의 지킴이 — 장면이 들어오는지 보고, 오래 말이 없으면 보고 있다고 알림 */
object HolloJikim {
    private val main = android.os.Handler(android.os.Looper.getMainLooper())
    private var nuga: KameraNunBupum? = null
    private var sijakT = 0L
    private var malT = 0L
    private var cho = 0
    private var jangAllim = false
    private var joyong = false
    private var cheot = false
    private val sigye = object : Runnable {
        override fun run() { boda(); if (nuga != null) main.postDelayed(this, 1000) }
    }

    fun sijak(b: KameraNunBupum) {
        if (b !in listOf(GeulIlgi, SaramGamji, SangpumIlgi, JipyeSaek, BitAlgi, Hanmadi, GarikiIlgi) || BogiNun.kyeojim || BogiNun.yeoneunJung) return
        nuga = b
        sijakT = System.currentTimeMillis(); malT = sijakT; cho = 0; jangAllim = false; joyong = false; cheot = false
        main.removeCallbacks(sigye); main.postDelayed(sigye, 1000)
    }
    fun malham() { if (cho > 1) cheot = true; malT = System.currentTimeMillis(); joyong = false }

    private fun boda() {
        val b = nuga ?: return
        if (!b.kyeojim || BogiNun.kyeojim) { if (!b.kyeojim && cho < 3) { cho += 1; return }; nuga = null; return }
        cho += 1
        val now = System.currentTimeMillis()
        val jinan = now - maxOf(Kamera.jangT, sijakT)
        if (cho == 5 || cho % 30 == 0) Girok.namgi("nun_jang", mapOf("nuga" to b.ireum, "su" to Kamera.jangSu, "jinan" to (jinan / 1000).toInt(), "cho" to cho))
        if (jinan > 8000) {
            if (!jangAllim) { jangAllim = true; Sori.mal("카메라에서 장면이 들어오지 않습니다. 다른 앱이 카메라를 쓰고 있지 않은지 보시고, 다시 열어 주십시오.") }
            return
        }
        if (Sori.malhaneunJung) { malT = now; return }
        if (b === Hanmadi && !cheot && now - malT > 3000) {
            cheot = true
            Sori.mal("아직 알아본 것이 없습니다. 폰을 조금 움직여 주십시오.")
        }
        // 2.515.0 (261223-A143, 이사장님 12-23 14시 44분 메타 안경 시험, 아이폰과 같음) 「새로운 게 없습니다는 삭제해 줘」 — 말없이 계속 봄
    }
}

/** 함께 보기 — 카메라 하나로 여러 기능이 함께 봄 */
object BogiNun : KameraNunBupum {
    override val ireum = "카메라 눈"
    override var kyeojim = false
        private set
    enum class Gwansim(val ireum: String) { MODU("모두"), GEUL("글자만"), SARAM("사람만"), MULGEON("물건만"), KEOSEO("커서 따라") }   // 2.516.12 KEOSEO 커서 따라 읽기(이사장님 12-28 10시 41분, 아이폰과 같음)
    var gwansim = Gwansim.MODU
        private set
    var chaek = false
        private set
    var majimak = ""
        private set
    var byeonhwa: (() -> Unit)? = null
    /** 함께 볼 기능들을 켜고 끄는 사이 — 이때는 기능끼리 서로 끄지 않음 */
    var yeoneunJung = false
        private set

    private class Ilkkun(val gan: Long, val bunseok: (KameraJang) -> Unit) {
        var jiT = 0L
        var bappeum = 0L      // 장면을 건넨 때(0이면 쉬는 중)
    }
    private val main = Handler(Looper.getMainLooper())
    private val jamulsoe = Any()
    private val ilkkun = LinkedHashMap<KameraNunBupum, Ilkkun>()
    private var hanJang: ((KameraJang) -> Unit)? = null
    private var hwamyeon: java.lang.ref.WeakReference<GilnunActivity>? = null
    private var saeT = 0L
    private var eodumT = 0L
    private var eodumSu = 0
    private var balgiT = 0L
    private val sigye = object : Runnable {
        override fun run() {
            if (!kyeojim) return
            jikigi()
            if (!kyeojim) return
            if (System.currentTimeMillis() / 1000 % 30 == 0L && NunGwanri.jeonjiSalpim()) return   // 2.516.19 30초마다 전지 살핌
            if (System.currentTimeMillis() - saeT > 600000) {
                kkeugi(false)
                Sori.mal("10분 동안 알려 드린 것이 없어 카메라 눈을 껐습니다.")
                return
            }
            main.postDelayed(this, 1000)
        }
    }
    private var sijakT = 0L
    private var cho = 0
    private var bolSu = 0
    private var joyongAllim = false
    private var jangAllim = false

    /** 2.512.0 (아이폰과 같음) 1초마다 — 장면이 들어오는지 보고, 켠 뒤 곧 첫 대답을 드리고, 말없이 두지 않음 */
    private fun jikigi() {
        val now = System.currentTimeMillis()
        cho += 1
        val jinan = now - maxOf(Kamera.jangT, sijakT)
        if (cho == 5 || cho % 30 == 0) Girok.namgi("nun_jang", mapOf("su" to Kamera.jangSu, "jinan" to (jinan / 1000).toInt(), "cho" to cho))
        if (jinan > 8000) {
            if (!jangAllim) { jangAllim = true; Sori.mal("카메라에서 장면이 들어오지 않습니다. 다른 앱이 카메라를 쓰고 있지 않은지 보시고, 카메라 눈을 껐다가 다시 켜 주십시오.") }
            return
        }
        if (Sori.malhaneunJung) return
        if (bolSu == 0 && now - sijakT >= 2500) {
            bolSu = 1
            if (saeT > sijakT) return
            jigeumBoda { m -> if (kyeojim && (saeT <= sijakT || majimak == m)) Sori.mal(m) }
        }
        // 2.515.0 (261223-A143, 이사장님 12-23 14시 44분 메타 안경 시험, 아이폰과 같음) 「새로 보이는 것이 없습니다」를 뺌
    }

    init { Kamera.deungrok(this) }

    // MARK: 켜기·끄기

    fun kyeogi(a: GilnunActivity? = null) {
        val t = a ?: Kamera.hwalseongEotgi() ?: return
        if (kyeojim) return
        if (!GineungPan.doena("kamera")) return   // 2.515.0 빌드 8 길눈 관리에서 쉬게 했으면 뜨지 않음
        Kamera.heorak(t, this, "카메라 눈을") {
            NunMal.biugi()
            gwansimIlgi(t)
            Kamera.sijak(t, this, null, 150L, { j -> nanugi(t, j) }) { ok ->
                if (ok) {
                    kyeojim = true
                    hwamyeon = java.lang.ref.WeakReference(t)
                    saeT = System.currentTimeMillis(); eodumSu = 0
                    matchugi()
                    val kkeojyeo = !KameraNun.kameraMal && !NunGwanri.jadongIda   // 꺼 두셨어도 보아 달라고 하셨으니 켜고 알림(2.516.14 걸을 때 저절로 뜬 눈은 그대로)
                    if (kkeojyeo) KameraNun.kameraMal = true
                    sijakT = System.currentTimeMillis(); saeT = sijakT; cho = 0; bolSu = 0; joyongAllim = false; jangAllim = false
                    Sori.mal(if (NunGwanri.jadongIda) "걸으시는 동안 카메라 눈을 떴습니다." else "카메라 눈을 떴습니다. " + (if (kkeojyeo) "꺼 두셨던 카메라 눈 말소리도 켰습니다." else ""))
                    Girok.namgi("kameranun", mapOf("kyeogi" to true, "gwansim" to gwansim.name.lowercase(), "chaek" to chaek))
                    main.removeCallbacks(sigye); main.postDelayed(sigye, 1000)
                    if (chaek || gwansim != Gwansim.KEOSEO) KeunNun.sijak()   // 2.516.4 과제 27 큰 눈(장면 해설)도 함께(2.516.12 커서 따라 읽기일 때는 쉼)
                    if (gwansim == Gwansim.KEOSEO && !chaek) Sori.mal(gwansimMal())
                    JodoAllim.sijak()   // 2.516.4 과제 10 밝기 상태와 시각 한 번
                    if (JeoncheIlgi.yeyak) { bolSu = 1; JeoncheIlgi.sijak() } else if (GongganBogi.yeyak) { bolSu = 1; GongganBogi.sijak() }
                    byeonhwa?.invoke()
                }
            }
        }
    }

    override fun kkeugi(malHagi: Boolean) {
        NunGwanri.kkeojim()   // 2.516.14
        Kamera.kkeugi(this)
        main.removeCallbacks(sigye)
        JeoncheIlgi.kkeugi(); GongganBogi.kkeugi()
        KeoseoIlgi.kkeugi()   // 2.516.12
        if (!kyeojim) return
        if (Kamera.neolbi == Kamera.Neolbi.MEOLLI) Kamera.neolbiBakkugi(Kamera.Neolbi.BOTONG, false)   // 멀리 보기는 다음에 켤 때 남기지 않음
        yeoneunJung = true
        for (b in listOf<KameraNunBupum>(GeulIlgi, SaramGamji, SangpumIlgi, JipyeSaek, Hanmadi, KeunNun, JodoAllim)) b.kkeugi(false)
        yeoneunJung = false
        synchronized(jamulsoe) { ilkkun.clear(); hanJang = null }
        kyeojim = false
        NunMal.biugi()
        if (malHagi) Sori.mal("카메라 눈을 감았습니다.", MalGeup.JEONGBO)
        byeonhwa?.invoke()
    }

    /** 한 가지만 켜시면 함께 보기는 먼저 끝냄 */
    fun hollo() { if (kyeojim && !yeoneunJung) kkeugi(false) }

    private fun matchugi() {
        val t = hwamyeon?.get() ?: return
        yeoneunJung = true
        val g = if (chaek) Gwansim.GEUL else gwansim
        fun q(kyeom: Boolean, b: KameraNunBupum, f: () -> Unit) { if (kyeom) { if (!b.kyeojim) f() } else if (b.kyeojim) b.kkeugi(false) }
        q(g == Gwansim.MODU || g == Gwansim.GEUL, GeulIlgi) { GeulIlgi.kyeogi(t) }
        q(g == Gwansim.MODU || g == Gwansim.SARAM, SaramGamji) { SaramGamji.kyeogi(t) }
        q(g == Gwansim.MODU || g == Gwansim.MULGEON, SangpumIlgi) { SangpumIlgi.kyeogi(t) }
        q(g == Gwansim.MULGEON, JipyeSaek) { JipyeSaek.kyeogi(t) }
        // 2.512.0 모두 볼 때도 물건과 둘레를 말함
        q(g == Gwansim.MODU || g == Gwansim.MULGEON, Hanmadi) { Hanmadi.kyeogi(t) }
        // 2.516.12 커서 따라 읽기 — 이때는 다른 눈을 모두 쉬고 커서 줄만(아이폰과 같음)
        if (g == Gwansim.KEOSEO) { if (KeunNun.kyeojim) KeunNun.kkeugi(false); if (!KeoseoIlgi.kyeojim) KeoseoIlgi.kyeogi() }
        else if (KeoseoIlgi.kyeojim) { KeoseoIlgi.kkeugi(); if (kyeojim && g == Gwansim.MODU && !KeunNun.kyeojim) KeunNun.sijak() }
        yeoneunJung = false
    }

    private fun gwansimIlgi(c: Context) {
        if (malroJeonghaem) { malroJeonghaem = false; return }
        gwansim = Gwansim.MODU   // 2.516.5 (이사장님 12-26) 늘 「모두」로 시작 — 한 가지만 보기는 켠 동안만
    }
    private var malroJeonghaem = false

    fun gwansimMal(): String = if (chaek) "책 읽기입니다. 글을 끝까지 차례로 읽어 드립니다." else when (gwansim) {
        Gwansim.MODU -> "글자, 사람, 지폐, 상품, 물건을 보는 대로 알려 드립니다."
        Gwansim.GEUL -> "글자만 읽어 드립니다."
        Gwansim.SARAM -> "사람만 알려 드립니다."
        Gwansim.MULGEON -> "상품과 지폐, 색깔, 물건을 알려 드립니다."
        Gwansim.KEOSEO -> "커서 따라 읽기입니다. 모니터의 커서나 마우스가 가는 곳의 줄만 읽어 드립니다. 폰을 모니터 앞에 세워 두거나 안경으로 가만히 보아 주십시오. 모두 봐 줘라고 하시면 다시 다 봅니다."
    }

    fun gwansimBakkugi(c: Context?, g: Gwansim) {
        gwansim = g; chaek = false
        bakkwieosseum()
    }

    fun chaekBakkugi(k: Boolean) {
        if (chaek == k) return
        chaek = k
        if (kyeojim) bakkwieosseum()
        else {
            NunMal.biugi()
            Sori.mal(if (k) "책 읽기입니다. 글을 끝까지 차례로 읽어 드립니다." else "책 읽기를 껐습니다. 새로 보이는 글을 바로 읽어 드립니다.")
        }
        byeonhwa?.invoke()
    }

    private fun bakkwieosseum() {
        NunMal.biugi()
        saeT = System.currentTimeMillis()
        if (kyeojim) matchugi()
        Sori.mal(gwansimMal())
        Girok.namgi("kameranun", mapOf("gwansim" to gwansim.name.lowercase(), "chaek" to chaek))
        byeonhwa?.invoke()
    }

    fun bangeum(t: String) { majimak = t; saeT = System.currentTimeMillis(); joyongAllim = false }
    fun dasiDeutgi() = Sori.mal(if (majimak.isEmpty()) "아직 알려 드린 것이 없습니다." else majimak)

    // MARK: 장면 나누기

    /** Kamera.sijak 이 부름 — 함께 볼 기능을 일꾼으로 올림 */
    fun ilkkunNeoki(b: KameraNunBupum, gan: Long, f: (KameraJang) -> Unit) = synchronized(jamulsoe) { ilkkun[b] = Ilkkun(gan, f); Unit }
    fun ilkkunPpaegi(b: KameraNunBupum) = synchronized(jamulsoe) { ilkkun.remove(b); Unit }

    /** 분석 줄 — 오래 기다린 일꾼부터, 한꺼번에 둘까지. 폰이 뜨거우면 띄엄띄엄 */
    private fun nanugi(c: Context, j: KameraJang) {
        val now = System.currentTimeMillis()
        val neurim = if (Build.VERSION.SDK_INT >= 29) {
            val s = (c.getSystemService(Context.POWER_SERVICE) as? PowerManager)?.currentThermalStatus ?: 0
            if (s >= PowerManager.THERMAL_STATUS_CRITICAL) 4L else if (s >= PowerManager.THERMAL_STATUS_SEVERE) 2L else 1L
        } else 1L
        val halil = ArrayList<Pair<Ilkkun, (KameraJang) -> Unit>>()
        var han: ((KameraJang) -> Unit)?
        synchronized(jamulsoe) {
            han = hanJang; hanJang = null
            for (x in ilkkun.values) if (x.bappeum > 0 && now - x.bappeum > 8000) x.bappeum = 0
            var dolgo = ilkkun.values.count { it.bappeum > 0 }
            for (x in ilkkun.values.filter { it.bappeum == 0L && now - it.jiT >= it.gan * neurim }.sortedByDescending { (now - it.jiT).toDouble() / it.gan }) {
                if (dolgo >= 2) break
                x.jiT = now; x.bappeum = now; dolgo += 1
                halil.add(x to x.bunseok)
            }
        }
        if (now - balgiT >= 2000) {
            balgiT = now
            val eodum = j.balgi() < 0.04
            main.post { eodumBoda(eodum) }
        }
        j.kkeut()   // 그림은 따로 떠 둔 것이라 다음 장을 바로 받아도 됨
        for ((x, f) in halil) {
            val jib = now
            try { f(KameraJang(j.bitmap, j.dolim, j.ttae, j.noChul) { synchronized(jamulsoe) { if (x.bappeum == jib) x.bappeum = 0 } }) }
            catch (e: Exception) { synchronized(jamulsoe) { x.bappeum = 0 } }
        }
        han?.invoke(KameraJang(j.bitmap, j.dolim, j.ttae, j.noChul) {})
    }

    private var kkamkkamSijak = 0L
    private fun eodumBoda(eodum: Boolean) {
        if (!kyeojim) return
        // 2.516.14 할일장 50 30초 넘게 캄캄하면(주머니·가방) 눈을 감음
        if (eodum) { if (kkamkkamSijak == 0L) kkamkkamSijak = System.currentTimeMillis() else if (System.currentTimeMillis() - kkamkkamSijak > 30000) { kkamkkamSijak = 0L; NunGwanri.gamgi("eodum", georeumDo = true); return } } else kkamkkamSijak = 0L
        eodumSu = if (eodum) eodumSu + 1 else 0
        val now = System.currentTimeMillis()
        if (eodumSu >= 2 && now - eodumT > 30000) { eodumT = now; Sori.mal("너무 어둡거나 카메라가 가려졌습니다.") }
    }

    // MARK: 지금 앞에 무엇이

    /** 「보는 대로 말해 줘」 — 「오는 대로」로 받아 적은 것도(아이폰과 같음) */
    fun boneunDaero(z: String) = z.contains("보는대로") || z.contains("보이는대로") ||
        z in listOf("앞에보자", "앞을보자", "앞에좀보자", "앞을좀보자", "앞에봐줘", "앞을봐줘", "앞에좀봐줘", "앞을좀봐줘", "앞에보여줘", "앞을보여줘", "앞에좀보여줘", "앞에봐", "앞을봐") || nunTteoMal(z) ||
        (listOf("오는대로", "모는대로", "부는대로").any { z.startsWith(it) } && (z.contains("말해") || z.contains("알려"))) ||
        // 2.515.0 (261221, 이사장님 승인 「그래」) 「보이는 거 말해 줘」「뭐 있는 대로 얘기해 줘」가 말벗으로 가던 일
        (z.length <= 14 && listOf("보이는거", "보이는것", "있는대로").any { z.contains(it) } && listOf("말해", "알려", "얘기", "이야기", "읽어").any { z.contains(it) })   // 「읽어」 261221

    /** 2.515.0 (261223-A144, 이사장님 12-23 18시 44분 「눈뜨자」, 아이폰과 같음) */
    fun nunTteoMal(z: String) = z.length <= 8 && listOf("눈뜨자", "눈떠", "눈을떠", "눈뜨", "눈을뜨", "눈좀떠").any { z.contains(it) }
    fun nunGamaMal(z: String) = z.length <= 8 && listOf("눈감", "눈을감").any { z.contains(it) }

    /** 카메라 눈이 켜져 있을 때의 「읽어」 — 메일·뉴스처럼 다른 것을 읽어 달라는 말은 뺌 */
    fun ilgiMal(z: String) = z.length <= 12 && listOf("읽어", "읽으", "읽자", "읽을").any { z.contains(it) } &&
        listOf("메일", "뉴스", "기사", "문자", "공지", "일정", "날씨", "소식", "책읽기", "글자만", "글씨만", "시간", "짧게", "보통으로").none { z.contains(it) }   // 2.516.19 「짧게 읽어 줘」는 말 길이

    /** 2.515.0 (261223-A143) 전체 읽기가 다음 장면 하나를 받음 */
    fun hanJangBatgi(f: (KameraJang) -> Unit) = synchronized(jamulsoe) { hanJang = f }

    private fun geulIlgeo(dap: (String) -> Unit) {
        var kkeutnam = false
        fun naegi(l: List<String>) {
            if (kkeutnam) return
            kkeutnam = true
            val m = if (l.isEmpty()) "읽을 글자를 찾지 못했습니다. 폰을 글에서 두 뼘쯤 떼고 잠깐 멈춘 뒤 다시 읽어 줘라고 하십시오." else l.take(40).joinToString(". ") + "."
            if (l.isNotEmpty()) { majimak = m; saeT = System.currentTimeMillis() }
            Girok.namgi("nun_ilgeo", mapOf("jul" to l.size))
            NunMal.biugi()
            dap(m)
        }
        synchronized(jamulsoe) { hanJang = { j -> GeulIlgi.ilgi(j) { l, _ -> main.post { naegi(l) } } } }
        main.postDelayed({ naegi(emptyList()) }, 6000)
    }

    fun jigeumBoda(dap: (String) -> Unit) {
        if (!kyeojim) { dap("카메라 눈이 꺼져 있습니다. 이어 보기를 눌러 주십시오."); return }
        var kkeutnam = false
        val naegi = { m: String ->
            if (!kkeutnam) {
                kkeutnam = true
                synchronized(jamulsoe) { hanJang = null }
                if (m.isNotEmpty()) bangeum(m)
                dap(if (m.isEmpty()) "지금은 알아볼 만한 것이 없습니다. 폰을 조금 움직여 주십시오." else m)
            }
        }
        synchronized(jamulsoe) {
            hanJang = { j ->
                val saek = JipyeSaek.saekSem(j)
                Hanmadi.hanBeon(j) { h0, geul ->
                    val m = ArrayList<String>()
                    var h = h0
                    // 글이 적힌 흰 종이를 하늘·구름·눈으로 잘못 보는 일이 있어, 글이 읽히면 그 말은 뺌
                    if (geul.isNotEmpty() && listOf("하늘", "구름", "눈").any { h.contains(it) }) h = ""
                    if (h.isNotEmpty()) m.add(h)
                    if (saek != null && !saek.second) m.add("가운데 색은 ${saek.first}")
                    if (geul.isNotEmpty()) m.add("글자는 " + geul.take(8).joinToString(", "))
                    naegi(if (m.isEmpty()) "" else m.joinToString(". ") + ".")
                }
            }
        }
        main.postDelayed({ naegi("") }, 6000)
    }

    // MARK: 말로 — z 는 띄어쓰기를 뺀 말. 카메라 눈의 말이면 참

    fun malMyeong(a: GilnunActivity?, z: String, dap: (String, Boolean) -> Unit): Boolean {
        val kkeum = listOf("그만", "멈춰", "꺼", "끄기", "감아").any { z.contains(it) }
        val nun = z.contains("카메라눈") && !z.contains("말소리")
        if ((nun && kkeum) || nunGamaMal(z)) {
            val ys = kyeojim
            TonghwaDwi.chwiso()
            kkeugi(false)
            dap(if (ys) "카메라 눈을 감았습니다." else "카메라 눈은 꺼져 있습니다.", false); return true
        }
        // 2.515.0 (261223-A143, 이사장님 12-23 14시 44분 메타 안경 시험, 아이폰과 같음) 전체 읽기 — 「전체 읽어 줘」, 모으는 중의 「다 봤어」·「읽어 줘」, 긴 글의 「나머지 읽어 줘」
        // 2.515.0 (261223-A143, 이사장님 12-23 15시 2분, 아이폰과 같음) 공간 보기 — 「여기 어떤 곳이야」, 「공간 설명해 줘」, 도시는 중의 「다 돌았어」
        val gb = GongganBogi
        if (gb.dolgo && z.length <= 12 && (z.contains("다돌") || z.contains("다봤"))) { dap("", false); gb.kkeutnaegi(); return true }
        if (gb.mal(z)) {
            if (kyeojim) { dap("", false); gb.sijak() } else { gb.yeyak = true; chaek = false; yeolgi(a, dap) }
            return true
        }
        // 2.515.0 (261223-A143, 이사장님 12-23 15시 2분, 아이폰과 같음) 멀리·가까이·넓게·좁게 — 카메라 눈이 꺼져 있으면 켜면서
        neolbiMal(z)?.let { n ->
            Kamera.neolbiBakkugi(n, kyeojim)
            if (kyeojim) dap("", false) else { chaek = false; gwansim = Gwansim.MODU; malroJeonghaem = true; yeolgi(a, dap) }
            return true
        }
        // 2.516.12 (이사장님 12-28 10시 41분, 아이폰과 같음) 커서 따라 읽기 — 「커서 따라 읽어 줘」「마우스 따라 읽어 줘」, 끄기는 「커서 그만」·「모두 봐 줘」
        if (KeoseoIlgi.mal(z)) {
            if (kkeum) { if (gwansim == Gwansim.KEOSEO) { gwansim = Gwansim.MODU; chaek = false; bakkwieosseum() }; dap("커서 따라 읽기를 껐습니다.", false); return true }
            if (kyeojim && gwansim == Gwansim.KEOSEO && z.contains("찾")) { KeoseoIlgi.dasiChatgi(); dap("", false); return true }   // 2.516.19
            if (kyeojim) { gwansimBakkugi(a, Gwansim.KEOSEO); dap("", false) } else { chaek = false; gwansim = Gwansim.KEOSEO; malroJeonghaem = true; yeolgi(a, dap) }
            return true
        }
        if (gwansim == Gwansim.KEOSEO && kyeojim && ilgiMal(z)) { KeoseoIlgi.dasiIlgi(); dap("", false); return true }
        val jc = JeoncheIlgi
        if (jc.moeuneun && z.length <= 12 && (z.contains("다봤") || z.contains("읽어"))) { dap("", false); jc.kkeutnaegi(); return true }
        if (z.contains("나머지읽") || z.contains("나머지도읽")) { dap("", false); jc.daeum(); return true }
        if (jc.mal(z)) {
            if (kyeojim) { dap("", false); jc.sijak() } else { jc.yeyak = true; chaek = false; yeolgi(a, dap) }
            return true
        }
        // 2.514.0 (아이폰과 같음) 「읽어」만 하셔도 앞의 글을 모두 읽음
        if (ilgiMal(z)) {
            if (kyeojim) { geulIlgeo { m -> dap(m, false) }; return true }   // 2.516.10 (아이폰과 같음) 대답은 말씀에 대한 대답으로
            if (Hanmadi.kyeojim || SaramGamji.kyeojim || SangpumIlgi.kyeojim || JipyeSaek.kyeojim) { chaek = false; gwansim = Gwansim.GEUL; malroJeonghaem = true; yeolgi(a, dap); return true }
        }
        if (z.contains("책읽기")) {
            if (kkeum) { chaekBakkugi(false); dap("", false) } else { chaek = true; yeolgi(a, dap) }
            return true
        }
        // 2.512.0 「보고 있어」(아이폰과 같음)
        // 2.514.0 (아이폰과 같음) 「뭐가 보이니」 — 꺼져 있으면 바로 켬
        if (!kyeojim && z.length <= 12 && (z.contains("뭐가보이") || z.contains("무엇이보이"))) { chaek = false; gwansim = Gwansim.MODU; malroJeonghaem = true; yeolgi(a, dap); return true }
        if (z.length <= 12 && listOf("보고있", "보이니", "보이냐", "잘보여", "보고는있", "보는중").any { z.contains(it) }) {
            if (!kyeojim) { dap("카메라 눈은 꺼져 있습니다. 보는 대로 알려 줘라고 하시면 켭니다.", false); return true }
            jigeumBoda { m -> dap("", false); Sori.mal("네, 보고 있습니다. $m") }
            return true
        }
        if (nun || boneunDaero(z)) { chaek = false; gwansim = malGwansim(z) ?: Gwansim.MODU; malroJeonghaem = true; yeolgi(a, dap); return true }
        // 2.516.17 할일장 43 ② 「화각 재 줘」(아이폰과 같음) — 재는 중 「그만」이면 멈춤
        if (HwagakJaegi.kyeojim && z.length <= 8 && listOf("그만", "취소", "멈춰").any { z.contains(it) }) { dap("", false); HwagakJaegi.kkeut("화각 재기를 그만둡니다."); return true }
        if (HwagakJaegi.mal(z)) {
            val c = a ?: return false
            dap("", false)
            if (!kyeojim) { chaek = false; gwansim = Gwansim.MODU; malroJeonghaem = true; yeolgi(a) { _, _ -> } }
            HwagakJaegi.sijak(c)
            return true
        }
        if (!kyeojim && z.length <= 14 && listOf("자세히봐", "자세히보여", "자세히알려", "자세히말해", "자세하게봐", "자세하게알려").any { z.contains(it) }) {
            // 2.516.17 (이사장님 12-28 22시 23분 직접 시험, 아이폰과 같음) 눈이 감겨 있을 때 「자세히 봐 줘」 — 눈을 뜨고 첫 장을 큰 눈이 자세히
            KeunNun.jasehiDaegi(); chaek = false; gwansim = Gwansim.MODU; malroJeonghaem = true; yeolgi(a, dap); return true
        }
        if (!kyeojim) {
            // 2.514.0 (아이폰과 같음) 「뭐가 보여」 — 카메라 눈을 떠서 곧 앞에 있는 것을 말함
            if (listOf("뭐가보여", "무엇이보여", "뭐보여", "이게뭐", "이거뭐").any { z.contains(it) }) { chaek = false; gwansim = Gwansim.MODU; malroJeonghaem = true; yeolgi(a, dap); return true }
            val g = malGwansim(z) ?: return false
            if (g == Gwansim.MODU || listOf("읽", "알려", "봐", "보여").none { z.contains(it) }) return false
            chaek = false; gwansim = g; malroJeonghaem = true; yeolgi(a, dap); return true
        }
        malGwansim(z)?.let { gwansimBakkugi(a, it); dap("", false); return true }
        if (listOf("뭐가보여", "무엇이보여", "뭐보여", "이게뭐", "이거뭐", "앞에뭐", "눈에들어").any { z.contains(it) }) {
            jigeumBoda { m -> dap("", false); Sori.mal(m) }
            return true
        }
        return false
    }

    /** 보는 넓이 말 — z 는 띄어쓰기를 뺀 말(아이폰과 같음) */
    fun neolbiMal(z: String): Kamera.Neolbi? {
        if (z.length > 12) return null
        for ((k, n) in listOf("멀리" to Kamera.Neolbi.MEOLLI, "먼곳" to Kamera.Neolbi.MEOLLI, "먼데" to Kamera.Neolbi.MEOLLI, "가까이" to Kamera.Neolbi.BOTONG, "가깝게" to Kamera.Neolbi.BOTONG,
            "가까운데" to Kamera.Neolbi.BOTONG, "보통으로" to Kamera.Neolbi.BOTONG, "넓게" to Kamera.Neolbi.NEOLGE, "좁게" to Kamera.Neolbi.GAKKAPGE))
            if (z.contains(k + "봐") || z.contains(k + "보") || z.contains(k + "를봐") || z.contains(k + "을봐")) return n
        return null
    }

    private fun malGwansim(z: String): Gwansim? = when {
        z.contains("글자만") || z.contains("글씨만") -> Gwansim.GEUL
        z.contains("사람만") -> Gwansim.SARAM
        z.contains("물건만") || z.contains("상품만") -> Gwansim.MULGEON
        z.contains("모두봐") || z.contains("모두보") || z.contains("다봐") || z.contains("모두알려") -> Gwansim.MODU
        else -> null
    }

    private fun yeolgi(a: GilnunActivity?, dap: (String, Boolean) -> Unit) {
        if (kyeojim) { malroJeonghaem = false; dap("", false); bakkwieosseum(); return }
        // 2.516.19 (할일장 대클 269번, 아이폰과 같음) 길눈이 화면 뒤에 있으면 카메라를 열 수 없음 — 까닭과 하실 일을 말함
        if (a == null || !a.lifecycle.currentState.isAtLeast(androidx.lifecycle.Lifecycle.State.STARTED)) {
            Girok.namgi("nun_dwi_mothaem"); dap("길눈이 화면에 없어 카메라를 켤 수 없습니다. 폰 잠금을 풀고 길눈을 여신 뒤 다시 말씀해 주십시오.", false); return
        }
        dap("", false)   // 카메라가 켜지면 「카메라 눈을 떴습니다」로 알림
        KameraNun.dulreoYeolgi(a, BogiHwamyeon())
    }
}

/** 카메라 눈 화면 — 둘러보기 탭 */
class BogiHwamyeon : KameraHwamyeon("카메라 눈") {
    override val bupum: KameraNunBupum get() = BogiNun
    override fun kyeogi(t: GilnunActivity) = BogiNun.kyeogi(t)

    override fun juljul(t: GilnunActivity): View {
        val b = BogiNun
        val kb = t.danchu(kGeul()) { if (b.kyeojim) b.kkeugi(true) else b.kyeogi(t) }
        // 2.516.10 (이사장님 12-27 21시 45분·48분) 화면에 아무것도 없어 무엇을 보는지 알 수 없던 일 — 보고 있는 장면과 마지막으로 알린 말을 크게
        bogiNeoki(t, kb)
        val mg = t.geul(if (b.majimak.isEmpty()) "" else b.majimak, true)
        mg.textSize = 26f
        mg.setTypeface(mg.typeface, android.graphics.Typeface.BOLD)
        mg.setBackgroundColor(0x40FFD600)
        mg.visibility = if (b.kyeojim && b.majimak.isNotEmpty()) View.VISIBLE else View.GONE
        val mgH = Handler(Looper.getMainLooper())
        val mgR = object : Runnable {
            override fun run() {
                if (!mg.isAttachedToWindow) return
                val m = b.majimak
                if (mg.text.toString() != m) { mg.text = m; mg.contentDescription = "마지막으로 알린 것 — $m" }
                mg.visibility = if (b.kyeojim && m.isNotEmpty()) View.VISIBLE else View.GONE
                mgH.postDelayed(this, 1000)
            }
        }
        mg.addOnAttachStateChangeListener(object : View.OnAttachStateChangeListener {
            override fun onViewAttachedToWindow(x: View) { mgH.removeCallbacks(mgR); mgH.post(mgR) }
            override fun onViewDetachedFromWindow(x: View) { mgH.removeCallbacks(mgR) }
        })
        t.danchu("지금 앞에 무엇이 있는지 모두 듣기") { b.jigeumBoda { Sori.mal(it) } }
        val gdd = t.danchu(ggGeul()) { if (GongganBogi.dolgo) GongganBogi.kkeutnaegi() else if (b.kyeojim) GongganBogi.sijak() else { GongganBogi.yeyak = true; b.kyeogi(t) } }
        val jd = t.danchu(jGeul()) { if (JeoncheIlgi.moeuneun) JeoncheIlgi.kkeutnaegi() else if (b.kyeojim) JeoncheIlgi.sijak() else { JeoncheIlgi.yeyak = true; b.kyeogi(t) } }
        t.danchu("방금 알린 것 다시 듣기") { b.dasiDeutgi() }
        val gd = BogiNun.Gwansim.values().map { g -> g to t.danchu(gGeul(g)) { b.gwansimBakkugi(t, g) } }
        val cb = chaekDanchu(t)
        neolbiDanchu(t)
        b.byeonhwa = {
            if (t.wiHwamyeon === this) {
                fun bakku(d: Button, n: String) { if (d.text.toString() != n) d.text = n }
                bakku(kb, kGeul())
                bakku(jd, jGeul())
                bakku(gdd, ggGeul())
                for ((g, d) in gd) bakku(d, gGeul(g))
                bakku(cb, chaekGeul())
                bogiIeum()   // 2.516.10 켜지면 이 화면의 카메라 화면을 붙임
            }
        }
        malsoriDanchu(t)
        t.geul("한 가지만 자세히 보기")
        t.danchu("즉석 글자 읽기 — 카메라를 대면 글자를 곧바로 읽어 드립니다") { t.yeolgi(GeulIlgiHwamyeon()) }
        t.danchu("가리키고 말하기 — 손가락으로 가리킨 단추의 글자를 읽어 드립니다") { t.yeolgi(GarikiHwamyeon()) }
        t.danchu("사람 감지 — 앞의 사람을 방향과 걸음 수로 알려 드립니다") { t.yeolgi(SaramGamjiHwamyeon()) }
        t.danchu("앞 거리 재기 — 앞의 물건까지 몇 걸음인지 알려 드립니다") { t.yeolgi(ApGeoriHwamyeon()) }   // 2.515.0 (261224-A145)
        t.danchu("상품 바코드 읽기 — 상품을 카메라에 돌려 대면 이름을 읽어 드립니다") { t.yeolgi(SangpumHwamyeon()) }
        t.danchu("지폐와 색깔 알아보기 — 옷과 물건의 색, 지폐가 얼마짜리인지 알려 드립니다") { t.yeolgi(JipyeSaekHwamyeon()) }
        t.danchu("빛 알아보기 — 불이 켜졌는지, 창이 어느 쪽인지 소리 높낮이로 알려 드립니다") { t.yeolgi(BitAlgiHwamyeon()) }
        t.danchu("한마디 설명 — 인터넷 없이 카메라 앞을 한마디로 알려 드립니다") { t.yeolgi(HanmadiHwamyeon()) }
        t.danchu("안면인식 — 카메라 앞의 사람을 알려 드립니다") { t.yeolgi(AnmyeonHwamyeon()) }
        alaDuSil(t, "화면을 여시면 카메라가 바로 켜지고, 폰 뒤쪽 카메라가 향하는 곳의 글자, 사람, 지폐와 카드, 상품 바코드, 물건을 보는 대로 알려 드립니다. 다른 곳을 보셨다가 다시 보시면 또 말합니다. 전체 읽기를 누르시고 책자를 천천히 훑으시면 모아서 처음부터 끝까지 읽어 드립니다. 여러 가지가 함께 보이면 다가오는 사람, 사람, 지폐, 상품, 글자, 물건 차례로 하나씩 말합니다. 글을 읽다가 폰을 다른 곳으로 돌리시면 읽던 글을 멈추고 새로 보이는 것을 알려 드립니다. 글자만, 사람만, 물건만을 누르시면 그것만 알립니다. 책 읽기를 켜시면 글을 끊지 않고 끝까지 읽고, 다 읽으면 다음 쪽으로 넘기시라고 알립니다. 보는 넓이는 누르실 때마다 보통, 좁게, 멀리, 넓게로 바뀝니다. 아래의 한 가지만 자세히 보기에는 가리키고 말하기, 빛 알아보기처럼 따로 쓰시는 기능이 있습니다. 말로는 보는 대로 알려 줘, 글자만 읽어 줘, 사람만 알려 줘, 모두 봐 줘, 뭐가 보여, 책 읽기, 넓게 봐 줘, 카메라 눈 꺼라고 하시면 됩니다. 10분 동안 새로 보이는 것이 없거나 이 화면을 떠나시면 카메라를 끕니다. 사진은 담지도 보내지도 않습니다. 상품 이름을 찾을 때만 바코드 번호를 인터넷으로 보냅니다.") {
            bulbitDanchu(t)
        }
        return kb
    }

    private fun ggGeul() = if (GongganBogi.dolgo) "다 돌았습니다 — 공간 설명 듣기" else "공간 보기 — 한 바퀴 도시면 어느 쪽에 무엇이 있는지 알려 드립니다"
    private fun jGeul() = if (JeoncheIlgi.moeuneun) "다 봤습니다 — 모은 글 읽기" else "전체 읽기 — 책자를 훑으면 모아서 읽어 드립니다"
    private fun kGeul() = if (BogiNun.kyeojim) "멈추기 — 보는 중" else "이어 보기 — 카메라 눈 뜨기"
    private fun gGeul(g: BogiNun.Gwansim) = "보고 싶은 것 ${g.ireum}" + (if (!BogiNun.chaek && BogiNun.gwansim == g) " — 지금 고르심" else "")
}
