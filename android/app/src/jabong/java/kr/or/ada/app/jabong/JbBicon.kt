// 안드로이드 자봉 다음 판 (이사장님 결정 2026-12-01 「1」) — 기준점마다 둘레 비콘 남기기
//   역 안 점지도는 거리 대신 기준점의 차례로(16:06 결정). 봉사자가 기준점(계단·갈림길·개찰구·문 번호 등)을 찍을 때
//   그 자리에서 들리는 블루투스 비콘 번호와 세기를 표시에 함께 남김 → 모이면 협회 「비콘 기준점 지도」, 길눈이 위성 없이 「지금 개찰구 앞」을 알아챔.
//   · 비콘은 소리를 내지 않고 번호만 내보냄(10~30미터). 1미터 자리가 아니라 「이 근처」 확인용
//   · iBeacon(애플 꼴)은 UUID-major-minor, Eddystone 은 네임스페이스-인스턴스, 그 밖의 블루투스 기기는 남기지 않음(사람 폰·이어폰 등 개인 기기 기록을 막음)
//   · 허락(근처 기기)이 없거나 블루투스가 꺼져 있으면 봉사자에게 말하지 않고 기록에만 남김(그리는 동안 조용히)
//   · 1분마다 몇 개가 들렸는지 앱 기록(jb_bicon)에 남겨, 올리기 전에도 협회가 역마다 비콘이 잡히는지 봄
package kr.or.ada.app.jabong

import android.annotation.SuppressLint
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.os.Handler
import android.os.Looper
import kr.or.ada.app.gilnun.Girok
import kr.or.ada.app.gilnun.SinhogiEngine
import org.json.JSONArray
import org.json.JSONObject

object JbBicon {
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
        override fun onScanFailed(errorCode: Int) { Girok.namgi("jb_bicon_mot", mapOf("e" to errorCode)) }
    }

    private fun batda(r: ScanResult) {
        val (b, jong) = beonho(r) ?: return
        val now = System.currentTimeMillis()
        deul[b] = Triple(r.rssi, now, jong)
        bunBeonho.add(b)
        if (now - bunTtae > 60000) {
            if (bunTtae > 0) Girok.namgi("jb_bicon", mapOf("su" to bunBeonho.size, "ap" to (bunBeonho.firstOrNull() ?: "").take(60)))
            bunBeonho.clear(); bunTtae = now
        }
        if (deul.size > 300) deul.entries.removeAll { now - it.value.second > 30000 }
    }

    @SuppressLint("MissingPermission")
    fun sijak(c: Context) {
        if (kyeojim) return
        val se = SinhogiEngine
        if (!se.giginItda || !se.kyeojim || !se.heorakItda) {
            Girok.namgi("jb_bicon_mot", mapOf("iyu" to (if (!se.giginItda) "gigi" else if (!se.kyeojim) "kkeojim" else "heorak")))
            return
        }
        try {
            val sc = (c.getSystemService(Context.BLUETOOTH_SERVICE) as android.bluetooth.BluetoothManager).adapter?.bluetoothLeScanner ?: return
            swim = SinhogiEngine.yeongyeolJung   // 신호기에 연결하는 중이면 끝난 뒤에 켬
            if (!swim) { sc.startScan(null, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), cb); SinhogiEngine.hunYeolim() }
            ctx = c.applicationContext
            SinhogiEngine.dareunSwigi = { swigi() }; SinhogiEngine.dareunDasi = { dasi() }
            kyeojim = true; deul.clear(); bunTtae = System.currentTimeMillis(); bunBeonho.clear()
            Girok.namgi("jb_bicon_sijak")
        } catch (e: Exception) { Girok.namgi("jb_bicon_mot", mapOf("e" to (e.message ?: "").take(60))) }
    }

    @SuppressLint("MissingPermission")
    fun kkeugi(c: Context?) {
        if (!kyeojim) return
        kyeojim = false; swim = false
        try { ((c?.getSystemService(Context.BLUETOOTH_SERVICE) as? android.bluetooth.BluetoothManager)?.adapter?.bluetoothLeScanner)?.stopScan(cb) } catch (e: Exception) {}
        if (bunBeonho.isNotEmpty()) Girok.namgi("jb_bicon", mapOf("su" to bunBeonho.size, "ap" to (bunBeonho.firstOrNull() ?: "").take(60)))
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
            ((ctx?.getSystemService(Context.BLUETOOTH_SERVICE) as? android.bluetooth.BluetoothManager)?.adapter?.bluetoothLeScanner)?.startScan(null, ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build(), cb)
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
