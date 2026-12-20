// 이용자 등록과 우수 이용자(표창) — 안드로이드 길눈 2.514.0 (대클, 이사장님 승인 2026-12-21, 아이폰 Pyochang.swift 와 같음)
// 이용자가 이름과 휴대전화 번호를 스스로 등록하시면, 협회가 관리 화면에서 본인을 확인하고 그분께만 기능을 주고 거둠.
// 협회가 적용하는 날을 정하기 전에는 설정 탭에 보이지 않음. 협회 폰의 나스 음악 열쇠(eumakTk)와 따로 두어 관리자 폰으로 여기지 않음.
package kr.or.ada.app.gilnun

import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.text.InputType
import android.view.View
import androidx.core.widget.doAfterTextChanged
import org.json.JSONObject

object Pyochang {
    private var d: SharedPreferences? = null
    private var majimak = 0L
    var deungrok = false
        private set
    var ireum = ""
        private set
    var hwagin = ""
        private set

    private val tk: String get() = d?.getString("tk", "") ?: ""
    val yeolrim: Boolean get() = d?.getBoolean("yeolrim", false) ?: false
    val gineung: List<String> get() = (d?.getString("gineung", "") ?: "").split(",").filter { it.isNotEmpty() }
    /** 허락받은 음악 표 — 없으면 빈 글 */
    val eumakPyo: String get() = if (gineung.contains("eumak")) tk else ""

    fun sijak(c: Context) { if (d == null) d = c.applicationContext.getSharedPreferences("gilnun_pyochang", Context.MODE_PRIVATE) }

    /** 앱을 여실 때 — 30분에 한 번만 물음 */
    fun salpigi(kkok: Boolean = false, kkeut: () -> Unit = {}) {
        if (d == null) return
        val now = System.currentTimeMillis()
        if (!kkok && now - majimak < 1_800_000L) return
        majimak = now
        NanumNas.postJson("pyochang.php", listOf("a" to "naegeot"), JSONObject().put("tk", tk).put("pan", Pan.pan)) { o ->
            if (o != null && o.optBoolean("ok", false)) badeum(o)
            kkeut()
        }
    }

    private fun badeum(o: JSONObject) {
        val e = d?.edit() ?: return
        val jeon = gineung
        val yeol = o.optBoolean("yeolrim", false)
        e.putBoolean("yeolrim", yeol)
        if (yeol) {
            deungrok = o.optBoolean("deungrok", false)
            ireum = o.optString("ireum", "")
            hwagin = o.optString("hwagin", "")
        }
        val a = o.optJSONArray("gineung")
        val sae = ArrayList<String>()
        if (a != null) for (i in 0 until a.length()) sae.add(a.optString(i))
        e.putString("gineung", sae.joinToString(","))
        val beon = o.optInt("beon", 0)
        val m = o.optString("chukha", "")
        if (sae.isNotEmpty() && m.isNotEmpty() && beon > (d?.getInt("beon", 0) ?: 0)) {
            e.putInt("beon", beon)
            Girok.namgi("pyochang", mapOf("g" to sae.joinToString(",")))
            alrigi(m)
        } else if (jeon.contains("eumak") && !sae.contains("eumak")) {
            Girok.namgi("pyochang_kkeut", emptyMap())
            alrigi("우수 이용자 음악 듣기가 끝났습니다. 고장 노래와 누구나 음악은 그대로 들으실 수 있습니다.")
        }
        e.apply()
        if (jeon != sae) Bangsong.eumakJunbi()
    }

    private fun alrigi(m: String) { Handler(Looper.getMainLooper()).postDelayed({ Sori.mal(m, MalGeup.JEONGBO) }, 5000) }

    fun deungrokHagi(i: String, j: String, kkeut: (String, Boolean) -> Unit) {
        val b = JSONObject().put("tk", tk).put("ireum", i).put("jeonhwa", j).put("dongui", true).put("dev", Seoljeong.dev)
            .put("gigi", "안드로이드 ${Build.VERSION.RELEASE} ${Build.MODEL}").put("pan", Pan.pan)
        NanumNas.postJson("pyochang.php", listOf("a" to "deungrok"), b) { o ->
            val t = o?.optString("tk", "") ?: ""
            if (o == null) kkeut("등록하지 못했습니다. 통신을 확인해 주십시오.", false)
            else if (!o.optBoolean("ok", false) || t.isEmpty()) kkeut(o.optString("msg", "").ifEmpty { "지금은 등록을 받지 않습니다." }, false)
            else {
                d?.edit()?.putString("tk", t)?.apply()
                val h = o.optString("hwagin", "").toList().joinToString(" ")
                salpigi(true) { kkeut("${o.optString("msg", "등록했습니다.")} 확인 번호는 ${h}입니다. 협회에서 전화로 여쭈면 이 번호를 말씀해 주십시오.", true) }
            }
        }
    }

    fun jiugi(kkeut: (String) -> Unit) {
        NanumNas.postJson("pyochang.php", listOf("a" to "jiugi"), JSONObject().put("tk", tk)) { o ->
            if (o == null || !o.optBoolean("ok", false)) kkeut("지우지 못했습니다. 통신을 확인해 주십시오.")
            else {
                d?.edit()?.remove("tk")?.remove("gineung")?.remove("beon")?.apply()
                deungrok = false; ireum = ""; hwagin = ""
                Bangsong.eumakJunbi()
                kkeut("등록을 지웠습니다. 협회에 남은 이름과 번호도 함께 지워졌습니다.")
            }
        }
    }
}

class PyochangHwamyeon : Hwamyeon("이용자 등록") {
    private var ireum = ""
    private var jeonhwa = ""
    private var dongui = false
    private var allim = ""
    private var haneun = false
    private var jiulkka = false
    private var bureum = false
    private var chojeomHal = false
    private var chojeomJul: View? = null

    override fun chaeugi(t: GilnunActivity) {
        chojeomJul = null
        if (!bureum) {
            bureum = true
            ireum = Seoljeong.naIrum
            Pyochang.salpigi(true) { if (t.wiHwamyeon === this && jeonhwa.isEmpty() && !dongui) t.dasiGeurigi() }
        }
        if (allim.isNotEmpty()) chojeomJul = t.geul(allim, true)
        if (Pyochang.deungrok) {
            t.geul("${Pyochang.ireum} 님으로 등록되어 있습니다. 확인 번호는 ${Pyochang.hwagin.toList().joinToString(" ")}입니다.", true)
            t.geul(if (Pyochang.gineung.contains("eumak")) "우수 이용자로 뽑히셔서 음악을 모두 들으실 수 있습니다. 음악·방송 탭의 길 위의 음악에서 들으십시오." else "우수 이용자로 뽑히시면 길눈이 알려 드립니다.", true)
        } else {
            t.geul("길눈을 쓰시는 분을 협회가 알고 도와드리려고 이름과 휴대전화 번호를 받습니다. 등록하지 않으셔도 길눈의 다른 기능은 그대로 쓰십니다.", true)
        }
        val ei = t.ipryeok("내 이름", false)
        ei.setText(ireum)
        ei.doAfterTextChanged { ireum = it?.toString() ?: "" }
        val ej = t.ipryeok("내 휴대전화 번호", false)
        ej.inputType = InputType.TYPE_CLASS_PHONE
        ej.setText(jeonhwa)
        ej.doAfterTextChanged { jeonhwa = it?.toString() ?: "" }
        t.geul("협회가 받는 것은 이름, 휴대전화 번호, 폰 종류, 길눈 판 번호, 길눈을 쓰신 날 수입니다. 이용자를 확인하고 우수 이용자를 뽑는 데만 쓰며, 등록을 지우시면 이름과 번호도 함께 지웁니다.")
        t.danchu(if (dongui) "위 내용에 동의함 — 켜짐" else "위 내용에 동의함 — 꺼짐, 누르면 켜집니다") { dongui = !dongui; Sori.mal(if (dongui) "동의를 켰습니다." else "동의를 껐습니다.", MalGeup.JEONGBO); t.dasiGeurigi() }
        t.danchu(if (haneun) "보내는 중입니다" else if (Pyochang.deungrok) "등록 고치기" else "등록하기") { hagi(t) }
        if (Pyochang.deungrok) {
            if (jiulkka) {
                t.danchu("예 — 내 등록을 지웁니다. 허락받은 기능도 닫힙니다") {
                    if (!haneun) { haneun = true; Pyochang.jiugi { m -> haneun = false; jiulkka = false; alrigi(t, m) } }
                }
                t.danchu("아니요 — 그대로 둡니다") { jiulkka = false; t.dasiGeurigi() }
            } else t.danchu("내 등록 지우기") { jiulkka = true; t.dasiGeurigi() }
        }
    }

    override fun boilttae(t: GilnunActivity) {
        if (!chojeomHal) return
        chojeomHal = false
        chojeomJul?.let { t.chojeomOmgigi(it) }
    }

    private fun alrigi(t: GilnunActivity, m: String) {
        allim = m
        chojeomHal = true
        Sori.mal(m, MalGeup.JEONGBO)
        if (t.wiHwamyeon === this) t.dasiGeurigi()
    }

    private fun hagi(t: GilnunActivity) {
        if (haneun) return
        if (!dongui) { alrigi(t, "동의를 켜신 뒤 다시 눌러 주십시오."); return }
        haneun = true
        Pyochang.deungrokHagi(ireum.trim(), jeonhwa) { m, ok -> haneun = false; if (ok) jeonhwa = ""; alrigi(t, m) }
    }
}
