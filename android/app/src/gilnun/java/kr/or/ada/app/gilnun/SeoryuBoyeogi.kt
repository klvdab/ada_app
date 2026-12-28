package kr.or.ada.app.gilnun

// 2.515.0 (261222-A141, 이사장님 12-22 13시 23분 발안·승인 「그래 그렇게 넣도록해야하고」, 13시 31분 「좋아」) — 아이폰 SeoryuBoyeogi.swift 와 같음
//   ① 「복지카드 보여 줘」·「주민등록증 보여 줘」 — 담아 둔 서류를 화면 가득, 가장 밝게, 화면 꺼짐 없이. 앞뒷면 바꾸기, 닫으면 밝기 되돌림
//   ② 중요 번호 적어 두기 — 주민등록번호, 복지카드 번호, 결제 카드(이름·번호·유효기간). 키스토어 AES로 잠가 폰 안(백업 밖)에만.
//      보거나 읽기 전에 지문·얼굴·화면 잠금 확인. (13시 51분 이사장님 「할 수는 있게해 줘야 복지지」) 카드 뒷면 세 자리·비밀번호·메모 칸도 둠 —
//      찾아 들을 때만 쓰고 예매 채우기·보내기·기록 같은 자동 진행에는 절대 넣지 않음. 말로 읽을 때마다 본인 확인

import android.app.Activity
import android.app.Dialog
import android.app.KeyguardManager
import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Matrix
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.CancellationSignal
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import android.util.TypedValue
import android.view.Gravity
import android.view.ViewGroup
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.TextView
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

// MARK: 크게 보여 주기

internal class BoyeoJul(val ireum: String, val ap: String, val dwi: String?)

internal object NnSeoryuBoyeogi {
    /** (부르는 이름, 앞 열쇠, 뒤 열쇠, 부르는 말) */
    private val mukkeum: List<Triple<String, Pair<String, String?>, List<String>>> = listOf(
        Triple("복지카드", "bokji_ap" to "bokji_dwi", listOf("복지카드", "장애인카드", "장애인증", "장애인등록증", "복지증")),
        Triple("주민등록증", "jumin_ap" to "jumin_dwi", listOf("주민등록증", "주민증")),
        Triple("운전면허증", "myeonheo_ap" to "myeonheo_dwi", listOf("운전면허증", "면허증")),
        Triple("장애정도 결정 통지서", "jangae" to null, listOf("장애정도결정통지서", "장애정도통지서", "결정통지서", "통지서")),
        Triple("자격증", "jagyeok" to null, listOf("자격증")),
        Triple("증명서", "jeungmyeong" to null, listOf("증명서")),
        Triple("신분증", "sinbun" to null, listOf("신분증")))
    private val geubakDeul = listOf("geubak", "geubak2", "geubak3")

    fun damgin(c: Context): List<BoyeoJul> {
        val r = ArrayList<BoyeoJul>()
        for ((nm, kk, _) in mukkeum) {
            val a = NnSeoryuham.itna(c, kk.first)
            val d = kk.second?.let { NnSeoryuham.itna(c, it) } ?: false
            if (a) r.add(BoyeoJul(nm, kk.first, if (d) kk.second else null))
            else if (d) r.add(BoyeoJul(nm, kk.second!!, null))
        }
        for (k in geubakDeul) if (NnSeoryuham.itna(c, k)) r.add(BoyeoJul(NnSeoryuham.ireum(c, k), k, null))
        return r
    }

    /** z는 띄어쓰기를 뺀 말. (찾은 서류, 찾았으나 담지 않은 갈래 이름) */
    fun chatgi(c: Context, z: String): Pair<BoyeoJul?, String?> {
        val dam = damgin(c)
        for (k in geubakDeul) {
            val b = NnSeoryuham.butinIreum(c, k).replace(" ", "")
            if (b.length >= 2 && z.contains(b)) dam.firstOrNull { it.ap == k }?.let { return it to null }
        }
        for ((nm, _, mal) in mukkeum) {
            if (mal.none { z.contains(it) }) continue
            dam.firstOrNull { it.ireum == nm }?.let { return it to null }
            if (nm == "신분증") dam.firstOrNull { it.ireum in listOf("주민등록증", "운전면허증", "복지카드") }?.let { return it to null }
            dam.firstOrNull { it.ap.startsWith("geubak") && it.ireum.contains(nm) }?.let { return it to null }
            return null to nm
        }
        return null to null
    }

    fun mukkeumMal(z: String) = mukkeum.any { m -> m.third.any { z.contains(it) } }

    // 지금 띄운 창
    private var chang: Dialog? = null
    private var jul: BoyeoJul? = null
    private var dwiMyeon = false
    private var geurim: ImageView? = null
    private var bakkuDanchu: Button? = null
    val itda: Boolean get() = chang?.isShowing == true
    val dwiItda: Boolean get() = jul?.dwi != null

    fun boyeo(a: Activity, j: BoyeoJul) {
        datgi(false)
        jul = j; dwiMyeon = false
        val d = Dialog(a, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
        val dp = { v: Int -> TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), a.resources.displayMetrics).toInt() }
        val bon = LinearLayout(a).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(Color.BLACK) }
        val wi = LinearLayout(a).apply { orientation = LinearLayout.HORIZONTAL; setPadding(dp(10), dp(6), dp(10), dp(6)) }
        fun danchu(geul: String, f: () -> Unit) = Button(a).apply {
            text = geul; textSize = 22f; setTextColor(Color.WHITE); setBackgroundColor(Color.rgb(80, 80, 80)); isAllCaps = false
            minHeight = dp(52); setPadding(dp(16), 0, dp(16), 0); setOnClickListener { f() }
        }
        wi.addView(danchu("닫기") { datgi(true) })
        wi.addView(android.view.View(a), LinearLayout.LayoutParams(0, 1, 1f))
        if (j.dwi != null) { val b = danchu("뒷면 보기") { dwijipgi() }; bakkuDanchu = b; wi.addView(b) }
        bon.addView(wi, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        val iv = ImageView(a).apply {
            scaleType = ImageView.ScaleType.FIT_CENTER
            setBackgroundColor(Color.BLACK)
            setOnClickListener { if (jul?.dwi != null) dwijipgi() }
        }
        geurim = iv
        bon.addView(FrameLayout(a).apply { addView(iv, FrameLayout.LayoutParams(-1, -1, Gravity.CENTER)) },
            LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        d.setContentView(bon)
        d.window?.let { w ->
            w.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            val lp = w.attributes; lp.screenBrightness = 1f; w.attributes = lp   // 이 창이 떠 있는 동안만 가장 밝게 — 닫으면 저절로 되돌아감
        }
        d.setOnDismissListener { if (chang === d) { chang = null; jul = null; geurim = null; bakkuDanchu = null } }
        chang = d
        geurimNoki(a)
        d.show()
        val myeon = if (j.dwi != null) " 앞면" else ""
        val dwiMal = if (j.dwi != null) " 화면을 누르시거나 뒷면이라고 하시면 뒷면을 보여 드립니다." else ""
        Sori.mal("${j.ireum}$myeon${NnTossi.eul(j.ireum + myeon)} 화면에 크게 띄웠습니다. 폰을 옆으로 눕혀 상대분께 보여 주십시오.$dwiMal 다 보여 주셨으면 닫기를 누르십시오.")
        Girok.namgi("seoryu_boyeo", mapOf("ireum" to j.ireum))
    }

    private fun geurimNoki(c: Context) {
        val j = jul ?: return
        val iv = geurim ?: return
        val k = (if (dwiMyeon) j.dwi else null) ?: j.ap
        val bm0 = try { BitmapFactory.decodeFile(NnSeoryuham.pail(c, k).path) } catch (e: Exception) { null }
        if (bm0 == null) { iv.setImageDrawable(null); iv.contentDescription = "사진을 열지 못했습니다."; return }
        // 길눈 화면은 세로로만 서므로 가로로 긴 카드는 90도 돌려 화면을 가득 채움(아이폰과 같음)
        val serom = c.resources.configuration.orientation != Configuration.ORIENTATION_LANDSCAPE
        val bm: Bitmap = if (serom && bm0.width > bm0.height) Bitmap.createBitmap(bm0, 0, 0, bm0.width, bm0.height, Matrix().apply { postRotate(90f) }, true) else bm0
        iv.setImageBitmap(bm)
        val myeon = if (j.dwi == null) "" else if (dwiMyeon) " 뒷면" else " 앞면"
        iv.contentDescription = "${j.ireum}$myeon${NnTossi.eul(j.ireum + myeon)} 화면에 크게 띄워 두었습니다." +
            (if (j.dwi != null) " 두 번 누르면 ${if (dwiMyeon) "앞면" else "뒷면"}으로 바꿉니다." else "")
        bakkuDanchu?.text = if (dwiMyeon) "앞면 보기" else "뒷면 보기"
    }

    fun dwijipgi() { myeonJeong(!dwiMyeon) }

    fun myeonJeong(dwi: Boolean) {
        val d = chang ?: return
        dwiMyeon = dwi
        geurimNoki(d.context)
        Sori.mal(if (dwiMyeon) "뒷면입니다." else "앞면입니다.")
    }

    fun datgi(mal: Boolean) {
        val d = chang ?: return
        chang = null; jul = null; geurim = null; bakkuDanchu = null
        try { d.dismiss() } catch (e: Exception) {}
        if (mal) Sori.mal("닫았습니다.")
    }
}

// MARK: 중요 번호

internal class GyeoljeKadeu(var ireum: String = "", var beonho: String = "", var yuhyo: String = "", var cvc: String = "", var bimil: String = "", var memo: String = "")

internal object NnJungyo {
    val jeokgi = listOf("jumin" to "주민등록번호", "bokji" to "복지카드 번호 (장애인 등록번호)", "memo" to "그 밖에 적어 둘 것 (회원증 번호, 비밀 메모 등)")
    private const val IREUM = "gilnun_seoryu_jungyo"

    private fun pail(c: Context) = File(NnSeoryuham.got(c), "jungyo.bin")

    private fun yeolsoe(): SecretKey? = try {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(IREUM, null) as? SecretKey) ?: run {
            val kg = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
            kg.init(KeyGenParameterSpec.Builder(IREUM, KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .build())
            kg.generateKey()
        }
    } catch (e: Exception) { null }

    private fun ilgi(c: Context): JSONObject {
        return try {
            val f = pail(c)
            if (!f.exists()) return JSONObject()
            val p = f.readText().split(".")
            val k = yeolsoe() ?: return JSONObject()
            val ci = Cipher.getInstance("AES/GCM/NoPadding")
            ci.init(Cipher.DECRYPT_MODE, k, GCMParameterSpec(128, Base64.decode(p[0], Base64.DEFAULT)))
            JSONObject(String(ci.doFinal(Base64.decode(p[1], Base64.DEFAULT)), Charsets.UTF_8))
        } catch (e: Exception) { JSONObject() }
    }

    /** 키스토어를 못 쓰는 폰에서는 담지 않음(맨글자로 두지 않음) */
    private fun sseugi(c: Context, o: JSONObject): Boolean {
        val k = yeolsoe() ?: return false
        return try {
            val ci = Cipher.getInstance("AES/GCM/NoPadding")
            ci.init(Cipher.ENCRYPT_MODE, k)
            pail(c).writeText(Base64.encodeToString(ci.iv, Base64.NO_WRAP) + "." + Base64.encodeToString(ci.doFinal(o.toString().toByteArray(Charsets.UTF_8)), Base64.NO_WRAP))
            true
        } catch (e: Exception) { false }
    }

    fun eun(c: Context, k: String): String = ilgi(c).optString(k, "")

    fun kadeu(c: Context): List<GyeoljeKadeu> {
        val a = ilgi(c).optJSONArray("kadeu") ?: return emptyList()
        return (0 until a.length()).mapNotNull { i -> a.optJSONObject(i)?.let { GyeoljeKadeu(it.optString("ireum"), it.optString("beonho"), it.optString("yuhyo"), it.optString("cvc"), it.optString("bimil"), it.optString("memo")) } }
    }

    fun damgi(c: Context, beon: Map<String, String>, kd: List<GyeoljeKadeu>): Boolean {
        val o = JSONObject()
        for ((k, v) in beon) o.put(k, v)
        val a = JSONArray()
        for (x in kd) if (x.ireum.isNotBlank() || x.beonho.isNotBlank()) a.put(JSONObject().put("ireum", x.ireum.trim()).put("beonho", x.beonho.trim()).put("yuhyo", x.yuhyo.trim())
            .put("cvc", x.cvc.trim()).put("bimil", x.bimil.trim()).put("memo", x.memo.trim()))
        o.put("kadeu", a)
        return sseugi(c, o)
    }

    // 확인 — 지문·얼굴·화면 잠금. 폰에 잠금이 아예 없으면 확인할 길이 없어 그대로 엶
    private var hwaginL: ActivityResultLauncher<android.content.Intent>? = null

    fun hwagin(a: GilnunActivity, iyu: String, kkeut: (Boolean) -> Unit) {
        val km = a.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (km == null || !km.isDeviceSecure) { kkeut(true); return }
        var han = false
        val dap = { ok: Boolean -> if (!han) { han = true; a.runOnUiThread { kkeut(ok) } } }
        if (Build.VERSION.SDK_INT >= 29) {
            try {
                val b = BiometricPrompt.Builder(a).setTitle("본인 확인").setSubtitle(iyu)
                if (Build.VERSION.SDK_INT >= 30) b.setAllowedAuthenticators(android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_WEAK or android.hardware.biometrics.BiometricManager.Authenticators.DEVICE_CREDENTIAL)
                else { @Suppress("DEPRECATION") b.setDeviceCredentialAllowed(true) }
                b.build().authenticate(CancellationSignal(), a.mainExecutor, object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(r: BiometricPrompt.AuthenticationResult?) { dap(true) }
                    override fun onAuthenticationError(code: Int, s: CharSequence?) { dap(false) }
                })
                return
            } catch (e: Exception) { Girok.namgi("jungyo_hwagin_oryu", mapOf("e" to (e.message ?: "").take(80))) }
        }
        // 안드로이드 9 이하 — 화면 잠금 확인 창
        @Suppress("DEPRECATION")
        val i = km.createConfirmDeviceCredentialIntent("본인 확인", iyu) ?: run { kkeut(true); return }
        hwaginL?.unregister()
        val l = a.activityResultRegistry.register("b6_jungyo_hwagin", ActivityResultContracts.StartActivityForResult()) { r ->
            hwaginL?.unregister(); hwaginL = null
            dap(r.resultCode == Activity.RESULT_OK)
        }
        hwaginL = l
        try { l.launch(i) } catch (e: Exception) { l.unregister(); hwaginL = null; dap(false) }
    }

    fun sutjaIlkgi(v: String) = v.filter { it.isDigit() }.toList().joinToString(" ")
    fun dwiNe(v: String) = sutjaIlkgi(v.filter { it.isDigit() }.takeLast(4))
    fun jeonbu(k: String, v: String): String {
        val s = v.filter { it.isDigit() }
        return if (k == "jumin" && s.length == 13) "앞 여섯 자리 ${sutjaIlkgi(s.take(6))}, 뒤 일곱 자리 ${sutjaIlkgi(s.takeLast(7))}" else sutjaIlkgi(s)
    }
    fun kadeuJeonbu(v: String) = v.filter { it.isDigit() }.chunked(4).joinToString(", ") { sutjaIlkgi(it) }
}

/** 말로 부르기 — 맡았으면 true (아이폰 MalHagi.seoryuChuri 와 같음) */
internal fun seoryuChuri(c: Context, z0: String, dap: (String, Boolean) -> Unit): Boolean {
    val z = z0.replace(" ", "").lowercase()
    val b = NnSeoryuBoyeogi
    if (b.itda && z.length <= 12) {
        if (z.contains("뒷면") || z.contains("뒤집") || z.contains("뒤쪽")) {
            if (!b.dwiItda) dap("이 서류는 뒷면을 담아 두지 않았습니다.", false) else { b.myeonJeong(true); dap("", false) }
            return true
        }
        if (z.contains("앞면") || z.contains("앞쪽")) { b.myeonJeong(false); dap("", false); return true }
        if (listOf("닫아", "닫기", "그만", "치워", "꺼줘", "됐어").any { z.contains(it) }) { b.datgi(false); dap("닫았습니다.", false); return true }
    }
    val jeonbuMal = listOf("전부", "다읽", "모두", "전체", "끝까지").any { z.contains(it) }
    // 번호를 화면에 — 「카드 번호 화면에 띄워 줘」, 「코레일 회원번호 보여 줘」
    val hwamyeonMal = z.contains("번호") && listOf("보여", "띄워", "화면").any { z.contains(it) }
    val a0 = MalHagi.hwalseong?.get()
    if (hwamyeonMal && z.length <= 30 && (z.contains("회원번호") || z.contains("스카이패스") || z.contains("아이디"))) {
        val h = NnSeoryuham.hoewon.firstOrNull { x -> x.third.any { z.contains(it) } }
        if (h == null) dap("어느 회원번호인지 함께 말씀해 주십시오. 코레일 회원번호 화면에 띄워 줘처럼요.", false)
        else {
            val v = NnSeoryuham.hoewonEun(c, h.first)
            if (v.isEmpty()) dap("${h.second}가 적혀 있지 않습니다.", false)
            else if (a0 == null) dap("길눈 화면을 연 뒤 다시 말씀해 주십시오.", false)
            else { dap("", false); a0.runOnUiThread { NnBeonhoBogi.boyeo(a0, h.second, v) } }
        }
        return true
    }
    val ilgiMal = listOf("알려", "읽어", "불러", "말해", "뭐야", "뭐지", "몇번").any { z.contains(it) } || jeonbuMal || hwamyeonMal
    val a = MalHagi.hwalseong?.get()
    if (z.length <= 30 && ilgiMal) {
        val k = when {
            z.contains("주민등록번호") || z.contains("주민번호") -> "jumin"
            (z.contains("복지카드") || z.contains("장애인등록")) && z.contains("번호") -> "bokji"
            (z.contains("메모") || z.contains("적어둔것") || z.contains("적어놓은것")) && !z.contains("카드") -> "memo"
            else -> null
        }
        if (k != null) {
            val nm = if (k == "jumin") "주민등록번호" else if (k == "bokji") "복지카드 번호" else "적어 두신 메모"
            val v = NnJungyo.eun(c, k)
            if (v.isEmpty()) { dap("${nm}가 적혀 있지 않습니다. 설정의 내 서류 보관함, 중요 번호 적어 두기에 적어 주십시오.", false); return true }
            if (a == null) { dap("길눈 화면을 연 뒤 다시 말씀해 주십시오. 확인을 거쳐야 읽어 드립니다.", false); return true }
            NnJungyo.hwagin(a, "${nm}를 읽으려면 확인이 필요합니다.") { ok ->
                if (!ok) { dap("확인되지 않아 읽지 않았습니다.", false); return@hwagin }
                Girok.namgi("jungyo_beonho_ilgi", mapOf("jong" to k, "jeonbu" to if (jeonbuMal) "1" else "0"))
                if (hwamyeonMal) { dap("", false); NnBeonhoBogi.boyeo(a, nm, v) }
                else if (k == "memo") dap("${nm}는 ${v}입니다.", false)
                else if (jeonbuMal) dap("${nm}는 ${NnJungyo.jeonbu(k, v)}입니다.", false)
                else dap("$nm 뒤 네 자리는 ${NnJungyo.dwiNe(v)}입니다. 전부 들으시려면 $nm 전부 읽어 줘라고 하십시오.", false)
            }
            return true
        }
        // 뒷면 세 자리·비밀번호·카드 메모 — 찾아 들으실 때만. 읽을 때마다 본인 확인
        val cvcMal = listOf("cvc", "씨브이씨", "시브이시", "뒷면세자리", "뒤세자리", "뒷자리세개", "보안코드").any { z.contains(it) }
        val bimilMal = z.contains("카드") && z.contains("비밀번호")
        val memoMal = z.contains("카드") && z.contains("메모")
        if (cvcMal || bimilMal || memoMal) {
            val kd = NnJungyo.kadeu(c)
            val goreun = kd.filter { it.ireum.isNotEmpty() && z.contains(it.ireum.replace(" ", "").lowercase()) }
            val dae = goreun.ifEmpty { kd }
            val mok = if (cvcMal) "뒷면 세 자리" else if (bimilMal) "비밀번호" else "메모"
            val gap = { x: GyeoljeKadeu -> if (cvcMal) x.cvc else if (bimilMal) x.bimil else x.memo }
            val it2 = dae.filter { gap(it).isNotEmpty() }
            if (it2.isEmpty()) { dap("적어 두신 카드 ${mok}가 없습니다. 설정의 내 서류 보관함, 중요 번호 적어 두기에 적어 주십시오.", false); return true }
            if (it2.size > 1) { dap("카드 ${mok}가 ${it2.size}장에 적혀 있습니다. " + it2.joinToString(", ") { it.ireum.ifEmpty { "이름 없는 카드" } } + ". 신한카드 $mok 알려 줘처럼 카드 이름을 함께 말씀해 주십시오.", false); return true }
            if (a == null) { dap("길눈 화면을 연 뒤 다시 말씀해 주십시오. 확인을 거쳐야 읽어 드립니다.", false); return true }
            NnJungyo.hwagin(a, "카드 ${mok}를 읽으려면 확인이 필요합니다.") { ok ->
                if (!ok) { dap("확인되지 않아 읽지 않았습니다.", false); return@hwagin }
                Girok.namgi("jungyo_kadeu_bimil_ilgi", mapOf("mok" to if (cvcMal) "cvc" else if (bimilMal) "bimil" else "memo"))   // 값은 남기지 않음
                val x = it2[0]; val nm = x.ireum.ifEmpty { "카드" }
                dap("$nm ${mok}는 ${if (memoMal) x.memo else NnJungyo.sutjaIlkgi(gap(x))}입니다.", false)
            }
            return true
        }
        if (z.contains("카드번호") || (z.contains("카드") && z.contains("유효기간"))) {
            val kd = NnJungyo.kadeu(c)
            if (kd.isEmpty()) { dap("적어 두신 결제 카드가 없습니다. 설정의 내 서류 보관함, 중요 번호 적어 두기에 적어 주십시오.", false); return true }
            if (a == null) { dap("길눈 화면을 연 뒤 다시 말씀해 주십시오. 확인을 거쳐야 읽어 드립니다.", false); return true }
            val goreun = kd.filter { it.ireum.isNotEmpty() && z.contains(it.ireum.replace(" ", "")) }
            val dae = goreun.ifEmpty { kd }
            fun nmOf(x: GyeoljeKadeu, i: Int) = x.ireum.ifEmpty { "카드 ${i + 1}" }
            NnJungyo.hwagin(a, "카드 번호를 읽으려면 확인이 필요합니다.") { ok ->
                if (!ok) { dap("확인되지 않아 읽지 않았습니다.", false); return@hwagin }
                Girok.namgi("jungyo_kadeu_ilgi", mapOf("su" to "${dae.size}", "jeonbu" to if (jeonbuMal) "1" else "0"))
                when {
                    hwamyeonMal && dae.size == 1 -> { val x = dae[0]; dap("", false); NnBeonhoBogi.boyeo(a, "${nmOf(x, 0)} 번호", x.beonho, if (x.yuhyo.isEmpty()) "" else "유효기간 ${x.yuhyo}") }
                    jeonbuMal && dae.size == 1 -> { val x = dae[0]; dap("${nmOf(x, 0)} 번호는 ${NnJungyo.kadeuJeonbu(x.beonho)}입니다." + (if (x.yuhyo.isEmpty()) "" else " 유효기간은 ${NnJungyo.sutjaIlkgi(x.yuhyo)}입니다."), false) }
                    jeonbuMal || hwamyeonMal -> dap("카드가 ${dae.size}장입니다. " + dae.mapIndexed { i, x -> nmOf(x, i) }.joinToString(", ") + ". 어느 카드인지 함께 말씀해 주십시오. 신한카드 번호 전부 읽어 줘처럼요.", false)
                    else -> dap(dae.mapIndexed { i, x -> "${nmOf(x, i)} 뒤 네 자리 ${NnJungyo.dwiNe(x.beonho)}" }.joinToString(". ") + ". 전부 들으시려면 카드 이름과 함께 번호 전부 읽어 줘라고 하십시오.", false)
                }
            }
            return true
        }
    }
    // 2.515.0 (이사장님 12-22 13시 44분·46분) 보내기 — 문자·카카오톡·메일. 팩스는 따로 요금이 드는 업체가 있어야 해서 넣지 않음
    val bonae = listOf("보내", "전송", "공유", "넘겨").any { z.contains(it) }
    if (bonae && z.length <= 40 && !z.contains("회원번호")) {
        val (j, eopneun) = b.chatgi(c, z)
        if (z.contains("팩스") && (j != null || eopneun != null || z.contains("서류"))) {
            dap("팩스는 따로 요금을 내는 팩스 업체를 거쳐야 해서 길눈에서는 보내지 않습니다. 문자, 카카오톡, 메일로는 보내 드립니다. 복지카드 문자로 보내 줘, 복지카드 카톡으로 보내 줘처럼 말씀하십시오.", false)
            return true
        }
        if (j != null) {
            if (a == null || a.isFinishing) { dap("길눈 화면을 연 뒤 다시 말씀해 주십시오.", false); return true }
            a.runOnUiThread { seoryuBonaegi(a, j, z, dap) }
            return true
        }
        if (eopneun != null) {
            dap("$eopneun${NnTossi.eul(eopneun)} 담아 두지 않았습니다. 설정의 내 서류 보관함, 서류 담기에서 사진을 찍어 담아 두시면 $eopneun 보내 줘라고 하실 때 보내 드립니다.", false)
            return true
        }
    }
    val boyeo = listOf("보여", "띄워", "크게", "꺼내").any { z.contains(it) }
    if (!boyeo || z.length > 30) return false
    if (z.contains("서류") && !b.mukkeumMal(z)) {
        val d = b.damgin(c)
        if (d.isEmpty()) dap("담아 두신 서류가 없습니다. 설정의 내 서류 보관함에서 사진을 찍어 담아 주십시오.", false)
        else dap("담아 두신 서류는 " + d.joinToString(", ") { it.ireum } + "입니다. 복지카드 보여 줘처럼 말씀하시면 크게 띄워 드립니다.", false)
        return true
    }
    val (j, eopneun) = b.chatgi(c, z)
    if (j != null) {
        if (a == null || a.isFinishing) { dap("길눈 화면을 연 뒤 다시 말씀해 주십시오.", false); return true }
        dap("", false)
        a.runOnUiThread { b.boyeo(a, j) }
        return true
    }
    if (eopneun != null) {
        dap("$eopneun${NnTossi.eul(eopneun)} 담아 두지 않았습니다. 설정의 내 서류 보관함, 서류 담기에서 사진을 찍어 담아 두시면 $eopneun 보여 줘라고 하실 때 크게 띄워 드립니다.", false)
        return true
    }
    return false
}

/** 내 서류 보관함 안 — 잠긴 중요 번호 칸(화면 그리기) */
internal class JungyoKan {
    private var pyeol = false
    private var yeollim = false
    private val beon = HashMap<String, String>()
    private val kadeu = ArrayList<GyeoljeKadeu>()
    private var kadeuGyeol = KadeuIlgi.Gyeol()   // 2.516.14 할일장 53 카드 찍어서 넣기 — 앞뒤 면 읽은 것을 모음

    fun jamgeum() { yeollim = false; beon.clear(); kadeu.clear(); kadeuGyeol = KadeuIlgi.Gyeol() }

    /** 2.516.14 할일장 53 (이사장님 12-28 18시 31분·33분, 아이폰과 같음) 앞면 → 뒷면 차례로 찍어 숫자를 읽고 담음 */
    private fun kadeuJjikgi(t: GilnunActivity, dwi: Boolean) {
        if (!t.packageManager.hasSystemFeature(android.content.pm.PackageManager.FEATURE_CAMERA_ANY)) { Sori.mal("이 기기에서는 카메라를 쓸 수 없습니다. 카드 칸에 직접 넣어 주십시오."); return }
        if (!dwi) kadeuGyeol = KadeuIlgi.Gyeol()
        t.yeolgi(SeoryuJjikgiHwamyeon(if (dwi) "카드 뒷면" else "카드 앞면", { g ->
            if (g != null) kadeuGyeol.hapchigi(g)
            if (!dwi) {
                if (g == null) return@SeoryuJjikgiHwamyeon   // 앞면에서 그만두심 — 담지 않음
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({ if (yeollim) kadeuJjikgi(t, true) }, 1500)
            } else kadeuDamgi(t)
        }) { })
    }

    private fun kadeuDamgi(t: GilnunActivity) {
        val g = kadeuGyeol
        Girok.namgi("kadeu_jjikgi_damgi", mapOf("beonho" to g.beonho.isNotEmpty(), "yuhyo" to g.yuhyo.isNotEmpty(), "cvc" to g.cvc.isNotEmpty()))
        if (g.beonho.isEmpty()) { Sori.mal("카드 번호를 읽지 못해 담지 않았습니다. 카드 찍어서 넣기로 다시 찍으시거나 카드 번호 칸에 직접 넣어 주십시오."); t.dasiGeurigi(); return }
        var i = kadeu.indexOfFirst { it.beonho.filter { c -> c.isDigit() } == g.beonho }
        if (i < 0) i = kadeu.indexOfFirst { it.beonho.isBlank() && it.ireum.isBlank() }
        if (i < 0) {
            if (kadeu.size >= 6) { Sori.mal("카드 칸 여섯 개가 다 찼습니다. 쓰지 않는 카드 칸을 비운 뒤 다시 찍어 주십시오."); return }
            kadeu.add(GyeoljeKadeu()); i = kadeu.size - 1
        }
        val x = kadeu[i]
        x.beonho = g.beonho
        if (g.yuhyo.isNotEmpty()) x.yuhyo = g.yuhyo
        if (g.cvc.isNotEmpty()) x.cvc = g.cvc
        if (x.ireum.isBlank()) x.ireum = g.ireum.ifEmpty { "카드 ${i + 1}" }
        val ok = NnJungyo.damgi(t, NnJungyo.jeokgi.associate { (k, _) -> k to (beon[k] ?: "").trim() }, kadeu)
        if (!ok) { Sori.mal("이 폰의 안전 보관함을 쓸 수 없어 담지 못했습니다."); return }
        val yu = if (g.yuhyo.length == 4) " 유효기간 20${g.yuhyo.takeLast(2)}년 ${g.yuhyo.take(2).toIntOrNull() ?: 0}월." else " 유효기간은 읽지 못했습니다. 카드 ${i + 1} 유효기간 칸에 넣어 주십시오."
        val cv = if (g.cvc.isEmpty()) " 뒷면 세 자리는 읽지 못했습니다. 카드 ${i + 1} 뒷면 세 자리 칸에 넣어 주십시오." else " 뒷면 세 자리도 읽었습니다."
        Sori.mal("카드를 담았습니다. ${x.ireum}, 끝 네 자리 ${NnJungyo.dwiNe(g.beonho)}.$yu$cv 비밀번호 앞 두 자리는 카드 ${i + 1} 비밀번호 칸에 넣으시고 중요 번호 담기를 눌러 주십시오.")
        kadeuGyeol = KadeuIlgi.Gyeol()
        t.dasiGeurigi()
    }

    fun geurigi(t: GilnunActivity, hw: Hwamyeon) {
        nnPyeolchigi(t, "중요 번호 적어 두기 펼치기 — 주민등록번호, 복지카드 번호, 결제 카드", "중요 번호 적어 두기 접기", pyeol) { pyeol = !pyeol; if (!pyeol) jamgeum() }
        if (!pyeol) return
        t.geul("이 폰 안에 잠가서만 담깁니다. 서버로 올라가지 않고 폰 백업에도 들어가지 않습니다. 보거나 읽으려면 지문, 얼굴, 화면 잠금 가운데 하나로 확인합니다. 카드 번호, 유효기간, 뒷면 세 자리, 비밀번호 앞 두 자리는 예매하다 결제 화면에 닿았을 때만, 지문이나 화면 잠금으로 본인 확인을 한 뒤 정해 둔 결제 화면 칸에 채웁니다. 서버나 기록, 문자로는 절대 보내지 않습니다. 비밀번호를 적어 두셨다가 남이 쓰게 되면 카드사가 카드 주인 책임으로 볼 수 있으니 폰 잠금을 꼭 걸어 두십시오.")
        if (!yeollim) {
            t.danchu("지문이나 화면 잠금으로 열기") {
                NnJungyo.hwagin(t, "중요 번호를 보려면 확인이 필요합니다.") { ok ->
                    if (ok) {
                        beon.clear(); for ((k, _) in NnJungyo.jeokgi) beon[k] = NnJungyo.eun(t, k)
                        kadeu.clear(); kadeu.addAll(NnJungyo.kadeu(t)); while (kadeu.size < 3) kadeu.add(GyeoljeKadeu())
                        yeollim = true
                        Sori.mal("열었습니다.")
                        if (nnBoinda(t, hw)) t.dasiGeurigi()
                    } else Sori.mal("확인되지 않아 열지 않았습니다.")
                }
            }
            return
        }
        for ((k, nm) in NnJungyo.jeokgi) nnKan(t, nm, beon[k] ?: "", sutja = k != "memo", yeoreoJul = k == "memo") { beon[k] = it }
        nnMeori(t, "결제 카드")
        kadeu.forEachIndexed { i, x ->
            nnKan(t, "카드 ${i + 1} 이름 (예: 신한카드)", x.ireum) { x.ireum = it }
            nnKan(t, "카드 ${i + 1} 번호", x.beonho, sutja = true) { x.beonho = it }
            nnKan(t, "카드 ${i + 1} 유효기간 (월 두 자리, 년 두 자리)", x.yuhyo, sutja = true) { x.yuhyo = it }
            nnKan(t, "카드 ${i + 1} 뒷면 세 자리 (CVC)", x.cvc, sutja = true) { x.cvc = it }
            nnKan(t, "카드 ${i + 1} 비밀번호", x.bimil, sutja = true) { x.bimil = it }
            nnKan(t, "카드 ${i + 1} 메모", x.memo) { x.memo = it }
        }
        // 2.516.14 할일장 53 카드 번호를 외우지 못해도 — 앞뒤 면을 찍어 숫자를 읽어 담음
        t.danchu("카드 찍어서 넣기 — 앞면과 뒷면을 찍으면 카드 번호, 유효기간, 뒷면 세 자리를 읽어 담습니다") { kadeuJjikgi(t, false) }
        if (kadeu.size < 6) t.danchu("카드 칸 하나 더") { kadeu.add(GyeoljeKadeu()); t.dasiGeurigi() }
        for ((k, nm) in NnJungyo.jeokgi) { val v = beon[k] ?: ""; if (v.isNotEmpty()) { val n = nm.substringBefore(" ("); t.danchu("$n 크게 띄우기") { NnBeonhoBogi.boyeo(t, n, v) } } }
        kadeu.forEachIndexed { i, x -> if (x.beonho.isNotEmpty()) { val n = x.ireum.ifEmpty { "카드 ${i + 1}" }; t.danchu("$n 번호 크게 띄우기") { NnBeonhoBogi.boyeo(t, "$n 번호", x.beonho, if (x.yuhyo.isEmpty()) "" else "유효기간 ${x.yuhyo}") } } }
        t.danchu("중요 번호 담기") {
            val ok = NnJungyo.damgi(t, NnJungyo.jeokgi.associate { (k, _) -> k to (beon[k] ?: "").trim() }, kadeu)
            Girok.namgi("jungyo_beonho_damgi", mapOf("ok" to if (ok) "1" else "0"))
            Sori.mal(if (ok) "담았습니다. 길눈에게 주민등록번호 알려 줘, 카드 번호 알려 줘라고 하시면 확인을 거쳐 읽어 드립니다." else "이 폰의 안전 보관함을 쓸 수 없어 담지 못했습니다.")
        }
        t.danchu("잠그기") { jamgeum(); Sori.mal("잠갔습니다."); t.dasiGeurigi() }
    }
}

/** 서류 보내기 — 문자(받는 분을 채워), 카카오톡, 메일, 또는 공유 창. 마지막 보내기는 이용자가 누름 */
internal fun seoryuBonaegi(a: GilnunActivity, j: BoyeoJul, z: String, dap: (String, Boolean) -> Unit) {
    try {
        val ki = listOfNotNull(j.ap, j.dwi)
        val u = ki.map { NnSeoryuham.bonaelUri(a, it) }
        val i = if (u.size == 1) android.content.Intent(android.content.Intent.ACTION_SEND).setType("image/jpeg").putExtra(android.content.Intent.EXTRA_STREAM, u[0])
        else android.content.Intent(android.content.Intent.ACTION_SEND_MULTIPLE).setType("image/jpeg").putParcelableArrayListExtra(android.content.Intent.EXTRA_STREAM, ArrayList(u))
        val cd = android.content.ClipData.newRawUri(j.ireum, u[0])
        for (x in u.drop(1)) cd.addItem(android.content.ClipData.Item(x))
        i.clipData = cd
        i.addFlags(android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION)
        Girok.namgi("seoryu_bonaegi_mal", mapOf("ireum" to j.ireum))
        when {
            z.contains("문자") || z.contains("메시지") || z.contains("메세지") -> {
                // 받는 분 — 가족·지인 명단 이름이 말에 그대로 들어 있을 때만, 또는 말한 전화번호
                val sutja = z.filter { it.isDigit() }
                var bun: Pair<String, String>? = if (sutja.length >= 9 && sutja.startsWith("0")) sutja to sutja else null
                if (bun == null) {
                    val mat = Jiin.malChatgi(z).filter { m -> z.contains(MalSajeon.ttuk(m.saram.name)) || (m.byeol?.let { z.contains(MalSajeon.ttuk(it)) } ?: false) }
                    if (mat.size == 1) { val tel = Jiin.tel(mat[0].saram.id); if (tel.isNotEmpty()) bun = mat[0].saram.name to tel }
                }
                bun?.let { i.putExtra("address", it.second) }
                val sms = android.provider.Telephony.Sms.getDefaultSmsPackage(a)
                if (sms != null) i.setPackage(sms)
                try { a.startActivity(i) } catch (e: Exception) { i.setPackage(null); a.startActivity(android.content.Intent.createChooser(i, "${j.ireum} 보내기")) }
                dap("${j.ireum}${NnTossi.eul(j.ireum)} 붙인 문자 창을 열었습니다. " + (if (bun != null) "받는 분은 ${bun.first} 님으로 채웠습니다. 받는 칸이 비어 있으면 넣어 주십시오. " else "받는 분을 넣으신 뒤 ") + "보내기를 누르십시오.", false)
            }
            z.contains("카톡") || z.contains("카카오") -> {
                i.setPackage("com.kakao.talk")
                try {
                    a.startActivity(i)
                    dap("${j.ireum}${NnTossi.eul(j.ireum)} 카카오톡으로 넘겼습니다. 받는 분을 고르시고 보내기를 누르십시오.", false)
                } catch (e: Exception) {
                    i.setPackage(null)
                    a.startActivity(android.content.Intent.createChooser(i, "${j.ireum} 보내기"))
                    dap("이 폰에 카카오톡이 없어 보내기 창을 열었습니다. 보낼 앱을 고르십시오.", false)
                }
            }
            else -> {
                a.startActivity(android.content.Intent.createChooser(i, "${j.ireum} 보내기"))
                dap("${j.ireum} 보내기 창을 열었습니다. " + (if (z.contains("메일")) "메일 앱을 고르신 뒤 받는 분 주소를 넣고 보내기를 누르십시오." else "카카오톡, 문자, 메일 가운데 고르신 뒤 받는 분을 고르십시오."), false)
            }
        }
    } catch (e: Exception) {
        Girok.namgi("seoryu_bonaegi_oryu", mapOf("e" to (e.message ?: "").take(80)))
        dap("보내는 창을 열지 못했습니다.", false)
    }
}

/** 2.515.0 (이사장님 12-22 13시 54분, 아이폰 BeonhoKeugeView 와 같음) 번호를 화면에 크게 — 톡백으로 한 글자씩, 네 자리씩 한 줄 */
internal object NnBeonhoBogi {
    private var chang: Dialog? = null

    fun boyeo(a: Activity, jemok: String, gap: String, deo: String = "") {
        try { chang?.dismiss() } catch (e: Exception) {}
        val d = Dialog(a, android.R.style.Theme_Black_NoTitleBar_Fullscreen)
        val dp = { v: Int -> TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v.toFloat(), a.resources.displayMetrics).toInt() }
        val bon = LinearLayout(a).apply { orientation = LinearLayout.VERTICAL; setBackgroundColor(Color.BLACK); setPadding(dp(16), dp(10), dp(16), dp(10)) }
        bon.addView(Button(a).apply {
            text = "닫기"; textSize = 22f; setTextColor(Color.WHITE); setBackgroundColor(Color.rgb(80, 80, 80)); isAllCaps = false
            setOnClickListener { try { d.dismiss() } catch (e: Exception) {}; Sori.mal("닫았습니다.") }
        }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dp(56)))
        fun jul(g: String, k: Float, gulgi: Boolean = true) = TextView(a).apply {
            text = g; textSize = k; setTextColor(Color.WHITE); typeface = if (gulgi) android.graphics.Typeface.create(android.graphics.Typeface.MONOSPACE, android.graphics.Typeface.BOLD) else android.graphics.Typeface.DEFAULT
            setPadding(0, dp(8), 0, dp(8))
        }
        bon.addView(jul(jemok, 28f, false).apply { isFocusable = true; if (Build.VERSION.SDK_INT >= 28) isAccessibilityHeading = true })
        val sut = gap.filter { it.isDigit() }
        val mukkeum = if (sut.isNotEmpty() && gap.all { it.isDigit() || it == '-' || it == ' ' }) sut.chunked(4) else listOf(gap)
        val nae = LinearLayout(a).apply { orientation = LinearLayout.VERTICAL }
        for (g in mukkeum) nae.addView(jul(g, 56f).apply { isFocusable = true })   // 톡백이 한 줄씩 네 자리, 글자 단위로 넘기면 한 글자씩
        if (deo.isNotEmpty()) nae.addView(jul(deo, 34f).apply { isFocusable = true })
        nae.addView(jul("전체 $gap", 22f, false).apply { isFocusable = true })
        bon.addView(android.widget.ScrollView(a).apply { addView(nae) }, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f))
        d.setContentView(bon)
        d.window?.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        d.setOnDismissListener { if (chang === d) chang = null }
        chang = d
        d.show()
        Sori.mal("$jemok${NnTossi.eul(jemok)} 화면에 띄웠습니다. ${NnSeoryuham.hoewonIlkgi(gap)}. 톡백으로 한 줄씩 넘기시면 네 자리씩 읽습니다.")
        Girok.namgi("beonho_boyeo")   // 번호 값은 남기지 않음
    }
}
