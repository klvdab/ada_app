// 안드로이드 길눈 다음 판 (261201, 이사장님 승인 2026-12-01 「1」) — 지하철역 안 점지도를 따라 걷는 동안 둘레 비콘을 조용히 기록
//   자봉 JbBicon 과 같은 셈(iBeacon·Eddystone 번호와 세기만, 사람 폰·이어폰 같은 개인 기기는 남기지 않음).
//   ★안내에는 아직 쓰지 않음 — 협회가 역마다 비콘 기준점을 모으고 실제 역에서 맞는지 시험한 뒤에만 씀(이사장님 승인 2026-12-01).
//   허락(근처 기기)이 없거나 블루투스가 꺼져 있으면 길눈님께 말하지 않고 기록에만 남김(따라 걷는 동안 말을 늘리지 않음)
package kr.or.ada.app.gilnun

import android.annotation.SuppressLint
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.os.Handler
import android.os.Looper
import org.json.JSONArray
import org.json.JSONObject

object GnBicon {
    private val main = Handler(Looper.getMainLooper())
    /** 번호 → (세기, 들은 때, 종류) */
    private val deul = HashMap<String, Triple<Int, Long, String>>()
    private var kyeojim = false
    private var swim = false       // 2.516.18 음향신호기에 연결하는 동안 쉬는 중
    private var ctx: Context? = null
    private var bunTtae = 0L
    private val bunBeonho = HashSet<String>()

    private fun hex(b: ByteArray, a: Int, n: Int): String = (a until a + n).joinToString("") { String.format("%02x", b[it]) }

    /** 광고 자료에서 비콘 번호를 꺼냄 — 비콘이 아니면 null */
    private fun beonho(r: ScanResult): Pair<String, String>? {
        val rec = r.scanRecord ?: return null
        rec.getManufacturerSpecificData(0x004C)?.let { d ->   // iBeacon: 02 15 + UUID16 + major2 + minor2 + tx1
            if (d.size >= 23 && d[0].toInt() == 0x02 && d[1].toInt() == 0x15) {
                val u = hex(d, 2, 16)
                val uu = "${u.substring(0, 8)}-${u.substring(8, 12)}-${u.substring(12, 16)}-${u.substring(16, 20)}-${u.substring(20)}"
                val ma = ((d[18].toInt() and 0xff) shl 8) or (d[19].toInt() and 0xff)
                val mi = ((d[20].toInt() and 0xff) shl 8) or (d[21].toInt() and 0xff)
                return "i:$uu:$ma:$mi" to "ibeacon"
            }
        }
        rec.serviceData?.entries?.firstOrNull { it.key.uuid.toString().startsWith("0000feaa") }?.value?.let { d ->   // Eddystone-UID
            if (d.size >= 18 && d[0].toInt() == 0x00) return "e:${hex(d, 2, 10)}:${hex(d, 12, 6)}" to "eddystone"
        }
        return null
    }

    private val cb = object : ScanCallback() {
        override fun onScanResult(callbackType: Int, r: ScanResult) { main.post { batda(r) } }
        override fun onBatchScanResults(results: MutableList<ScanResult>) { main.post { results.forEach { batda(it) } } }
        override fun onScanFailed(errorCode: Int) { Girok.namgi("jeom_bicon_mot", mapOf("e" to errorCode)) }
    }

    private fun batda(r: ScanResult) {
        val (b, jong) = beonho(r) ?: return
        val now = System.currentTimeMillis()
        deul[b] = Triple(r.rssi, now, jong)
        bunBeonho.add(b)
        if (now - bunTtae > 60000) {
            if (bunTtae > 0) Girok.namgi("jeom_bicon_bun", mapOf("su" to bunBeonho.size, "ap" to (bunBeonho.firstOrNull() ?: "").take(60)))
            bunBeonho.clear(); bunTtae = now
        }
        if (deul.size > 300) deul.entries.removeAll { now - it.value.second > 30000 }
    }

    @SuppressLint("MissingPermission")
    fun sijak(c: Context) {
        if (kyeojim) return
        val se = SinhogiEngine
        if (!se.giginItda || !se.kyeojim || !se.heorakItda) {
            Girok.namgi("jeom_bicon_mot", mapOf("iyu" to (if (!se.giginItda) "gigi" else if (!se.kyeojim) "kkeojim" else "heorak")))
            return
        }
        try {
            val sc = (c.getSystemService(Context.BLUETOOTH_SERVICE) as android.bluetooth.BluetoothManager).adapter?.bluetoothLeScanner ?: return
            swim = SinhogiEngine.yeongyeolJung   // 신호기에 연결하는 중이면 끝난 뒤에 켬
            if (!swim) { sc.startScan(null, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_BALANCED).build(), cb); SinhogiEngine.hunYeolim() }
            ctx = c.applicationContext
            kyeojim = true; deul.clear(); bunTtae = System.currentTimeMillis(); bunBeonho.clear()
            Girok.namgi("jeom_bicon_sijak")
        } catch (e: Exception) { Girok.namgi("jeom_bicon_mot", mapOf("e" to (e.message ?: "").take(60))) }
    }

    @SuppressLint("MissingPermission")
    fun kkeugi(c: Context?) {
        if (!kyeojim) return
        kyeojim = false; swim = false
        try { ((c?.getSystemService(Context.BLUETOOTH_SERVICE) as? android.bluetooth.BluetoothManager)?.adapter?.bluetoothLeScanner)?.stopScan(cb) } catch (e: Exception) {}
        if (bunBeonho.isNotEmpty()) Girok.namgi("jeom_bicon_bun", mapOf("su" to bunBeonho.size, "ap" to (bunBeonho.firstOrNull() ?: "").take(60)))
    }

    /** 2.516.18 음향신호기에 연결하는 동안 훑기를 쉼 — 쉬게 했으면 참 */
    @SuppressLint("MissingPermission")
    fun swigi(): Boolean {
        if (!kyeojim || swim) return false
        swim = true
        try { ((ctx?.getSystemService(Context.BLUETOOTH_SERVICE) as? android.bluetooth.BluetoothManager)?.adapter?.bluetoothLeScanner)?.stopScan(cb) } catch (e: Exception) {}
        return true
    }
    /** 쉬던 훑기를 다시 켬 — 앱 전체 훑기 열기가 잦으면 10초 뒤에 */
    @SuppressLint("MissingPermission")
    fun dasi() {
        if (!swim) return
        if (!SinhogiEngine.hunYeolgiDoem()) { main.postDelayed({ if (swim && !SinhogiEngine.yeongyeolJung) dasi() }, 10000); return }
        swim = false
        if (!kyeojim) return
        try {
            ((ctx?.getSystemService(Context.BLUETOOTH_SERVICE) as? android.bluetooth.BluetoothManager)?.adapter?.bluetoothLeScanner)?.startScan(null, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_BALANCED).build(), cb)
            SinhogiEngine.hunYeolim()
        } catch (e: Exception) {}
    }

    /** 지금(4초 안) 들리는 비콘 — 센 것부터 여섯 개, 없으면 null */
    fun jigeum(): JSONArray? {
        val now = System.currentTimeMillis()
        val l = deul.entries.filter { now - it.value.second < 4000 }.sortedByDescending { it.value.first }.take(6)
        if (l.isEmpty()) return null
        return JSONArray().apply { l.forEach { put(JSONObject().put("b", it.key).put("r", it.value.first).put("j", it.value.third)) } }
    }
}
