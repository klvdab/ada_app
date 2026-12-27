// 안드로이드 자봉 — 긴급통화 받기: 자봉 앱을 길눈님 전화기로 (2.3.0, 빌드 261002-J1 — 아이폰 JabongDaegi.swift 2.1.0과 같은 차례·같은 말·같은 나스 약속)
// ① "함께하겠습니다" 한 번에: 나스 rel.php 에 대기 등록(늘 켜 둠, hangsang=1) + 카메라·마이크·알림 허락(화면이 먼저 여쭘)
// ② 길손님이 도움을 청하면 폰이 일반 전화처럼 "길손님이 도움을 청합니다"를 띄워 울림 — 잠겨 있어도, 다른 앱을 쓰고 있어도. 받으시면 곧바로 통화(JabongTonghwa)
// ③ 다른 길눈님이 먼저 받으면 벨을 멈추고 "다른 분께 연결되었습니다. 감사합니다"
// 대표님 약속: 별명만(실명·전화번호는 화면에 없음), 자원봉사자는 수료 번호로, 해설사는 협회에 등록한 전화번호로 확인만.
//
// ★안드로이드에서 다른 점(한계): 아이폰은 나스 apns.php 가 애플 알림(VoIP)으로 폰을 깨웁니다. 나스에는 아직 구글 알림(FCM) 보내기가 없으므로
//   안드로이드는 알림 칸의 자봉(JabongDaegiService, 앞 서비스)이 떠 있으면서 5초마다 나스 rel.php a=calls&room=all&k=… 로(웹 sw_eyec.js 와 같은 물음, 답은 rows[]: room·taken·gil·where) 나에게 온 부름을 살핍니다
//   (웹 자봉 sw_eyec.js 가 쓰는 것과 같은 물음). 그래서 ①폰을 껐다 켜면 저절로 다시 기다리고(부팅 알림), ②배터리 아끼기에서 자봉을 빼 두셔야
//   화면이 꺼진 뒤에도 늦지 않게 울립니다. 나스에 구글 알림이 붙으면 이 살피기를 걷어 내고 알림으로 바꿉니다.
package kr.or.ada.app.jabong

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.Ringtone
import android.media.RingtoneManager
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import androidx.core.app.NotificationCompat
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.Sori
import org.json.JSONArray
import org.json.JSONObject
import java.util.concurrent.Executors

object JabongDaegi {
    const val REL = "/eyec/rel.php"
    private val main = Handler(Looper.getMainLooper())
    private val il = Executors.newSingleThreadExecutor()
    private var ctx: Context? = null
    private var d: SharedPreferences? = null

    /** 받을 갈래 — 자원봉사자(haebong), 현장영상해설사(haeseolsa) */
    val kind: String get() = d?.getString("jb.daegiKind", "") ?: ""
    val byeol: String get() = d?.getString("jb.daegiByeol", "") ?: ""
    /** 긴급통화 받기를 켜 둠 */
    /** 2.504.0 (261217-A48, 아이폰과 같음) 부름을 건네는 서버가 쉬는 중 */
    @Volatile var seobeoSwim = false
        private set
    val kyeojim: Boolean get() = d?.getBoolean("jb.daegiOn", false) ?: false
    val galraeIreum: String get() = if (kind.isEmpty()) "가족·지인" else if (kind == "haeseolsa") "현장영상해설사" else "자원봉사자"

    // 2.4.0 (261004-G1, 이사장님 승인 2026-10-04) 가족·지인으로 받기(이음 번호)와 긴급통화 받지 않기 — 아이폰 JabongDaegi.swift 2.4.0과 같음
    /** 가족·지인으로 등록된 길손님 이름들 */
    val gajok: List<String> get() = try { val a = JSONArray(d?.getString("jb.gajok", "[]") ?: "[]"); (0 until a.length()).map { a.optString(it) } } catch (e: Exception) { emptyList() }
    /** 그 길손님들이 부르실 내 이름 */
    val gajokIreum: String get() = d?.getString("jb.gajokIreum", "") ?: ""
    // 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 역할마다 따로 — 가족·지인은 언제든, 자원봉사자·해설사는 본인이 정한 요일과 시간에만
    val yGajok: Boolean get() = d?.getBoolean("jb.y.gajok", false) ?: false
    val yHaebong: Boolean get() = d?.getBoolean("jb.y.haebong", false) ?: false
    val yHaeseolsa: Boolean get() = d?.getBoolean("jb.y.haeseolsa", false) ?: false
    /** 월요일부터 일요일까지 0·1 일곱 자 */
    val yoil: String get() = d?.getString("jb.y.yoil", "0000000") ?: "0000000"
    /** 받기 시작·끝(자정부터 분). 같으면 하루 내내 */
    val si: Int get() = d?.getInt("jb.y.si", 540) ?: 540
    val kkeutBun: Int get() = d?.getInt("jb.y.kkeut", 1080) ?: 1080
    /** 지금부터 받기·오늘은 쉬기가 끝나는 때(1970년부터 초) */
    val jigeumKkaji: Long get() = d?.getLong("jb.y.jigeum", 0L) ?: 0L
    val swimKkaji: Long get() = d?.getLong("jb.y.swim", 0L) ?: 0L
    /** 처음 한 번 뜨는 허락 창을 보셨는가 */
    var heorakHam: Boolean
        get() = d?.getBoolean("jb.heorakChang", false) ?: true
        set(v) { d?.edit()?.putBoolean("jb.heorakChang", v)?.apply() }

    /** 예전에 정하신 것을 그대로 옮김 */
    private fun yetgeotOmgigi() {
        val p = d ?: return
        if (p.contains("jb.y.gajok")) return
        val kd = kind; val bam = p.getBoolean("jb.yagan", false)
        p.edit().putBoolean("jb.y.gajok", gajok.isNotEmpty() || gajokGidarim).putBoolean("jb.y.haebong", kd == "haebong").putBoolean("jb.y.haeseolsa", kd == "haeseolsa")
            .putString("jb.y.yoil", if (kd.isEmpty()) "0000000" else "1111111")
            .putInt("jb.y.si", if (kd.isEmpty()) 540 else if (bam) 0 else 420).putInt("jb.y.kkeut", if (kd.isEmpty()) 1080 else if (bam) 0 else 1320).apply()
    }

    val yoilIreum = listOf("월요일", "화요일", "수요일", "목요일", "금요일", "토요일", "일요일")
    fun sigakMal(b: Int): String { val h = b / 60; val m = b % 60; return (if (h < 12) "오전 " else "오후 ") + "${if (h % 12 == 0) 12 else h % 12}시" + if (m > 0) " ${m}분" else "" }
    /** 받을 요일과 시간을 한마디로 */
    fun ttaeMal(): String {
        val l = yoilIreum.filterIndexed { i, _ -> yoil.getOrNull(i) == '1' }
        if (l.isEmpty()) return "받을 요일을 아직 정하지 않아 울리지 않습니다"
        return (if (l.size == 7) "매일" else l.joinToString(", ")) + if (si == kkeutBun) " 하루 내내" else " ${sigakMal(si)}부터 ${if (si > kkeutBun) "다음 날 " else ""}${sigakMal(kkeutBun)}까지"
    }
    /** 긴급통화 받지 않기를 고르심 */
    val geobu: Boolean get() = d?.getBoolean("jb.geobu", false) ?: false
    /** 나스 대기에 올릴 갈래와 이름 — 봉사 역할이 없으면 가족·지인(jiin)으로 */
    private val daegiKind: String get() = if (yHaeseolsa) "haeseolsa" else if (yHaebong) "haebong" else if (yGajok) "jiin" else ""
    private val daegiWho: String get() = byeol.ifEmpty { gajokIreum }
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기·거절 때 나스에 알릴 내 이름 — 아이폰과 같게, 비었으면 "자봉" */
    private val batneunIreum: String get() = daegiWho.ifEmpty { "자봉" }
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 이 폰의 한 폰 표(gd) — 같은 폰의 내 길눈 요청은 울리지 않게 */
    private val naGd: String get() = kr.or.ada.app.gilnun.HanPon.gd(ctx)

    /** 이음 번호로 가족·지인 등록 — 성공하면 null, 안 되면 까닭(카메라·마이크·알림 허락은 화면이 먼저 여쭘) */
    fun gajokDeungrok(beonho: String, ireum: String, kkeut: (String?) -> Unit) {
        val b = beonho.filter { it.isDigit() }
        val nm = ireum.trim()
        if (b.length != 4 && b.length != 3) { kkeut("내 전화번호 뒷자리 4개를 넣어 주십시오."); return }   // 세 자리는 옛 판 길눈이 준 번호
        val dwi = b.length == 4
        if (nm.isEmpty()) { kkeut("길손님이 부르실 내 이름을 적어 주십시오."); return }
        val kk = k
        il.execute {
            val t = JbTongsin.getText("/eyec/jiin.php", if (dwi) mapOf("a" to "ieum4", "dwi" to b, "name" to nm, "k" to kk) else mapOf("a" to "ieum", "beonho" to b, "name" to nm, "k" to kk))
            val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post {
                if (j == null) { kkeut("통신이 닿지 않았습니다. 잠시 뒤 다시 눌러 주십시오."); return@post }
                if (!j.optBoolean("ok", false)) { kkeut(j.optString("error", "").ifEmpty { "등록을 마치지 못했습니다." }); return@post }
                val who = j.optString("who", "").ifEmpty { "길손님" }
                val l = gajok.toMutableList(); if (!dwi && who !in l) l.add(who)
                if (dwi) gajokGidarimNoki(true)
                d?.edit()?.putString("jb.gajok", JSONArray(l).toString())?.putString("jb.gajokIreum", nm)?.putBoolean("jb.y.gajok", true)
                    ?.putBoolean("jb.daegiOn", true)?.putBoolean("jb.geobu", false)?.apply()
                daegiAllim(true) {
                    ctx?.let { JabongDaegiService.kyeogi(it) }
                    Girok.namgi("jabong_gajok", mapOf("android" to true))
                    byeonhwa?.invoke()
                    kkeut(null)
                }
            }
        }
    }

    // MARK: 2.506.0 (261218, 이사장님 승인 12-18 11시 37분, 아이폰과 같음) 길손님의 「예」 기다리기 — 10초마다, 사흘까지
    /** 전화번호 뒷자리로 청해 두고 길손님의 「예」를 기다리는 중 */
    val gajokGidarim: Boolean get() = (d?.getLong("jb.gajokGidarim", 0L) ?: 0L) > 0L
    /** 길손님이 「예」 하셨을 때 화면에 띄울 글 */
    var gajokDoem = ""
        private set
    private var gajokMajimak = 0L

    private fun gajokGidarimNoki(on: Boolean) {
        d?.edit()?.putLong("jb.gajokGidarim", if (on) System.currentTimeMillis() else 0L)?.apply()
        if (on) { gajokDoem = ""; gajokSalpigi() }
    }

    /** 알림 칸의 자봉이 부름을 살필 때 함께 부름 */
    fun gajokSalpigi() {
        if (!gajokGidarim || System.currentTimeMillis() - gajokMajimak < 10_000) return
        gajokMajimak = System.currentTimeMillis()
        val kk = k
        il.execute {
            val t = JbTongsin.getText("/eyec/jiin.php", mapOf("a" to "ieum4_bogi", "k" to kk), 8000)
            val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            if (j == null || !j.optBoolean("ok", false)) return@execute
            val a = j.optJSONArray("who") ?: JSONArray()
            val who = (0 until a.length()).map { a.optString(it) }
            main.post {
                if (!gajokGidarim) return@post
                var sae = who.filter { it !in gajok }
                if (sae.isEmpty() && who.size > (d?.getInt("jb.gajokSu", 0) ?: 0)) sae = listOf(who.last())   // 이름이 같은 두 분
                val e = d?.edit()?.putInt("jb.gajokSu", who.size)
                if (who.isNotEmpty()) e?.putString("jb.gajok", JSONArray(who.distinct()).toString())
                if (j.optInt("gidarim", 0) == 0 || System.currentTimeMillis() - (d?.getLong("jb.gajokGidarim", 0L) ?: 0L) > 259_200_000L) e?.putLong("jb.gajokGidarim", 0L)
                e?.apply()
                if (sae.isNotEmpty()) {
                    gajokDoem = sae.distinct().joinToString(", ") { "$it 님" } + "과 연결되었습니다. 보아드림 서비스를 요청하시면 이 폰이 전화처럼 울립니다."
                    Sori.mal(gajokDoem)
                    Girok.namgi("jabong_gajok_doem", mapOf("android" to true))
                    daegiAllim(kyeojim)
                }
                byeonhwa?.invoke()
            }
        }
    }

    /** 긴급통화 받지 않기 — 대기를 끄고 살피기도 멈춤 */
    fun geobuhagi(kkeut: () -> Unit) {
        daegiAllim(false) {
            d?.edit()?.putBoolean("jb.daegiOn", false)?.putBoolean("jb.geobu", true)?.apply()
            ctx?.let { JabongDaegiService.kkeugi(it) }
            ulimKkeut()
            Girok.namgi("jabong_geobu", mapOf("android" to true))
            byeonhwa?.invoke()
            kkeut()
        }
    }

    /** 이 폰의 대기 열쇠(나스 rel.php 의 k) — 처음 한 번 만들어 둠(아이폰과 같은 꼴, jb + 스무 자) */
    val k: String
        get() {
            val p = d ?: return ""
            val v = p.getString("jb.daegiK", null)
            if (!v.isNullOrEmpty()) return v
            val s = "abcdefghijkmnpqrstuvwxyz23456789"
            val n = "jb" + (0 until 20).map { s.random() }.joinToString("")
            p.edit().putString("jb.daegiK", n).apply()
            return n
        }

    /** 지금 울리는 부름 */
    class Ulim(val room: String, val mok: String, val gal: String, val ttae: Long, val who: String = "")
    var ulim: Ulim? = null
        private set
    /** 형편이 바뀌면 화면이 채움(울림 시작·끝, 받기 켜고 끔) */
    var byeonhwa: (() -> Unit)? = null
    /** 울림을 화면에 띄워 달라고(화면이 채움 — 앱이 앞에 있을 때) */
    var ulimHwamyeon: (() -> Unit)? = null

    private val bon = LinkedHashSet<String>()          // 이미 울렸거나 넘긴 방 — 다시 울리지 않음
    private var salpimR: Runnable? = null
    private var ulimR: Runnable? = null
    private var majimakDaegi = 0L

    fun sijak(c: Context) {
        if (ctx != null) return
        ctx = c.applicationContext
        d = c.applicationContext.getSharedPreferences("jabong", Context.MODE_PRIVATE)
        yetgeotOmgigi()
        kr.or.ada.app.gilnun.IceJuso.sijak(c)
        kr.or.ada.app.gilnun.IceJuso.gaengsin()
        if (kyeojim) {
            daegiAllim(true)   // 켤 때마다 대기를 새로 알림
            JabongDaegiService.kyeogi(c)
        }
    }

    // MARK: 함께하겠습니다 / 잠시 쉬기

    /** 2.508.0 (261218, 이사장님 지시 12-18 14시 41분·승인 14시 44분, 아이폰과 같음) 받을 역할과 시간 저장하기 — 못 한 까닭들(없으면 빈 목록). 확인되지 않은 역할만 꺼지고 나머지는 저장됨 */
    fun jeojang(g: Boolean, hb: Boolean, hs: Boolean, byeol0: String, surye: String, tel: String, y: String, s0: Int, k0: Int, kkeut: (List<String>) -> Unit) {
        val b = byeol0.trim()
        if (!g && !hb && !hs) { geobuhagi { yeokNoki(false, false, false); kkeut(emptyList()) }; return }
        val q = batgiQ(true, g, hb, hs, b, y, s0, k0, jigeumKkaji, swimKkaji)
        q["surye"] = surye; q["tel"] = tel
        il.execute {
            JbTongsin.majimakKod = 0
            val t = JbTongsin.getText(REL, q)
            val swim = t == null && JbTongsin.majimakKod >= 400
            val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post {
                val ye = j?.optJSONObject("yeok")
                if (j == null || !j.optBoolean("ok", false) || ye == null) {
                    kkeut(listOf(if (swim) "보아드림 서비스를 연결하는 협회 서버가 지금 쉬고 있어 저장하지 못했습니다. 점지도 그리기는 그대로 쓰실 수 있습니다." else "통신이 닿지 않아 저장하지 못했습니다. 잠시 뒤 다시 눌러 주십시오."))
                    return@post
                }
                d?.edit()?.putString("jb.daegiByeol", b)?.putString("jb.y.yoil", y)?.putInt("jb.y.si", s0)?.putInt("jb.y.kkeut", k0)?.putBoolean("jb.geobu", false)?.apply()
                seobeoSwim = false
                yeokNoki(ye.optBoolean("gajok"), ye.optBoolean("haebong"), ye.optBoolean("haeseolsa"))
                majimakDaegi = System.currentTimeMillis()
                ctx?.let { if (kyeojim) JabongDaegiService.kyeogi(it) }
                Girok.namgi("jabong_batgi", mapOf("gajok" to yGajok, "haebong" to yHaebong, "haeseolsa" to yHaeseolsa, "yoil" to y.count { it == '1' }, "si" to s0, "kkeut" to k0, "android" to true))
                byeonhwa?.invoke()
                val m = j.optJSONArray("motham")
                kkeut(if (m == null) emptyList() else (0 until m.length()).map { m.optString(it) })
            }
        }
    }

    private fun yeokNoki(g: Boolean, hb: Boolean, hs: Boolean) {
        d?.edit()?.putBoolean("jb.y.gajok", g)?.putBoolean("jb.y.haebong", hb)?.putBoolean("jb.y.haeseolsa", hs)
            ?.putString("jb.daegiKind", if (hs) "haeseolsa" else if (hb) "haebong" else "")?.putBoolean("jb.daegiOn", g || hb || hs)?.apply()
    }

    /** 2.508.0 (이사장님 12-18 14시 50분) 내 봉사 실적 — 서버 실적 장부에서 */
    fun naeSiljeok(kkeut: (String) -> Unit) {
        val kk = k
        il.execute {
            val t = JbTongsin.getText(REL, mapOf("a" to "naesiljeok", "k" to kk))
            val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
            main.post { kkeut(if (j == null) "통신이 닿지 않아 실적을 읽지 못했습니다. 잠시 뒤 다시 눌러 주십시오." else j.optString("mal", "").ifEmpty { j.optString("msg", "실적을 읽지 못했습니다.") }) }
        }
    }

    /** 정한 시간이 아니어도 2시간 동안 받기 */
    fun jigeumBatgi(kkeut: () -> Unit) = ttaeNoki(System.currentTimeMillis() / 1000 + 7200, 0L, kkeut)
    /** 자원봉사·해설 요청만 오늘 자정까지 쉬기 — 가족·지인은 그대로 울림 */
    fun oneulSwigi(kkeut: () -> Unit) {
        val c = java.util.Calendar.getInstance()
        c.add(java.util.Calendar.DAY_OF_YEAR, 1); c.set(java.util.Calendar.HOUR_OF_DAY, 0); c.set(java.util.Calendar.MINUTE, 0); c.set(java.util.Calendar.SECOND, 0)
        ttaeNoki(0L, c.timeInMillis / 1000, kkeut)
    }
    /** 정하신 요일과 시간대로 */
    fun jeonghanDaero(kkeut: () -> Unit) = ttaeNoki(0L, 0L, kkeut)

    private fun ttaeNoki(ji: Long, sw: Long, kkeut: () -> Unit) {
        d?.edit()?.putLong("jb.y.jigeum", ji)?.putLong("jb.y.swim", sw)?.apply()
        Girok.namgi("jabong_ttae", mapOf("jigeum" to (ji > 0), "swim" to (sw > 0), "android" to true))
        daegiAllim(kyeojim) { kkeut() }
    }

    private fun batgiQ(on: Boolean, g: Boolean, hb: Boolean, hs: Boolean, b: String, y: String, s0: Int, k0: Int, ji: Long, sw: Long): HashMap<String, String> {
        fun o(v: Boolean) = if (v) "1" else "0"
        val q = hashMapOf("a" to "batgi", "k" to k, "on" to o(on), "gajok" to o(g), "haebong" to o(hb), "haeseolsa" to o(hs), "who" to b, "whog" to gajokIreum,
            "yoil" to y, "si" to "$s0", "kkeut" to "$k0", "jigeum" to "$ji", "swim" to "$sw")
        val gd0 = naGd; if (gd0.isNotEmpty()) q["gd"] = gd0   // 2.17.0 한 폰 표 — 같은 폰의 내 길눈 요청은 울리지 않게
        return q
    }

    /** 잠시 쉬기(swim=true) / 다시 함께하기(false) */
    fun swigi(swim: Boolean, kkeut: () -> Unit) {
        daegiAllim(!swim) {
            d?.edit()?.putBoolean("jb.daegiOn", !swim)?.apply()
            val c = ctx
            if (c != null) { if (swim) JabongDaegiService.kkeugi(c) else JabongDaegiService.kyeogi(c) }
            if (swim) ulimKkeut()
            byeonhwa?.invoke()
            kkeut()
        }
    }

    private fun daegiAllim(on: Boolean, kkeut: (() -> Unit)? = null) {
        if (daegiKind.isEmpty()) { kkeut?.let { main.post(it) }; return }
        il.execute {
            val q = batgiQ(on, yGajok, yHaebong, yHaeseolsa, byeol, yoil, si, kkeutBun, jigeumKkaji, swimKkaji)
            JbTongsin.majimakKod = 0
            val t0 = JbTongsin.getText(REL, q)
            val s = t0 == null && JbTongsin.majimakKod >= 400
            if (s != seobeoSwim) { seobeoSwim = s; main.post { byeonhwa?.invoke() } }
            if (on) majimakDaegi = System.currentTimeMillis()
            kkeut?.let { main.post(it) }
        }
    }

    // MARK: 부름 살피기 — 알림 칸의 자봉이 5초마다(아이폰은 애플 알림이 깨움)

    @Volatile private var salpineun = false

    fun bureumSalpigi() {
        gajokSalpigi()
        if (!kyeojim || salpineun) return
        // 10분마다 대기를 새로 알림 — 나스가 나를 잊지 않게
        if (System.currentTimeMillis() - majimakDaegi > 10 * 60 * 1000L) daegiAllim(true)
        salpineun = true
        val kk = k
        il.execute {
            val q = hashMapOf("a" to "calls", "room" to "all", "k" to kk)
            val gd0 = naGd; if (gd0.isNotEmpty()) q["gd"] = gd0   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 한 폰 표(나스가 가림)
            val t = JbTongsin.getText(REL, q, 8000)
            main.post {
                salpineun = false
                if (t != null) bureumBatda(t)
            }
        }
    }

    /** a=calls 의 답 — 줄마다 room·galrae·mok·taken. 답 모양이 바뀌어도 견디게 여러 이름을 살핌 */
    private fun bureumBatda(t: String) {
        val l: JSONArray = try {
            val tt = t.trim()
            if (tt.startsWith("[")) JSONArray(tt) else {
                val o = JSONObject(tt)
                o.optJSONArray("calls") ?: o.optJSONArray("list") ?: o.optJSONArray("rows") ?: o.optJSONArray("items") ?: JSONArray()
            }
        } catch (e: Exception) { return }
        for (i in 0 until l.length()) {
            val x = l.optJSONObject(i) ?: continue
            val room = x.optString("room", "")
            if (room.isEmpty()) continue
            if (chamgap(x.opt("taken")) || chamgap(x.opt("takenK")) || chamgap(x.opt("taken_k"))) continue
            if (room in bon) continue
            // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 같은 폰의 내 길눈이 청한 것이면 울리지 않음(나스가 못 가렸을 때를 대비)
            val gd = if (x.isNull("gd")) "" else x.optString("gd", "")
            if (gd.isNotEmpty() && gd == naGd) { bon.add(room); continue }
            // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 통화 중(받기 확인 중 포함)에 온 부름은 말없이 넘기지 않고 나스에 거절로 알림 —
            //   길손님이 1분 30초를 기다리지 않고 곧바로 다른 분께 넘기시게(아이폰과 같음). 지금 내가 받은 그 방이면 보내지 않음
            if (JabongTonghwa.tonghwaJung || batgiRoom.isNotEmpty()) {
                if (room != batgiRoom && room != JabongTonghwa.room) {
                    bon.add(room)
                    geojeolBonaegi(room)
                    Girok.namgi("jabong_bappeum", mapOf("android" to true))
                }
                continue
            }
            if (ulim != null) continue
            val mok = if (x.isNull("mok")) (if (x.isNull("gil")) "" else x.optString("gil", "")) else x.optString("mok", "")
            // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 부르신 분 이름은 아이폰 알림처럼 byeol(나스가 실어 준 길손님 이름)을 먼저,
            //   없으면 who — who 가 기본값 「길눈 이용자」면 「길손님」으로(「길눈 이용자 님이」로 울리던 일)
            val byeol0 = if (x.isNull("byeol")) "" else x.optString("byeol", "").trim()
            val who0 = if (x.isNull("who")) "" else x.optString("who", "").trim()
            val buleun = byeol0.ifEmpty { if (who0 == "길눈 이용자") "" else who0 }
            ulimSijak(room, mok, if (x.isNull("galrae")) "" else x.optString("galrae", ""), buleun)
        }
        // 오래된 방 이름은 덜어 냄
        while (bon.size > 200) bon.remove(bon.first())
    }

    /** taken 이 비었거나 false·0·"" 이면 아직 아무도 안 받음 */
    private fun chamgap(v: Any?): Boolean = when (v) {
        null, JSONObject.NULL -> false
        is Boolean -> v
        is Number -> v.toDouble() != 0.0
        is String -> v.isNotEmpty() && v != "0" && v != "false" && v != "null"
        else -> true
    }

    // MARK: 울림

    private fun ulimSijak(room: String, mok: String, gal: String, who: String = "") {
        val c = ctx ?: return
        bon.add(room)
        val u = Ulim(room, mok, gal, System.currentTimeMillis(), who)
        kr.or.ada.app.gilnun.IceJuso.gaengsin()   // 2.5.0 받기 전에 영상 다리 주소를 새로
        ulim = u
        // 2.32.0 (261024-A28, 이사장님 승인 「4」) 울릴 때 폰이 벨소리·진동·무음 가운데 무엇인지, 벨소리 크기를 함께 남김 — 소리가 안 났다 하시면 까닭을 바로 알게
        val am = c.getSystemService(Context.AUDIO_SERVICE) as? android.media.AudioManager
        val soriMode = when (am?.ringerMode) {
            android.media.AudioManager.RINGER_MODE_SILENT -> "musum"
            android.media.AudioManager.RINGER_MODE_VIBRATE -> "jindong"
            android.media.AudioManager.RINGER_MODE_NORMAL -> "beol"
            else -> ""
        }
        val beolKeugi = try { am?.getStreamVolume(android.media.AudioManager.STREAM_RING) ?: -1 } catch (e: Exception) { -1 }
        Girok.namgi("jabong_ulim", mapOf("gal" to gal, "android" to true, "soriMode" to soriMode, "beolKeugi" to beolKeugi, "baeteori" to JabongDaegiService.baeteoriPulrim(c)))
        JabongUlim.kyeogi(c, gal, who)
        ulimHwamyeon?.invoke()
        byeonhwa?.invoke()
        salpigi(u)
    }

    /** 울리는 동안 2초마다: 다른 분이 받았는지, 길손님이 그만두었는지. 100초 넘게 울리면 멈춤(길손님 쪽 기다림과 같음) — 261019 이사장님 승인 「1」 주석을 실제 100초에 맞춤 */
    private fun salpigi(u: Ulim) {
        salpimR?.let { main.removeCallbacks(it) }
        val r = object : Runnable {
            override fun run() {
                val cur = ulim
                if (cur == null || cur.room != u.room) return
                if (System.currentTimeMillis() - u.ttae > 100000) { ulimKkeut(); return }
                il.execute {
                    val t = JbTongsin.getText(REL, mapOf("a" to "jindo", "room" to u.room), 8000)
                    val j = try { if (t == null) null else JSONObject(t) } catch (e: Exception) { null }
                    main.post {
                        val cc = ulim
                        if (cc == null || cc.room != u.room) return@post
                        if (j != null) {
                            val sal = if (j.has("sal")) j.optBoolean("sal", true) else true
                            val takenK = if (j.isNull("takenK")) "" else j.optString("takenK", "")
                            val gd = if (j.isNull("gd")) "" else j.optString("gd", "")
                            if (gd.isNotEmpty() && gd == naGd) {
                                ulimKkeut()   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 이 폰의 길눈이 청한 것 — 말없이 멈춤
                                return@post
                            } else if (takenK.isNotEmpty() && takenK != k) {
                                ulimKkeut()
                                Sori.mal("다른 분께 연결되었습니다. 감사합니다.")
                                return@post
                            } else if (!sal) {
                                ulimKkeut()
                                return@post
                            }
                        }
                        main.postDelayed(this, 2000)
                    }
                }
            }
        }
        salpimR = r
        main.postDelayed(r, 2000)
    }

    private fun ulimKkeut() {
        salpimR?.let { main.removeCallbacks(it) }
        salpimR = null
        ulim = null
        ctx?.let { JabongUlim.kkeugi(it) }
        byeonhwa?.invoke()
    }

    /** 받기 — 나스에 내가 받았다고(take). 다른 분이 먼저 받으셨으면 그렇다고 */
    fun batgi() {
        val u = ulim ?: return
        salpimR?.let { main.removeCallbacks(it) }
        salpimR = null
        ulim = null
        ctx?.let { JabongUlim.kkeugi(it) }
        val by = batneunIreum   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09)
        val kk = k
        batgiRoom = u.room   // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기 확인 중 — 그동안은 통화 중과 같게 봄
        il.execute {
            // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기 다툼 — 내 것임이 확인될 때만 통화를 엶.
            //   진 쪽이 통화를 열었다가 닫으며 보낸 끊기 신호가 진짜 통화를 끊던 일(아이폰과 같음)
            val g = batgiDatum(u.room, by, kk)
            main.post {
                if (batgiRoom == u.room) batgiRoom = ""
                if (g != BatgiGyeolgwa.NAE) {
                    // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 확인하지 못했으면(받기 답을 잃었을 수 있음) 나스에 받기를 놓아 줌(a=geojeol) —
                    //   길손님이 40초를 기다리지 않게(아이폰과 같음)
                    if (g == BatgiGyeolgwa.MOTHAM) geojeolBonaegi(u.room)
                    Sori.mal(if (g == BatgiGyeolgwa.NAM) "다른 분이 먼저 받으셨습니다." else "연결되지 않았습니다.")
                    Girok.namgi("jabong_batgi_jim", mapOf("g" to (if (g == BatgiGyeolgwa.NAM) "nam" else "motham"), "android" to true))
                    byeonhwa?.invoke()
                    return@post
                }
                val c = ctx
                if (c != null) JabongTonghwa.sijak(c, u.room, u.mok)
                Girok.namgi("jabong_batum", mapOf("android" to true))
                byeonhwa?.invoke()
            }
        }
    }

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기 다툼의 결과 — 내 것, 다른 분 것, 확인하지 못함(통신·방 없음) */
    private enum class BatgiGyeolgwa { NAE, NAM, MOTHAM }

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) a=take 를 보내고(답이 없으면 한 번 더), 답으로 내 것임이 분명하지 않으면
     *  a=jindo(&k=내 열쇠)로 takenK 가 내 열쇠인지 확인함(두 번까지). 일하는 줄에서만 부름(아이폰 batgiDatum 과 같음) */
    private fun batgiDatum(room: String, by: String, kk: String): BatgiGyeolgwa {
        // 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 모두 합쳐 8초 안에 — 받기를 누르고 오래 기다리지 않게(아이폰과 같음)
        val handoTtae = System.currentTimeMillis() + BATGI_HANDO
        val q = mapOf("a" to "take", "room" to room, "who" to by, "k" to kk)
        val j = relJson(q, handoTtae) ?: relJson(q, handoTtae)
        if (j != null) {
            if (j.has("ok") && !j.optBoolean("ok", true)) return BatgiGyeolgwa.NAM
            val tk = (if (!j.isNull("takenK")) j.optString("takenK", "") else if (!j.isNull("taken_k")) j.optString("taken_k", "") else "").trim()
            if (tk.isNotEmpty()) return if (tk == kk) BatgiGyeolgwa.NAE else BatgiGyeolgwa.NAM
        }
        repeat(2) {
            val jj = relJson(mapOf("a" to "jindo", "room" to room, "k" to kk), handoTtae)
            if (jj != null) {
                val tk = (if (jj.isNull("takenK")) "" else jj.optString("takenK", "")).trim()
                return when {
                    tk == kk -> BatgiGyeolgwa.NAE
                    tk.isEmpty() -> BatgiGyeolgwa.MOTHAM
                    else -> BatgiGyeolgwa.NAM
                }
            }
        }
        return BatgiGyeolgwa.MOTHAM
    }

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기 확인 한도(밀리초) */
    private const val BATGI_HANDO = 8000L
    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 받기 확인 중인 방(빈 글이면 없음) — 일하는 줄과 화면 줄이 함께 봄 */
    @Volatile private var batgiRoom = ""

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 한도 시각을 넘기지 않게 — 잇기·읽기를 합쳐 남은 시간 안에 끝나도록 한 번에 나누어 기다림 */
    private fun relJson(q: Map<String, String>, handoTtae: Long): JSONObject? {
        val namun = handoTtae - System.currentTimeMillis()
        if (namun < 300) return null
        val t = JbTongsin.getText(REL, q, minOf(2500L, namun / 2).toInt()) ?: return null
        return try { JSONObject(t) } catch (e: Exception) { null }
    }

    /** 2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 나스에 거절을 알림(a=geojeol) — 받기를 놓아 주거나, 통화 중에 온 부름을 넘김 */
    private fun geojeolBonaegi(room: String) {
        if (room.isEmpty()) return
        val q = mapOf("a" to "geojeol", "room" to room, "k" to k, "who" to batneunIreum)
        il.execute { JbTongsin.getText(REL, q) }
    }

    /** 거절 — 이 부름은 울리지 않음(다른 길눈님은 그대로 울림).
     *  2.17.0 (261009-A13, 이사장님 승인 2026-10-09) 나스에 거절을 알림(a=geojeol) — 길손님이 1분 30초를 기다리지 않게 */
    fun geojeol() {
        val u = ulim ?: return
        Girok.namgi("jabong_geojeol", mapOf("android" to true))
        ulimKkeut()
        val q = mapOf("a" to "geojeol", "room" to u.room, "k" to k, "who" to batneunIreum)
        il.execute { JbTongsin.getText(REL, q) }
    }
}

/** 전화처럼 울리기 — 벨소리·진동·잠긴 화면 위에 뜨는 알림(받기·거절 단추). 아이폰 CallKit 자리 */
object JabongUlim {
    private const val CH = "jabong_ulim"
    private const val BEONHO = 31
    const val BATGI = "kr.or.ada.jabong.BATGI"
    const val ULIM = "kr.or.ada.jabong.ULIM"
    const val GEOJEOL = "kr.or.ada.jabong.GEOJEOL"
    private var beul: Ringtone? = null
    private var jindongi: Vibrator? = null

    @Suppress("DEPRECATION")
    /** 2.4.0 울림 제목 — 가족·지인 부름이면 부르신 길손님 이름 */
    fun jemok(gal: String, who: String): String = when {
        gal == "jiin" -> if (who.isEmpty()) "길손님이 화상통화를 요청합니다" else "$who 님이 화상통화를 요청합니다"
        gal == "haeseolsa" -> "길손님이 현장영상해설사를 청합니다"
        else -> "길손님이 도움을 청합니다"
    }

    fun kyeogi(c: Context, gal: String, who: String = "") {
        val jemok = jemok(gal, who)
        val nm = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) {
            val ch = NotificationChannel(CH, "자봉 보아드림 서비스 울림", NotificationManager.IMPORTANCE_HIGH)
            ch.setSound(null, null)          // 벨소리는 따로 냄(겹치지 않게)
            ch.enableVibration(false)
            ch.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            nm.createNotificationChannel(ch)
        }
        val gi = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        val ulimI = Intent(c, JabongActivity::class.java).setAction(ULIM).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val batgiI = Intent(c, JabongActivity::class.java).setAction(BATGI).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        val geojeolI = Intent(c, JabongDaegiService::class.java).setAction(GEOJEOL)
        val n = NotificationCompat.Builder(c, CH)
            .setSmallIcon(android.R.drawable.sym_call_incoming)
            .setContentTitle(jemok)
            .setContentText("받기를 누르시면 곧바로 길손님 카메라 화면과 말소리가 이어집니다")
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setTimeoutAfter(100000)
            .setContentIntent(PendingIntent.getActivity(c, 1, ulimI, gi))
            .setFullScreenIntent(PendingIntent.getActivity(c, 2, ulimI, gi), true)
            .addAction(android.R.drawable.sym_action_call, "받기", PendingIntent.getActivity(c, 3, batgiI, gi))
            .addAction(android.R.drawable.ic_menu_close_clear_cancel, "거절", PendingIntent.getService(c, 4, geojeolI, gi))
            .build()
        try { nm.notify(BEONHO, n) } catch (e: Exception) { Girok.namgi("jabong_ulim_oryu", mapOf("e" to (e.message ?: ""))) }
        // 벨소리 — 폰의 전화 벨소리를 전화 소리 자리로 되풀이
        try {
            beul?.stop()
            val r = RingtoneManager.getRingtone(c, RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE))
            if (r != null) {
                r.audioAttributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION_RINGTONE)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                if (Build.VERSION.SDK_INT >= 28) r.isLooping = true
                r.play()
            }
            beul = r
        } catch (e: Exception) {}
        // 진동 — 1초 떨고 1초 쉼을 되풀이
        try {
            val v: Vibrator? = if (Build.VERSION.SDK_INT >= 31)
                (c.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager)?.defaultVibrator
            else c.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            val gil = longArrayOf(0, 1000, 1000)
            if (Build.VERSION.SDK_INT >= 26) v?.vibrate(VibrationEffect.createWaveform(gil, 0)) else v?.vibrate(gil, 0)
            jindongi = v
        } catch (e: Exception) {}
    }

    fun kkeugi(c: Context) {
        try { beul?.stop() } catch (e: Exception) {}
        beul = null
        try { jindongi?.cancel() } catch (e: Exception) {}
        jindongi = null
        try { (c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(BEONHO) } catch (e: Exception) {}
    }
}

/** 긴급통화를 기다리는 알림 칸의 자봉 — 5초마다 나에게 온 부름을 살핌(아이폰은 애플 알림이 깨우므로 이 일이 없음) */
class JabongDaegiService : Service() {
    private val main = Handler(Looper.getMainLooper())
    private var jamsoe: PowerManager.WakeLock? = null
    private val salpim = object : Runnable {
        override fun run() {
            if (!JabongDaegi.kyeojim) { stopSelf(); return }
            jamsoeIeum()
            JabongDaegi.bureumSalpigi()
            main.postDelayed(this, 5000)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        JabongBonche.sijak(this)
        if (intent?.action == JabongUlim.GEOJEOL) {
            JabongDaegi.geojeol()
            if (!JabongDaegi.kyeojim) { stopSelf(); return START_NOT_STICKY }
        }
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= 26) nm.createNotificationChannel(NotificationChannel("jabong_daegi", "자봉 보아드림 받기", NotificationManager.IMPORTANCE_LOW))
        val yeolgi = PendingIntent.getActivity(this, 5, Intent(this, JabongActivity::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        @Suppress("DEPRECATION")
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, "jabong_daegi") else Notification.Builder(this)
        val n = b.setContentTitle("자봉 — 보아드림 서비스를 받고 있습니다")
            .setContentText("길손님이 도움을 청하면 전화처럼 울립니다")
            .setSmallIcon(android.R.drawable.sym_call_incoming)
            .setContentIntent(yeolgi).setOngoing(true).build()
        try {
            // 2.516.10 (이사장님 12-27 21시 45분) 통화 중에는 마이크도 씀으로 밝힘 — 지도 앱을 열어 자봉이 뒤로 가도 받는 분 목소리가 이어지게
            val maik = tonghwaMaik && androidx.core.content.ContextCompat.checkSelfPermission(this, android.Manifest.permission.RECORD_AUDIO) == android.content.pm.PackageManager.PERMISSION_GRANTED
            if (Build.VERSION.SDK_INT >= 34) startForeground(3, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE or (if (maik) ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE else 0))
            else if (Build.VERSION.SDK_INT >= 30 && maik) startForeground(3, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
            else startForeground(3, n)
            if (intent?.action == TONGHWA) Girok.namgi("jb_tonghwa_maik", mapOf("on" to tonghwaMaik, "maik" to maik))
        } catch (e: Exception) {
            Girok.namgi("jb_daegi_service", mapOf("ok" to false, "e" to (e.message ?: "")))
            stopSelf()
            return START_NOT_STICKY
        }
        if (!JabongDaegi.kyeojim) { stopSelf(); return START_NOT_STICKY }
        main.removeCallbacks(salpim)
        main.post(salpim)
        // 2.32.0 (261024-A28, 이사장님 승인 「4」) 기다림이 언제 시작했는지와 배터리 제한에서 빠졌는지를 남김, 15분마다 살펴 꺼졌으면 다시 켬
        Girok.namgi("jb_daegi_sijak", mapOf("baeteori" to baeteoriPulrim(this), "dasi" to (intent?.action == SALPIM)))
        salpimGeolgi(this)
        return START_STICKY
    }

    /** 2.32.0 최근 앱 목록에서 자봉을 밀어 닫으셔도 긴급통화 기다림은 이어 감 */
    override fun onTaskRemoved(rootIntent: Intent?) {
        Girok.namgi("jb_daegi_milrim", mapOf("kyeojim" to JabongDaegi.kyeojim))
        Girok.jeojang()
        if (JabongDaegi.kyeojim) kyeogi(applicationContext)
        super.onTaskRemoved(rootIntent)
    }

    /** 화면이 꺼져도 살피기가 잠들지 않게 — 10분짜리 잠금을 살필 때마다 이어 붙임 */
    private fun jamsoeIeum() {
        try {
            val j = jamsoe ?: (getSystemService(Context.POWER_SERVICE) as PowerManager)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "jabong:daegi").also { it.setReferenceCounted(false); jamsoe = it }
            j.acquire(10 * 60 * 1000L)
        } catch (e: Exception) {}
    }

    override fun onDestroy() {
        // 2.32.0 기다림이 꺼진 때를 남김 — 받기를 끄셨는지(kyeojim false), 폰이 끈 것인지(true) 가릴 수 있게
        Girok.namgi("jb_daegi_kkeutnam", mapOf("kyeojim" to JabongDaegi.kyeojim, "baeteori" to baeteoriPulrim(this)))
        Girok.jeojang()
        main.removeCallbacks(salpim)
        try { jamsoe?.takeIf { it.isHeld }?.release() } catch (e: Exception) {}
        jamsoe = null
        super.onDestroy()
    }

    companion object {
        const val SALPIM = "kr.or.ada.jabong.SALPIM"
        const val TONGHWA = "kr.or.ada.jabong.TONGHWA"
        @Volatile var tonghwaMaik = false
        /** 2.516.10 통화 시작·끝 — 기다림 일꾼을 「마이크 씀」으로 다시 밝히거나 되돌림(앱이 앞에 있을 때 부름) */
        fun tonghwa(c: Context, on: Boolean) {
            tonghwaMaik = on
            if (!JabongDaegi.kyeojim && !on) return
            try {
                val i = Intent(c, JabongDaegiService::class.java).setAction(TONGHWA)
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (e: Exception) { Girok.namgi("jb_tonghwa_maik", mapOf("ok" to false, "e" to (e.message ?: ""))) }
        }

        /** 배터리 사용 제한에서 빠졌는지(제한 없음이면 true) */
        fun baeteoriPulrim(c: Context): Boolean = try {
            (c.getSystemService(Context.POWER_SERVICE) as PowerManager).isIgnoringBatteryOptimizations(c.packageName)
        } catch (e: Exception) { false }

        /** 2.32.0 15분마다 자봉을 깨워, 긴급통화 받기를 켜 두셨는데 기다림이 꺼져 있으면 다시 켬 */
        fun salpimGeolgi(c: Context) {
            try {
                val am = c.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
                val pi = PendingIntent.getBroadcast(c, 41, Intent(c, JabongBootReceiver::class.java).setAction(SALPIM),
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
                am.setInexactRepeating(android.app.AlarmManager.ELAPSED_REALTIME_WAKEUP,
                    android.os.SystemClock.elapsedRealtime() + 15 * 60 * 1000L, android.app.AlarmManager.INTERVAL_FIFTEEN_MINUTES, pi)
            } catch (e: Exception) { Girok.namgi("jb_salpim_oryu", mapOf("e" to (e.message ?: ""))) }
        }

        fun kyeogi(c: Context) {
            try {
                val i = Intent(c, JabongDaegiService::class.java)
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(i) else c.startService(i)
            } catch (e: Exception) { Girok.namgi("jb_daegi_service", mapOf("ok" to false, "kyeogi" to (e.message ?: ""))) }
        }
        fun kkeugi(c: Context) { try { c.stopService(Intent(c, JabongDaegiService::class.java)) } catch (e: Exception) {} }
    }
}

/** 폰을 껐다 켜면 — 긴급통화 받기를 켜 두셨으면 알림 칸의 자봉이 다시 기다림 */
class JabongBootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.action != Intent.ACTION_BOOT_COMPLETED && i.action != Intent.ACTION_MY_PACKAGE_REPLACED && i.action != JabongDaegiService.SALPIM) return
        JabongBonche.sijak(c)
        // 2.32.0 (261024-A28) 15분 살핌 — 받기를 켜 두셨으면 기다림을 다시 켬(이미 돌고 있으면 그대로 이어 감)
        if (i.action == JabongDaegiService.SALPIM && JabongDaegi.kyeojim) {
            try {
                val s = Intent(c, JabongDaegiService::class.java).setAction(JabongDaegiService.SALPIM)
                if (Build.VERSION.SDK_INT >= 26) c.startForegroundService(s) else c.startService(s)
            } catch (e: Exception) { Girok.namgi("jb_daegi_service", mapOf("ok" to false, "salpim" to (e.message ?: ""))) }
        }
    }
}
