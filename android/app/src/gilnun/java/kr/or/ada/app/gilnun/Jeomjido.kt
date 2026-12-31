// 안드로이드 길눈 — 점지도 자료(2.2.0, 빌드 261002-A4, 대표님 지시: 점지도 따라 걷기를 안드로이드에도)
// 아이폰 길눈 Jeomjido.swift 를 그대로 옮겼습니다. 웹 길눈의 점지도 창고(jeom.php)를 함께 씁니다.
//   a=find&lat&lon  가까운 길부터      a=get&id  한 길의 점과 표시
// 되돌아가는 길(dwit) — 점을 거꾸로, 표시 이름도 거꾸로(오른쪽 꺾임 ↔ 왼쪽 꺾임 등),
//   계단과 건널목은 시작과 끝을 짝지어 바꿈(거꾸로 걸으면 끝이 시작이 됨). 아이폰 2.12.0 과 같은 셈.
// 2.7.0(묶음 b2 점지도 마저, 대표님 지시 — 아이폰 Jeomjido.swift 2.10.0~2.15.0과 같은 나스 약속)
//   a=ieum  협회가 이어 둔 길(여러 점지도를 차례로)   a=jimyeong  좌표를 곳 이름으로   a=save  점지도에 올리기
//   a=bopok  보폭 잰 것 남기기   jeom_db.php a=georim  여기 문제 있어요   jaegi.php  걸음 오차 재기
//   나만의 점지도(nae_)는 폰 안에서(NaeGil.kt), 내 문은 NaeMun(NaeGil.kt)
//   matneunGil — 걸어가실 곳에 맞는 점지도(시작 50미터 안, 끝이 목적지 80미터 안), 없으면 이어진 길
package kr.or.ada.app.gilnun

import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.sin

/** 점지도의 점 하나 */
data class JeomJeom(val lat: Double, val lon: Double, val acc: Double?, val h: Double?, val t: Double?,
                    val m: String? = null,
                    val st: Double? = null,
                    val cad: Double? = null,
                    // 다음 판(261201, 이사장님 승인 2026-12-01 「1」 — 걷는 동안 위성을 쓰지 않음) 그린 분 몸이 돈 각도의 누계(자이로, 시계 방향 +)
                    val dg: Double? = null,
                    // 걸음 좌표로 바꾼 뒤에도 남겨 두는 원래 위성 자리(차를 타는 구간의 내릴 곳·여정 목적지에만 씀). 없으면 0
                    val wonLat: Double = 0.0, val wonLon: Double = 0.0)   // 다음 판(자봉 5단계) 그린 이의 걸음 빠르기(1초에 몇 걸음) — 빠르기에 맞는 보폭으로 거리를 셈. 2.35.0 (261010-A23, 이사장님 승인 2026-10-10) 그린 이의 걸음 자리 — 점지도 거리를 걸음으로 셈   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 자봉이 탈것을 타고 가는 동안 찍힌 점(지하철·버스·에스컬레이터) — 걸음으로 안내하지 않음

/** 점지도의 표시 하나(계단, 건널목, 꺾임 등) */
data class JeomPyo(
    var lat: Double?,
    var lon: Double?,
    var name: String?,
    var kind: String?,
    var cnt: Int?,
    var mal: String?,
    var t: Double?,
    var acc: Double?,
    var dist: Double?,
    var st: Int? = null,      // 2.23.0 그린 이의 걸음 자리
    var sori: String? = null, // 2.23.0 자봉 목소리 토막(점검을 거친 mp3, 나스 sori/ 아래 자리)
    // 다음 판(261201, 이사장님 승인 2026-12-01 「1」 — 자봉 2.500.0에 맞춤) 자봉이 새로 남기는 값
    var garae: List<JeomGarae>? = null,   // 점자블록 갈림의 갈래(몇 시 쪽에 무엇)
    var mukeum: List<Int>? = null,        // 이어진 계단 칸 수 묶음(쉼터마다 한 수)
    var up: String? = null,               // 계단·에스컬레이터 오르내림(오르막·내리막)
    var jjalbeun: Boolean = false,        // 짧은 계단(끝 표시 없음, cnt 가 칸 수)
    var hwaginPilyo: Boolean = false,     // 자봉이 확인 필요로 남긴 표시(센서와 그린 분 말이 어긋남 등)
    var bangmyeon: String? = null,        // 승강장 문 번호 표지의 방면
    var wonLat: Double? = null,           // 다음 판(261201) 걸음 좌표로 바꾼 뒤에도 남겨 두는 원래 위성 자리(차 내릴 곳에만 씀)
    var wonLon: Double? = null
) {
    val ireum: String
        get() {
            val n = (name ?: "").trim()
            if (n.isNotEmpty()) return n
            val k = (kind ?: "").trim()
            return if (k.isEmpty()) "표시" else k
        }
}

/** 다음 판(261201) 점자블록 갈림의 갈래 하나 — si 는 그린 분이 그 자리에서 바라본 시계 방향 */
data class JeomGarae(val si: Int, val gal: String, val mal: String? = null,
    /** 2.508.0 (이사장님 승인 2026-12-18 16시 34분) 협회가 지도에서 찾아 붙인 길 이름과 랜드마크 */
    val gil: String? = null, val raen: String? = null) {
    /** b — 0 랜드마크로, 1 길 이름으로, 2 둘 다. 랜드마크가 없는 쪽은 길 이름으로, 그린 분이 직접 남긴 갈래는 그대로 */
    fun malGal(b: Int): String {
        val g = gil ?: return gal
        val r = raen ?: return g
        return when (b) { 1 -> g; 2 -> "$g, $r 쪽"; else -> "$r 쪽" }
    }
}

/** 다음 판(261201) 지하철역 안 길(자봉 6단계) — 역 이름·호선·도착 문 */
data class JeomYeok(val ireum: String, val hoseon: String, val chulbal: String, val dochak: String)

/** 점지도 한 길 */
data class JeomGil(
    val id: String,
    val title: String,
    val from: String,
    val to: String,
    val who: String,
    val made: String,
    val dist: Double,
    val pts: List<JeomJeom>,
    val marks: List<JeomPyo>,
    val nae: Boolean = false,       // 2.7.0 나만의 점지도(폰 안)
    val matgim: Boolean = false,    // 2.7.0 잠금말을 걸어 협회 서버에 맡겨 둠
    val ollim: Boolean = false,     // 2.7.0 모두가 쓰도록 점지도에 올림
    val stride: Double? = null,     // 2.35.0 그린 이의 보폭(미터) — 그린 이 걸음 × 그린 이 보폭 ÷ 내 보폭으로 걸음 수를 말씀드림
    /** 2.79.0 (261026-A67, 이사장님 승인 2026-10-26 「1」, 아이폰 2.114.0과 같음) 점지도 등급 A·B·C와 고칠 곳(그린 이 걸음 자리) — 협회 점검이 매김 */
    val deunggeup: String = "",
    val gochilSt: List<Int> = emptyList(),
    /** 다음 판(자봉 5단계) 그린 이가 세 번 잰 보폭 [빠르기, 보폭] — 협회 서버 bopok_gochim.jeom */
    val bopokJeom: List<DoubleArray>? = null,
    /** 다음 판(261201) 지하철역 안 길이면 역 정보(아니면 null) */
    val yeok: JeomYeok? = null,
    /** 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 점이 걸음 좌표(그린 분 걸음 × 보폭과 몸이 돈 각도로 이은 자리)인가 */
    val georeumJwa: Boolean = false,
    /** 다음 판(261201) 길의 처음·끝 원래 위성 자리(여정 목적지 이름표에만 씀, 걷는 안내에는 쓰지 않음) */
    val wonSijak: Pair<Double, Double>? = null,
    val wonKkeut: Pair<Double, Double>? = null
) {
    /** 다음 판(261201, 이사장님 승인 2026-12-01 「1」 — 걷는 동안 위성을 쓰지 않음)
     *  점지도의 점을 위성 자리 대신 「그린 분 걸음 × 보폭」과 「그린 분 몸이 돈 각도(자이로)」로만 이어 다시 그림.
     *  위성은 건물 사이·지하에서 수십 미터씩 튀어(12-01 약수역 기록 가운데값 48미터) 꺾이는 곳·거리·표시 자리를 틀리게 만들기 때문.
     *  그린 분 처음 방향을 위쪽(0도)으로 둔 걸음 좌표 — 땅 위 실제 방위가 아니라 길의 모양만 담음.
     *  걸음 자리(st)·각도(dg)·보폭이 모자라면 null(위성 없이 안내할 수 없는 길) */
    fun georeumJwapyo(): JeomGil? {
        if (georeumJwa) return this
        val sb = stride ?: return null
        if (pts.size < 3) return null
        if (pts.count { it.st != null && it.dg != null } < pts.size * 8 / 10) return null
        val jin = pts.filter { it.lat != 0.0 && it.lon != 0.0 }
        val la0 = jin.firstOrNull()?.lat ?: 37.5665
        val lo0 = jin.firstOrNull()?.lon ?: 126.978
        val dg0 = pts.mapNotNull { it.dg }.take(5).let { if (it.isEmpty()) 0.0 else it.average() }
        val kosin = Math.cos(la0 * Math.PI / 180).let { if (it < 0.2) 0.2 else it }
        var x = 0.0; var y = 0.0
        var apSt: Double? = null; var apDg: Double? = null
        val out = ArrayList<JeomJeom>()
        for (p in pts) {
            val st = p.st; val dg = p.dg ?: apDg
            if (st != null && apSt != null && dg != null && p.m == null) {
                val c = p.cad
                val bj = bopokJeom
                val bo = if (bj != null && c != null) bopokBbareugi(bj, c, sb) else sb
                val d = Math.abs(st - apSt) * bo
                val th = (dg - dg0) * Math.PI / 180
                x += d * Math.sin(th); y += d * Math.cos(th)
            }
            if (st != null) apSt = st
            if (dg != null) apDg = dg
            out.add(p.copy(lat = la0 + y / 111320.0, lon = lo0 + x / (111320.0 * kosin), acc = 0.0, wonLat = p.lat, wonLon = p.lon))
        }
        // 표시는 그린 분 걸음 자리(st)로 걸음 좌표 위에 놓음. 걸음 자리가 없는 옛 표시는 원래 위성 자리에서 가장 가까운 점으로
        val ma = ArrayList<JeomPyo>()
        for (m in marks) {
            var k = -1
            val mst = m.st
            if (mst != null) { var bd = 1e9; for ((i, q) in pts.withIndex()) { val s0 = q.st ?: continue; val d = Math.abs(s0 - mst); if (d < bd) { bd = d; k = i } } }
            if (k < 0) {
                val la = m.lat; val lo = m.lon
                if (la != null && lo != null && la != 0.0) { var bd = 1e9; for ((i, q) in pts.withIndex()) { if (q.lat == 0.0) continue; val d = Wichi.geori(la, lo, q.lat, q.lon); if (d < bd) { bd = d; k = i } } }
            }
            if (k < 0) continue
            val x2 = m.copy(); x2.wonLat = m.lat; x2.wonLon = m.lon; x2.lat = out[k].lat; x2.lon = out[k].lon
            ma.add(x2)
        }
        return copy(pts = out, marks = ma, georeumJwa = true,
            wonSijak = jin.firstOrNull()?.let { it.lat to it.lon }, wonKkeut = jin.lastOrNull()?.let { it.lat to it.lon })
    }

    /** 2.7.0 아이폰 JSONEncoder(JeomGil Codable)와 같은 꼴 — 맡기기(잠가 보냄)와 폰 안 담기에 씀. 없는 값은 넣지 않음 */
    fun json(): JSONObject {
        val o = JSONObject()
        o.put("id", id); o.put("title", title); o.put("from", from); o.put("to", to)
        o.put("who", who); o.put("made", made); o.put("dist", dist)
        val pa = JSONArray()
        for (p in pts) {
            val d = JSONObject()
            d.put("lat", p.lat); d.put("lon", p.lon)
            p.acc?.let { d.put("acc", it) }; p.h?.let { d.put("h", it) }; p.t?.let { d.put("t", it) }
            p.m?.let { d.put("m", it) }   // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09)
            p.st?.let { d.put("st", it) }   // 2.35.0
            p.cad?.let { d.put("cad", it) }; p.dg?.let { d.put("dg", it) }   // 다음 판(261201) 걸음 좌표에 씀
            pa.put(d)
        }
        o.put("pts", pa)
        stride?.let { o.put("stride", it) }   // 2.35.0
        // 다음 판(261201) 폰 안에 담은 길도 걸음 좌표로 걸을 수 있게 보폭 세 번 잰 것·등급을 함께 담음
        bopokJeom?.let { bj -> o.put("bopok_gochim", JSONObject().put("jeom", JSONArray().apply { bj.forEach { put(JSONArray().put(it[0]).put(it[1])) } })) }
        if (deunggeup.isNotEmpty()) o.put("deunggeup", deunggeup)
        val ma = JSONArray()
        for (m in marks) {
            val d = JSONObject()
            m.lat?.let { d.put("lat", it) }; m.lon?.let { d.put("lon", it) }
            m.name?.let { d.put("name", it) }; m.kind?.let { d.put("kind", it) }
            m.cnt?.let { d.put("cnt", it) }; m.mal?.let { d.put("mal", it) }
            m.t?.let { d.put("t", it) }; m.acc?.let { d.put("acc", it) }; m.dist?.let { d.put("dist", it) }
            // 2.30.0 (점검) 걸음 자리와 목소리 토막도 담음 — 예전엔 빠져 나만의 점지도·맡긴 길에서 목소리 토막이 사라졌음(아이폰은 담고 있었음)
            m.st?.let { d.put("st", it) }; m.sori?.let { d.put("sori", it) }
            // 다음 판(261201) 자봉 새 값 — 폰 안에 담은 길에서도 사라지지 않게
            m.garae?.let { ga -> d.put("garaeMok", JSONArray().apply { ga.forEach { x -> put(JSONObject().put("si", x.si).put("gal", x.gal).apply { x.mal?.let { put("mal", it) }; x.gil?.let { put("gil", it) }; x.raen?.let { put("raen", it) } }) } }) }
            m.mukeum?.let { mk -> d.put("mukeum", JSONArray().apply { mk.forEach { put(it) } }) }
            m.up?.let { d.put("up", it) }
            if (m.jjalbeun) d.put("jjalbeun", true)
            if (m.hwaginPilyo) d.put("hwaginPilyo", true)
            m.bangmyeon?.let { d.put("bangmyeon", it) }
            ma.put(d)
        }
        o.put("marks", ma)
        yeok?.let { y -> o.put("yeok", JSONObject().put("ireum", y.ireum).put("hoseon", y.hoseon)) }   // 다음 판(261201)
        o.put("nae", nae); o.put("matgim", matgim); o.put("ollim", ollim)
        return o
    }

    /** 되돌아가는 길 — 점을 거꾸로, 표시 이름도 거꾸로(오른쪽 꺾임 ↔ 왼쪽 꺾임 등) */
    fun dwit(): JeomGil {
        val out = ArrayList<JeomPyo>()
        for (m in marks) {
            val x = m.copy()
            x.sori = null   // 2.23.0 되돌아가는 길에서는 목소리 토막을 들려 드리지 않음(방향이 거꾸로라서)
            m.name?.let { x.name = DWIT[it] ?: it }
            m.kind?.let { x.kind = DWIT[it] ?: it }
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 거꾸로 걸으면 — 갈래는 바라보는 쪽이 반대라 6시간 돌림, 짧은 계단은 오르내림이 뒤바뀜
            x.garae = m.garae?.map { g -> g.copy(si = (g.si + 5) % 12 + 1) }   // 12시→6시, 3시→9시, 6시→12시
            if (m.jjalbeun) x.up = upDwit(m.up)
            out.add(x)
        }
        // 다음 판(261201) 표시가 모두 그린 이 걸음 자리(st)를 가졌으면 짝 찾기를 걸음 자리 차례로 — 역 안처럼 위성이 수십 미터 흔들리는 곳에서
        //   위성 자리로 짝을 찾으면 다른 계단 끝과 짝지을 수 있음
        val stDa = marks.isNotEmpty() && marks.all { it.st != null }
        // 2.12.0(아이폰) 계단과 건널목은 시작과 끝을 짝지어 바꿈 — 거꾸로 걸으면 끝이 시작이 됨
        fun jari(m: JeomPyo): Int {
            if (stDa) return m.st ?: -1
            val la = m.lat
            val lo = m.lon
            if (la == null || lo == null || la == 0.0) return -1
            var b = -1
            var bd = 1e9
            for ((k, p) in pts.withIndex()) {
                val d = Wichi.geori(la, lo, p.lat, p.lon)
                if (d < bd) { bd = d; b = k }
            }
            return b
        }
        val ix = marks.map { jari(it) }
        fun gyedan(n: String) = n.contains("계단")
        fun geonneol(n: String) = n.contains("횡단보도") || n.contains("건널목")
        // 2.32.0 (261009-A20, 이사장님 승인 2026-10-09) 에스컬레이터도 계단처럼 짝을 바꿈 — 예전엔 오름·내림만 그 자리에서 뒤집어
        //   거꾸로 걸을 때 먼저 닿는 원래 내림 자리에서 "에스컬레이터 내림", 원래 타던 자리에서 "내려감"으로 거꾸로 알렸음.
        //   이제 원래 내림 자리가 타는 곳(방향을 뒤집어 "에스컬레이터 내려감/올라감"), 원래 타던 자리가 "에스컬레이터 내림"
        fun eseu(n: String) = n.contains("에스컬레이터")
        fun elli(n: String) = n == "엘리베이터 탐" || n == "엘리베이터 내림"   // 다음 판(261201) 자봉 역 안 엘리베이터 짝
        fun kkeutIn(n: String) = if (eseu(n) || elli(n)) n.contains("내림") else n.contains("끝")
        val sseun = HashSet<Int>()
        for ((n, m) in marks.withIndex()) {
            val nm = m.ireum
            val gy = gyedan(nm)
            val gn = geonneol(nm)
            val es = eseu(nm)
            val el = elli(nm)
            // 다음 판(261201) 짧은 계단(「계단 3칸」)은 끝 표시가 없음 — 뒤에 오는 다른 계단의 끝과 짝짓지 않음
            if (!(gy || gn || es || el) || m.jjalbeun || kkeutIn(nm) || ix[n] < 0) continue
            var e: Int? = null
            for ((k, q) in marks.withIndex()) {
                if (k == n || sseun.contains(k) || ix[k] < ix[n] || !kkeutIn(q.ireum) || q.jjalbeun) continue
                val qn = q.ireum
                if (!(if (es) eseu(qn) else if (el) elli(qn) else if (gy) gyedan(qn) else geonneol(qn))) continue
                val ee = e
                if (ee == null || ix[k] < ix[ee]) e = k
            }
            val ek = e ?: continue
            sseun.add(ek); sseun.add(n)
            if (es) {
                out[ek].name = DWIT[nm] ?: nm
                out[ek].kind = m.kind?.let { DWIT[it] ?: it }
                out[ek].up = upDwit(m.up)
                out[n].name = marks[ek].ireum
                out[n].kind = marks[ek].kind
                out[n].up = null
            } else if (el) {
                out[ek].name = "엘리베이터 탐"
                out[n].name = "엘리베이터 내림"
            } else if (gy) {
                out[ek].name = DWIT[nm] ?: nm
                out[ek].cnt = m.cnt
                // 다음 판(261201) 이어진 계단 묶음은 차례를 거꾸로, 오르내림은 뒤집음, 확인 필요와 그린 분 말은 시작 쪽으로 옮김
                out[ek].mukeum = m.mukeum?.reversed()
                out[ek].up = upDwit(m.up)
                out[ek].hwaginPilyo = m.hwaginPilyo
                if (out[ek].mal.isNullOrEmpty()) out[ek].mal = m.mal
                out[n].name = "계단 끝"
                out[n].cnt = null
                out[n].mukeum = null; out[n].up = null; out[n].hwaginPilyo = false; out[n].mal = null
            } else {
                out[ek].name = nm
                out[ek].dist = m.dist
                out[n].name = marks[ek].ireum
            }
        }
        // 2.76.0 (261025-A64, 아이폰 2.109.0과 같음) 굽은 길도 짝을 바꿈 — 원래 끝 자리가 시작이 되고, 방향은 거울처럼(3시 ↔ 9시), 걸음 수는 그대로
        for ((n, m) in marks.withIndex()) {
            if (!m.ireum.contains("굽은 길") || !m.ireum.contains("시작") || ix[n] < 0 || sseun.contains(n)) continue
            var e: Int? = null
            for ((k, q) in marks.withIndex()) {
                if (k == n || sseun.contains(k) || ix[k] < ix[n] || q.ireum != "굽은 길 끝") continue
                val ee = e
                if (ee == null || ix[k] < ix[ee]) e = k
            }
            val ek = e ?: continue
            sseun.add(ek); sseun.add(n)
            val h = Regex("(1[0-2]|[1-9])시").find(m.ireum)?.value?.dropLast(1)?.toIntOrNull()
            out[ek].name = if (h != null) "${if (h == 12) 12 else 12 - h}시 방향으로 굽은 길 시작" else "굽은 길 시작"
            out[ek].cnt = m.cnt
            out[ek].dist = m.dist
            out[n].name = "굽은 길 끝"
            out[n].cnt = null
        }
        // 짝이 없는 건널목 끝은 거꾸로 걸으면 건너기 시작
        for ((n, m) in marks.withIndex()) {
            if (sseun.contains(n) || !geonneol(m.ireum) || !m.ireum.contains("끝")) continue
            out[n].name = m.ireum.replace("끝", "시작")
        }
        return copy(pts = pts.reversed(), marks = out.reversed(), from = to, to = from, wonSijak = wonKkeut, wonKkeut = wonSijak)
    }

    companion object {
        /** 다음 판(자봉 5단계) 빠르기(1초에 걸음) → 보폭, 세 번 잰 점 사이를 이음(JeomEngine 과 같은 셈 — 걸음 좌표 만들 때 씀) */
        fun bopokBbareugi(d: List<DoubleArray>, cad: Double, gibon: Double): Double {
            val s = d.filter { it.size == 2 }.sortedBy { it[0] }
            if (s.size < 2 || cad <= 0) return gibon
            if (cad <= s[0][0]) return s[0][1]
            if (cad >= s[s.size - 1][0]) return s[s.size - 1][1]
            for (i in 0 until s.size - 1) if (cad >= s[i][0] && cad <= s[i + 1][0]) {
                val p = s[i + 1][0] - s[i][0]
                return s[i][1] + (if (p > 0) (cad - s[i][0]) / p else 0.0) * (s[i + 1][1] - s[i][1])
            }
            return gibon
        }

        /** 다음 판(261201) 거꾸로 걸으면 오르막은 내리막 */
        fun upDwit(u: String?): String? = when (u) { "오르막" -> "내리막"; "내리막" -> "오르막"; else -> u }

        val DWIT: Map<String, String> = mapOf(
            // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 유턴 — 거꾸로 걸으면 도는 쪽이 거울처럼(3시 ↔ 9시)
            "3시 방향으로 유턴" to "9시 방향으로 유턴", "9시 방향으로 유턴" to "3시 방향으로 유턴",
            "왼쪽으로 꺾임" to "3시 방향으로 꺾임", "오른쪽으로 꺾임" to "9시 방향으로 꺾임",
        // 2.21.0 시계 방향 꺾임 — 거꾸로 걸으면 거울처럼(2시 ↔ 10시)
        "1시 방향으로 꺾임" to "11시 방향으로 꺾임", "2시 방향으로 꺾임" to "10시 방향으로 꺾임", "3시 방향으로 꺾임" to "9시 방향으로 꺾임",
        "4시 방향으로 꺾임" to "8시 방향으로 꺾임", "5시 방향으로 꺾임" to "7시 방향으로 꺾임", "7시 방향으로 꺾임" to "5시 방향으로 꺾임",
        "8시 방향으로 꺾임" to "4시 방향으로 꺾임", "9시 방향으로 꺾임" to "3시 방향으로 꺾임", "10시 방향으로 꺾임" to "2시 방향으로 꺾임",
        "11시 방향으로 꺾임" to "1시 방향으로 꺾임",
            "올라가는 계단 시작" to "내려가는 계단 시작", "내려가는 계단 시작" to "올라가는 계단 시작",
            "오름턱" to "내림턱", "내림턱" to "오름턱",
            "오르막" to "내리막", "내리막" to "오르막",   // 261126 자봉 새 지점어 — 거꾸로 걸으면 오르막이 내리막
            // 2.76.0 점자블록 — 거꾸로 걸으면 끊김과 이어짐이 뒤바뀜
            "점자블록 끊김" to "점자블록 다시 이어짐", "점자블록 다시 이어짐" to "점자블록 끊김", "점자블록 있음" to "점자블록 끊김",
            "낙상 주의 시작 3시 쪽" to "낙상 주의 시작 9시 쪽", "낙상 주의 시작 9시 쪽" to "낙상 주의 시작 3시 쪽",   // 2.35.0 거꾸로 걸으면 위험한 쪽도 거울처럼
            "횡단보도 건너기 시작" to "횡단보도 건너기 끝", "횡단보도 건너기 끝" to "횡단보도 건너기 시작",
            "엘리베이터 올라감" to "엘리베이터 내려감", "엘리베이터 내려감" to "엘리베이터 올라감",
            // 2.30.0 (점검) 자봉 표시의 탈것 짝 — 거꾸로 걸으면 오름과 내림, 탐과 내림이 바뀜(아이폰과 같음)
            "에스컬레이터 올라감" to "에스컬레이터 내려감", "에스컬레이터 내려감" to "에스컬레이터 올라감",
            "지하철 탐" to "지하철 내림", "지하철 내림" to "지하철 탐",
            "버스 탐" to "버스 내림", "버스 내림" to "버스 탐"
        )

        fun batgi(o: JSONObject): JeomGil {
            val pts = ArrayList<JeomJeom>()
            val pa: JSONArray? = o.optJSONArray("pts")
            if (pa != null) for (i in 0 until pa.length()) {
                val p = pa.optJSONObject(i) ?: continue
                val st = Jeomjido.su(p, "st"); val dg = Jeomjido.su(p, "dg")
                // 다음 판(261201) 위성 자리가 없는 점(역 안·지하)도 걸음 자리와 각도가 있으면 버리지 않음 — 걸음 좌표로 이음
                val la = Jeomjido.su(p, "lat") ?: (if (st != null && dg != null) 0.0 else null) ?: continue
                val lo = Jeomjido.su(p, "lon") ?: (if (st != null && dg != null) 0.0 else null) ?: continue
                if ((la == 0.0 || lo == 0.0) && (st == null || dg == null)) continue
                val tm = if (p.isNull("m")) "" else p.optString("m", "")
                pts.add(JeomJeom(la, lo, Jeomjido.su(p, "acc"), Jeomjido.su(p, "h"), Jeomjido.su(p, "t"), tm.ifEmpty { null }, st, Jeomjido.su(p, "cad"), dg))
            }
            // 2.30.0 (점검 — 자봉 앱과 잇기) 자봉은 위성이 흐린 자리(지하·실내)의 표시를 위치 없이 올림. 예전엔 그런 표시를 버려
            // 지하 계단·문 표시가 사라졌음 — 같은 걸음 자리(st), 없으면 가까운 때(t)의 위치 있는 점으로 채움(아이폰과 같음)
            class WonJeom(val st: Double?, val t: Double?, val lat: Double, val lon: Double)
            val won = ArrayList<WonJeom>()
            if (pa != null) for (i in 0 until pa.length()) {
                val p = pa.optJSONObject(i) ?: continue
                val la = Jeomjido.su(p, "lat") ?: continue
                val lo = Jeomjido.su(p, "lon") ?: continue
                if (la == 0.0 || lo == 0.0) continue
                won.add(WonJeom(Jeomjido.su(p, "st"), Jeomjido.su(p, "t"), la, lo))
            }
            fun chaeum(m: JSONObject): Pair<Double, Double>? {
                Jeomjido.su(m, "st")?.let { st -> won.filter { it.st != null }.minByOrNull { Math.abs(it.st!! - st) }?.let { return it.lat to it.lon } }
                Jeomjido.su(m, "t")?.let { t -> won.filter { it.t != null }.minByOrNull { Math.abs(it.t!! - t) }?.let { return it.lat to it.lon } }
                return null
            }
            val marks = ArrayList<JeomPyo>()
            val ma: JSONArray? = o.optJSONArray("marks")
            if (ma != null) for (i in 0 until ma.length()) {
                val m = ma.optJSONObject(i) ?: continue
                var mla = Jeomjido.su(m, "lat")
                var mlo = Jeomjido.su(m, "lon")
                if (mla == null || mlo == null || mla == 0.0 || mlo == 0.0) chaeum(m)?.let { mla = it.first; mlo = it.second }
                marks.add(JeomPyo(
                    mla, mlo,
                    Jeomjido.geulOrNull(m, "name"), Jeomjido.geulOrNull(m, "kind"),
                    Jeomjido.su(m, "cnt")?.toInt(), Jeomjido.geulOrNull(m, "mal"),
                    Jeomjido.su(m, "t"), Jeomjido.su(m, "acc"), Jeomjido.su(m, "dist"),
                    Jeomjido.su(m, "st")?.toInt()
                ))
                // 2.30.0 폰 안에 담아 둔 길(json())은 목소리 토막을 표시 안에 담음
                val ms = m.optString("sori", "")
                if (ms.endsWith(".mp3")) marks.last().sori = ms
                // 다음 판(261201, 이사장님 승인 2026-12-01 「1」) 자봉 2.500.0 새 값
                marks.last().apply {
                    garae = m.optJSONArray("garaeMok")?.let { a -> (0 until a.length()).mapNotNull { a.optJSONObject(it) }
                        .mapNotNull { x -> val si = x.optInt("si", 0); val gal = x.optString("gal", "").trim()
                            if (si in 1..12 && gal.isNotEmpty()) JeomGarae(si, gal, x.optString("mal", "").trim().ifEmpty { null }, x.optString("gil", "").trim().ifEmpty { null }, x.optString("raen", "").trim().ifEmpty { null }) else null }
                        .takeIf { it.isNotEmpty() } }
                    mukeum = m.optJSONArray("mukeum")?.let { a -> (0 until a.length()).map { a.optInt(it, 0) }.filter { it in 1..200 }.takeIf { it.size >= 2 } }
                    up = Jeomjido.geulOrNull(m, "up")?.takeIf { it == "오르막" || it == "내리막" }
                    jjalbeun = m.optBoolean("jjalbeun", false)
                    hwaginPilyo = m.optBoolean("hwaginPilyo", false)
                    bangmyeon = Jeomjido.geulOrNull(m, "bangmyeon")?.trim()?.ifEmpty { null }
                }
            }
            // 2.23.0 목소리 따라 걷기 — 받아쓰기·mp3 를 거친 토막만, 같은 걸음 자리의 표시에 붙임(이사장님 확정 방식)
            val sa: JSONArray? = o.optJSONArray("sori")
            if (sa != null) for (i in 0 until sa.length()) {
                val t = sa.optJSONObject(i) ?: continue
                val pail = t.optString("pail", "")
                val st = Jeomjido.su(t, "st")?.toInt() ?: continue
                if (!pail.endsWith(".mp3")) continue
                val pn = t.optString("pyosi", "")
                val k = marks.indexOfFirst { it.st == st && it.sori == null && (pn.isEmpty() || it.name == pn) }.takeIf { it >= 0 }
                    ?: marks.indexOfFirst { it.st == st && it.sori == null }.takeIf { it >= 0 } ?: continue
                marks[k].sori = pail
            }
            // 다음 판(자봉 5단계) 협회가 고른 그린 이의 말(malgil, goreum) — 같은 걸음 자리(3걸음 안) 표시에 덧붙이고, 없으면 말 표시로 끼움
            o.optJSONArray("malgil")?.let { ga ->
                for (i in 0 until ga.length()) {
                    val x = ga.optJSONObject(i) ?: continue
                    if (!x.optBoolean("goreum", false)) continue
                    val ml = x.optString("mal", "").trim(); val st = Jeomjido.su(x, "st")?.toInt() ?: continue
                    if (ml.isEmpty()) continue
                    val k = marks.indexOfFirst { val s0 = it.st ?: -99; s0 in (st - 3)..(st + 3) && it.mal.isNullOrEmpty() && it.kind != "malgil" }
                    if (k >= 0) marks[k].mal = "그린 분이 남긴 말입니다. $ml"
                    else chaeum(JSONObject().put("st", st))?.let { c -> marks.add(JeomPyo(c.first, c.second, "그린 분이 남긴 말", "malgil", null, ml, null, null, null, st)) }
                }
                marks.sortBy { it.st ?: 0 }
            }
            val bopokJeom = o.optJSONObject("bopok_gochim")?.optJSONArray("jeom")?.let { a ->
                (0 until a.length()).mapNotNull { i -> a.optJSONArray(i)?.takeIf { it.length() == 2 }?.let { doubleArrayOf(it.optDouble(0), it.optDouble(1)) } }.takeIf { it.size >= 2 }
            }
            return JeomGil(
                Jeomjido.gul(o, "id"), Jeomjido.gul(o, "title"), Jeomjido.gul(o, "from"), Jeomjido.gul(o, "to"),
                Jeomjido.gul(o, "who"), Jeomjido.gul(o, "made"), Jeomjido.su(o, "dist") ?: 0.0, pts, marks,
                o.optBoolean("nae", false), o.optBoolean("matgim", false), o.optBoolean("ollim", false),
                // 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙, 아이폰과 같음) 그린 분 보폭이 잘못 재어졌어도 길을 버리지 않음 —
                //   세 번 잰 보폭 가운데값, 없으면 내 보폭(그린 분 걸음 수를 그대로 말씀드림). 위성 거리로 메우지 않음
                (Jeomjido.su(o, "stride")?.takeIf { it > 0.3 && it < 1.2 }
                    ?: bopokJeom?.map { it[1] }?.filter { it > 0.2 && it < 1.2 }?.sorted()?.let { bs -> if (bs.isEmpty()) null else bs[bs.size / 2] }
                    ?: Seoljeong.bopok.let { b -> if (b > 0.3 && b < 1.2) b else 0.7 }),
                Jeomjido.gul(o, "deunggeup"),
                o.optJSONArray("gochil_st")?.let { a -> (0 until a.length()).map { a.optInt(it) } } ?: emptyList(),
                bopokJeom,
                // 다음 판(261201) 지하철역 안 길 — 출발·도착 이름은 자봉이 정한 from·to(「3호선 약수역 5번 출구」·「… 승강장 문 4-2 앞」)
                o.optJSONObject("yeok")?.let { y ->
                    val ir = y.optString("ireum", "").trim()
                    if (ir.isEmpty()) null else JeomYeok(ir, y.optString("hoseon", "").trim(), Jeomjido.gul(o, "from"), Jeomjido.gul(o, "to"))
                }
            )
        }
    }
}

/** 점지도 목록의 한 줄(가까운 길부터) */
data class JeomMok(
    val id: String,
    val title: String,
    val from: String,
    val to: String,
    val who: String,
    val dist: Double,
    val near: Double,
    val pyo: Int,
    val slat: Double, val slon: Double, val elat: Double, val elon: Double,
    val deunggeup: String = ""   // 2.79.0 점지도 등급
) {
    /** 화면 제목에 쓰는 이름 */
    val ireum: String get() = if (title.isEmpty()) "${from}에서 ${to}까지" else title

    /** 목록 줄 말 — 아이폰 julMal 과 같음 */
    val julMal: String
        get() {
            var m = ireum
            m += ", ${Jeomjido.geoMal(dist)}"
            if (near >= 0) m += if (near < 15) ", 지금 이 길 위" else ", 여기서 ${Jeomjido.geoMal(near)}"
            if (deunggeup.isNotEmpty()) m += ", ${deunggeup}급"   // 2.79.0
            if (pyo > 0) m += ", 표시 ${pyo}개"
            if (who.isNotEmpty()) m += ", 그린 분 $who"
            return m
        }
}

/** 2.7.0 걸을 길 한 구간(여러 점지도를 이어 걸을 때 구간이 여럿) — 아이폰 JeomGugan */
data class JeomGugan(val id: String, val dwit: Boolean) {
    fun json(): JSONObject = JSONObject().put("id", id).put("dwit", dwit)
    companion object {
        fun batgi(o: JSONObject?): JeomGugan? {
            if (o == null) return null
            val id = Jeomjido.gul(o, "id")
            return if (id.isEmpty()) null else JeomGugan(id, o.optBoolean("dwit", false))
        }
    }
}

/** 2.7.0 이어진 길 한 줄 — 아이폰 JeomIeum */
data class JeomIeum(val from: String, val to: String, val dist: Double, val gugan: List<JeomGugan>) {
    val id: String get() = gugan.joinToString(",") { it.id + (if (it.dwit) "|r" else "") }
    val julMal: String get() = "${from}에서 ${to}까지 — 길 ${gugan.size}개 이어서, ${Jeomjido.geoMal(dist)}"
}

/** 2.7.0 걸어가실 곳(아이폰 Jangso 와 같은 네 값 — 다른 묶음의 Jangso 에 기대지 않으려고 따로 둠) */
data class JeomMokjeok(val ireum: String, val juso: String, val lat: Double, val lon: Double) {
    fun json(): JSONObject = JSONObject().put("ireum", ireum).put("juso", juso).put("lat", lat).put("lon", lon)
    companion object {
        fun batgi(o: JSONObject?): JeomMokjeok? {
            if (o == null) return null
            val la = Jeomjido.su(o, "lat") ?: return null
            val lo = Jeomjido.su(o, "lon") ?: return null
            return JeomMokjeok(Jeomjido.gul(o, "ireum"), Jeomjido.gul(o, "juso"), la, lo)
        }
    }
}

/** 2.7.0 점지도로 걸을지 여쭐 때 — 아이폰 JeomMuleum(안드로이드 b1 Annae.kt 의 한 점지도짜리 JeomMuleum 과 이름이 겹치지 않게 따로) */
data class JeomYeojjum(val mok: JeomMokjeok, val julMal: String, val gugan: List<JeomGugan>,
                       val hubo: List<JeomHubo> = emptyList(),   // 2.109.0 맞는 점지도가 여럿이면 등급 높은 것부터
                       val geotdeon: Boolean = false)   // 2.516.18 셋째 과제 점지도 말 어긋남(이사장님 12-30 23시 45분 「1」, 두 폰 같음) 이미 걷던 중에 찾은 점지도인가

/** 2.109.0 (261126 이사장님 지시 「A등급부터 C등급까지 소개하고 제공」) 걸어가실 곳에 맞는 점지도 후보 하나 — 아이폰 JeomHubo */
data class JeomHubo(val mal: String, val gugan: List<JeomGugan>, val deunggeup: String, val geori: Double) {
    val deungMal: String get() = (if (deunggeup.isEmpty()) "등급 매기기 전 " else "${deunggeup}급 ") + mal + (if (geori > 0) ", ${Jeomjido.geoMal(geori)}" else "")
}

/** 2.7.0 걸음 오차 재기 목록 한 줄 */
data class JaegiJul(val id: Int, val mal: String)

object Jeomjido {
    /** 2.7.0 여기 문제 있어요 — 여섯 가지(아이폰과 같은 말) */
    val MUNJE = listOf("점자블록이 없어졌습니다", "공사 중입니다", "무엇인가 길을 막고 있습니다",
        "소리 안내가 나지 않습니다", "바닥이 파였거나 턱이 생겼습니다", "그 밖의 문제")

    private val il = Executors.newFixedThreadPool(2)
    private val mainH = android.os.Handler(android.os.Looper.getMainLooper())

    fun jari(la: Double, lo: Double): Map<String, String> =
        mapOf("lat" to String.format(Locale.US, "%.7f", la), "lon" to String.format(Locale.US, "%.7f", lo))

    /** 가까운 점지도부터(내 자리 기준) — 못 받으면 null */
    fun gakkaun(la: Double, lo: Double, kkeut: (List<JeomMok>?) -> Unit) {
        Tongsin.json("jeom.php", mapOf("a" to "find") + jari(la, lo)) { o ->
            if (o == null) { kkeut(null); return@json }
            val out = ArrayList<JeomMok>()
            val rows = o.optJSONArray("rows")
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val id = gul(r, "id")
                if (id.isEmpty()) continue
                out.add(JeomMok(
                    id, gul(r, "title"), gul(r, "from"), gul(r, "to"), gul(r, "who"),
                    su(r, "dist") ?: 0.0, su(r, "near") ?: -1.0, (su(r, "marks") ?: 0.0).toInt(),
                    su(r, "slat") ?: 0.0, su(r, "slon") ?: 0.0, su(r, "elat") ?: 0.0, su(r, "elon") ?: 0.0,
                    gul(r, "deunggeup")
                ))
            }
            kkeut(out)
        }
    }

    /** 한 길 불러오기 — 못 받으면 null. 2.7.0 나만의 점지도(nae_)는 폰 안에서 */
    fun bulleoogi(id: String, kkeut: (JeomGil?) -> Unit) {
        if (id.startsWith("nae_")) { val g = NaeGil.chatgi(id); mainH.post { kkeut(g) }; return }
        Tongsin.json("jeom.php", mapOf("a" to "get", "id" to id), 20000) { o ->
            kkeut(o?.let { JeomGil.batgi(it) })
        }
    }

    // MARK: 2.109.0 맞는 점지도 후보 모두(아이폰 matneunGilDeul)

    /** 등급 높은 것부터(A·B·C·등급 없음), 같으면 목적지에 가까운 것부터 세 개까지. 통신이 막히면 두 번 더 물음 — 끝내 못 받으면 null, 없으면 빈 목록 */
    /** 2.504.0 (261210-A108, 이사장님 승인 「1」 — 점지도는 불변의 원칙, 아이폰 mokjeokJeomGil 과 같음) 목적지까지 닿는 점지도 — 내가 시작점에서 멀리 있어도 찾음.
     *  끝이 목적지 80미터 안이면 그대로, 시작이 목적지 80미터 안이면 되돌아가는 길로. 등급 높은 것, 같으면 시작점이 나에게 가까운 것 */
    class MokjeokJeom(val id: String, val dwit: Boolean, val sijak: JeomMokjeok, val mal: String, val deunggeup: String)
    /** 2.515.0 (261223-A143, 이사장님 12-23 승인 「그래. 급해」, 아이폰과 같음) 점지도 시작점에 들를 만한가 — 시작점이 1킬로미터 안이고, 목적지보다 가까우며, 들러 가도 많이 돌지 않을 때만 */
    fun deulreolManhan(la: Double, lo: Double, mok: JeomMokjeok, sijak: JeomMokjeok): Boolean {
        val eo = Wichi.geori(la, lo, sijak.lat, sijak.lon); val jik = Wichi.geori(la, lo, mok.lat, mok.lon)
        return eo <= 1000 && eo < jik && eo + Wichi.geori(sijak.lat, sijak.lon, mok.lat, mok.lon) <= jik * 1.8 + 100
    }
    /** 들르지 않을 때 드리는 말 */
    fun andeulleumMal(la: Double, lo: Double, mok: JeomMokjeok, sijak: JeomMokjeok): String {
        val eo = Wichi.geori(la, lo, sijak.lat, sijak.lon)
        val gakka = Wichi.geori(la, lo, mok.lat, mok.lon) <= eo || eo <= 1000
        return "점지도는 ${sijak.ireum}에서 시작합니다. " + (if (gakka) "그곳으로 돌아가지 않고 ${mok.ireum} 쪽으로 바로 안내합니다."
            else "지금은 그곳에서 멀어 ${mok.ireum} 쪽으로 바로 안내하고, 점지도 시작점 가까이에 가시면 점지도로 안내합니다.")
    }
    fun mokjeokJeomGil(meLa: Double?, meLo: Double?, mok: JeomMokjeok, kkeut: (MokjeokJeom?) -> Unit) {
        gakkaun(mok.lat, mok.lon) { r ->
            if (r == null) { kkeut(null); return@gakkaun }
            fun sun(d: String): Int { val u = d.uppercase(); return if (u == "A") 0 else if (u == "B") 1 else if (u == "C") 2 else 3 }
            var best: Triple<MokjeokJeom, Int, Double>? = null
            for (m in r) {
                if (m.slat == 0.0 || m.elat == 0.0) continue
                val ap = Wichi.geori(mok.lat, mok.lon, m.elat, m.elon)
                val dw = Wichi.geori(mok.lat, mok.lon, m.slat, m.slon)
                val dwit = if (ap <= 80 && ap <= dw) false else if (dw <= 80) true else continue
                val sla = if (dwit) m.elat else m.slat; val slo = if (dwit) m.elon else m.slon
                val sIreum = (if (dwit) m.to else m.from).ifEmpty { "점지도 시작점" }
                val eo = if (meLa != null && meLo != null) Wichi.geori(meLa, meLo, sla, slo) else 0.0
                val mal = if (dwit) "${m.to}에서 ${m.from}까지 되돌아가는 점지도" else "${m.from}에서 ${m.to}까지 점지도"
                val x = MokjeokJeom(m.id, dwit, JeomMokjeok(sIreum, "", sla, slo), mal, m.deunggeup.uppercase())
                val b = best
                if (b != null && (b.second < sun(m.deunggeup) || (b.second == sun(m.deunggeup) && b.third <= eo))) continue
                best = Triple(x, sun(m.deunggeup), eo)
            }
            kkeut(best?.first)
        }
    }

    fun matneunGilDeul(meLa: Double, meLo: Double, mok: JeomMokjeok, kkeut: (List<JeomHubo>?) -> Unit) {
        fun mutgi(beon: Int) {
            gakkaun(meLa, meLo) { r0 ->
                if (r0 == null) {
                    if (beon < 2) { mainH.postDelayed({ mutgi(beon + 1) }, 1500); return@gakkaun }
                    Girok.namgi("jeom_hubo_tongsin")
                    kkeut(null); return@gakkaun
                }
                val l = ArrayList<Pair<JeomHubo, Double>>()
                val bon = HashSet<String>()
                fun neoki(id: String, title: String, from: String, to: String, dist: Double, deung: String, eo: Double,
                          slat: Double, slon: Double, elat: Double, elon: Double, nae: Boolean) {
                    // 2.502.0 (261207, 이사장님 지적, 아이폰과 같음) 바로 걷는 길은 출발점, 되돌아가는 길은 도착점 가까이(50미터 안) —
                    //   전에는 출발점과의 거리만 보아 도착점 앞에 서 계셔도 되돌아가는 점지도를 빼먹음(12-07 서울시의회 앞)
                    val eoS = if (nae) eo else if (slat != 0.0) Wichi.geori(meLa, meLo, slat, slon) else eo
                    val eoE = if (nae) eo else if (elat != 0.0) Wichi.geori(meLa, meLo, elat, elon) else 1e9
                    if (minOf(eoS, eoE) > 50 || bon.contains(id)) return
                    val ap = Wichi.geori(mok.lat, mok.lon, elat, elon)
                    val dw = Wichi.geori(mok.lat, mok.lon, slat, slon)
                    val dwit: Boolean
                    val kk: Double
                    if (eoS <= 50 && ap <= 80 && (dw > 80 || ap <= dw)) { dwit = false; kk = ap } else if (eoE <= 50 && dw <= 80) { dwit = true; kk = dw } else return
                    bon.add(id)
                    val naeM = if (nae) "나만의 길" else "점지도"
                    val nm = if (dwit) "${to}에서 ${from}까지 되돌아가는 $naeM" else (if (title.isEmpty()) "${from}에서 ${to}까지 $naeM" else "$title $naeM")
                    l.add(Pair(JeomHubo(nm, listOf(JeomGugan(id, dwit)), deung.uppercase(Locale.US), dist), kk))
                }
                for (m in r0) {
                    val eo = if (m.near >= 0) m.near else Wichi.geori(meLa, meLo, m.slat, m.slon)
                    neoki(m.id, m.title, m.from, m.to, m.dist, m.deunggeup, eo, m.slat, m.slon, m.elat, m.elon, false)
                }
                for (g in NaeGil.mokrok) {
                    if (g.pts.size < 3) continue
                    val st = g.pts.first(); val e = g.pts.last()
                    val jari = g.pts.minOfOrNull { Wichi.geori(meLa, meLo, it.lat, it.lon) } ?: 1e9
                    neoki(g.id, g.title, g.from, g.to, g.dist, "", jari, st.lat, st.lon, e.lat, e.lon, true)
                }
                fun sun(d: String) = when (d) { "A" -> 0; "B" -> 1; "C" -> 2; else -> 3 }
                l.sortWith(compareBy<Pair<JeomHubo, Double>>({ sun(it.first.deunggeup) }, { it.second }))
                if (l.isNotEmpty()) { kkeut(l.take(3).map { it.first }); return@gakkaun }
                // 한 점지도로 닿지 않으면 협회가 이어 둔 길
                matneunGil(meLa, meLo, mok) { m -> kkeut(if (m != null) listOf(JeomHubo(m.first, m.second, "", 0.0)) else emptyList()) }
            }
        }
        mutgi(0)
    }

    // MARK: 2.7.0 걸어가실 곳에 맞는 점지도(아이폰 matneunGil)

    /** 시작이 가까이(50미터 안) 있고 끝이 목적지 가까이(80미터 안)인 길. 거꾸로 걸어도 맞으면 되돌아가기로.
     *  한 점지도로 닿지 않으면 협회가 이어 둔 길로. 결과는 (여쭐 이름, 구간들) — 없으면 null */
    fun matneunGil(meLa: Double, meLo: Double, mok: JeomMokjeok, kkeut: (Pair<String, List<JeomGugan>>?) -> Unit) {
        gakkaun(meLa, meLo) { r0 ->
            val r = r0 ?: run { kkeut(null); return@gakkaun }
            class Best(val m: JeomMok, val dw: Boolean, val d: Double)
            var best: Best? = null
            for (m in r) {
                // 2.502.0 (261207) 바로 걷는 길은 출발점, 되돌아가는 길은 도착점 가까이(50미터 안)
                val eoS = if (m.slat != 0.0) Wichi.geori(meLa, meLo, m.slat, m.slon) else if (m.near >= 0) m.near else 1e9
                val eoE = if (m.elat != 0.0) Wichi.geori(meLa, meLo, m.elat, m.elon) else 1e9
                if (minOf(eoS, eoE) > 50) continue
                val ap = Wichi.geori(mok.lat, mok.lon, m.elat, m.elon)
                val dw = Wichi.geori(mok.lat, mok.lon, m.slat, m.slon)
                if (eoS <= 50 && ap <= 80 && (best == null || ap < best.d)) best = Best(m, false, ap)
                if (eoE <= 50 && dw <= 80 && (best == null || dw < best!!.d)) best = Best(m, true, dw)
            }
            for (g in NaeGil.mokrok) {
                if (g.pts.size < 3) continue
                val s = g.pts.first()
                val e = g.pts.last()
                val jari = g.pts.minOfOrNull { Wichi.geori(meLa, meLo, it.lat, it.lon) } ?: 1e9
                if (jari > 50) continue
                val ap = Wichi.geori(mok.lat, mok.lon, e.lat, e.lon)
                val dw = Wichi.geori(mok.lat, mok.lon, s.lat, s.lon)
                val jm = JeomMok(g.id, g.title, g.from, g.to, "", g.dist, jari, g.marks.size, s.lat, s.lon, e.lat, e.lon)
                if (ap <= 80 && (best == null || ap < best.d)) best = Best(jm, false, ap)
                if (dw <= 80 && (best == null || dw < best!!.d)) best = Best(jm, true, dw)
            }
            val b = best
            if (b != null) {
                val g = b.m
                val nm = if (b.dw) "${g.to}에서 ${g.from}까지 되돌아가는 점지도" else (if (g.title.isEmpty()) "${g.from}에서 ${g.to}까지 점지도" else "${g.title} 점지도")
                kkeut(Pair(nm, listOf(JeomGugan(g.id, b.dw))))
                return@gakkaun
            }
            // 한 점지도로 닿지 않으면 이어진 길로 — 첫 구간이 가까이, 마지막 구간 끝이 목적지 가까이
            ieumMok { ie ->
                if (ie == null) { kkeut(null); return@ieumMok }
                val bm = HashMap<String, JeomMok>()
                for (m in r) if (!bm.containsKey(m.id)) bm[m.id] = m
                ieumGoreugi(ie, 0, bm, meLa, meLo, mok, 0, null, kkeut)
            }
        }
    }

    /** 이어진 길을 하나씩 살핌 — 마지막 구간이 가까운 길 목록에 없으면 불러와 끝을 봄(세 번까지, 아이폰 2.12.0) */
    private fun ieumGoreugi(ie: List<JeomIeum>, i: Int, bm: Map<String, JeomMok>, meLa: Double, meLo: Double, mok: JeomMokjeok,
                            bulleon: Int, bi: Pair<JeomIeum, Double>?, kkeut: (Pair<String, List<JeomGugan>>?) -> Unit) {
        if (i >= ie.size) {
            val x = bi?.first ?: run { kkeut(null); return }
            kkeut(Pair("${x.from}에서 ${x.to}까지 이어진 점지도, 길 ${x.gugan.size}개", x.gugan))
            return
        }
        val x = ie[i]
        val c = x.gugan.firstOrNull()
        val k = x.gugan.lastOrNull()
        val cm = c?.let { bm[it.id] }
        if (c == null || k == null || cm == null) { ieumGoreugi(ie, i + 1, bm, meLa, meLo, mok, bulleon, bi, kkeut); return }
        val eo = if (cm.near >= 0) cm.near else Wichi.geori(meLa, meLo, if (c.dwit) cm.elat else cm.slat, if (c.dwit) cm.elon else cm.slon)
        if (eo > 50) { ieumGoreugi(ie, i + 1, bm, meLa, meLo, mok, bulleon, bi, kkeut); return }
        fun boda(kp: Pair<Double, Double>?, bul: Int) {
            var b2 = bi
            if (kp != null) {
                val kkeutD = Wichi.geori(mok.lat, mok.lon, kp.first, kp.second)
                if (kkeutD <= 80 && (b2 == null || kkeutD < b2.second)) b2 = Pair(x, kkeutD)
            }
            ieumGoreugi(ie, i + 1, bm, meLa, meLo, mok, bul, b2, kkeut)
        }
        val km = bm[k.id]
        if (km != null) {
            boda(if (k.dwit) Pair(km.slat, km.slon) else Pair(km.elat, km.elon), bulleon)
        } else if (bulleon < 3) {
            bulleoogi(k.id) { kg ->
                val s = kg?.pts?.firstOrNull()
                val e = kg?.pts?.lastOrNull()
                boda(if (s == null || e == null) null else (if (k.dwit) Pair(s.lat, s.lon) else Pair(e.lat, e.lon)), bulleon + 1)
            }
        } else {
            boda(null, bulleon)
        }
    }

    /** 협회가 이어 둔 길(점지도 여러 개를 차례로) — jeom.php a=ieum. 못 받으면 null */
    fun ieumMok(kkeut: (List<JeomIeum>?) -> Unit) {
        Tongsin.json("jeom.php", mapOf("a" to "ieum"), 20000) { o ->
            if (o == null) { kkeut(null); return@json }
            val out = ArrayList<JeomIeum>()
            val rows = o.optJSONArray("rows")
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val g = ArrayList<JeomGugan>()
                val ga = r.optJSONArray("gil")
                if (ga != null) for (j in 0 until ga.length()) {
                    val x = ga.optJSONObject(j) ?: continue
                    val id = gul(x, "id")
                    if (id.isNotEmpty()) g.add(JeomGugan(id, (su(x, "rev") ?: 0.0) > 0))
                }
                if (g.size < 2) continue
                out.add(JeomIeum(gul(r, "from"), gul(r, "to"), su(r, "dist") ?: 0.0, g))
            }
            kkeut(out)
        }
    }

    /** 좌표를 곳 이름으로(가까운 곳, 주소) — 못 받으면 빈칸 */
    fun jimyeong(la: Double, lo: Double, kkeut: (String) -> Unit) {
        Tongsin.json("jeom.php", mapOf("a" to "jimyeong") + jari(la, lo), 20000) { o ->
            if (o == null || !o.optBoolean("ok", false)) { kkeut(""); return@json }
            for (k in listOf("gakkaun", "juso", "mal")) {
                val v = gul(o, k).trim()
                if (v.isNotEmpty()) { kkeut(v); return@json }
            }
            kkeut("")
        }
    }

    /** 모두가 쓰도록 점지도에 올리기 — (됨, 끝 이름 또는 알림 말) */
    fun olligi(g: JeomGil, kkeut: (Boolean, String) -> Unit) {
        val e = g.pts.lastOrNull()
        if (g.pts.size < 5 || e == null) { kkeut(false, "자리가 적어 올릴 수 없습니다."); return }
        // 다음 판(261201) 끝 이름표(지명)는 위성 자리가 있는 마지막 점으로 — 없으면 이름 없이(걷는 안내에는 위성을 쓰지 않음)
        val ew = g.pts.lastOrNull { it.lat != 0.0 && it.lon != 0.0 }
        val jm: ((String) -> Unit) -> Unit = { f -> if (!g.nae && g.to.isNotEmpty()) f(g.to) else if (ew != null) jimyeong(ew.lat, ew.lon, f) else f("") }
        jm { k0 ->
            val nm = if (g.title.isEmpty()) "내 길" else g.title
            val kk = if (k0.isEmpty()) "$nm 끝" else k0
            val pts = JSONArray()
            for (p in g.pts) {
                val d = JSONObject().put("lat", p.lat).put("lon", p.lon)
                p.acc?.let { d.put("acc", it) }; p.h?.let { d.put("h", it) }; p.t?.let { d.put("t", it) }
                p.st?.let { d.put("st", it) }; p.dg?.let { d.put("dg", it) }; p.cad?.let { d.put("cad", it) }   // 다음 판(261201) 걸음 좌표
                pts.put(d)
            }
            val marks = JSONArray()
            for (m in g.marks) {
                val d = JSONObject().put("name", m.name ?: m.ireum).put("mal", m.mal ?: "")
                m.lat?.let { d.put("lat", it) }; m.lon?.let { d.put("lon", it) }
                m.t?.let { d.put("t", it) }; m.acc?.let { d.put("acc", it) }
                m.st?.let { d.put("st", it) }   // 다음 판(261201)
                marks.put(d)
            }
            val body = JSONObject().put("title", "$nm 에서 $kk 까지").put("from", nm).put("to", kk).put("who", "길손")   /* 2.503.0 길손이 그린 길 */
                .put("who_kind", "sigak").put("dist", g.dist.toInt()).put("secs", 0).put("steps", (g.pts.lastOrNull()?.st ?: 0.0).toInt()).put("stride", g.stride ?: 0)
                .put("pts", pts).put("marks", marks)
            postJson("jeom.php", mapOf("a" to "save"), body) { o ->
                if (o == null) { kkeut(false, "보내지 못했습니다. 잠시 뒤 다시 눌러 주십시오."); return@postJson }
                if (o.optBoolean("ok", false)) kkeut(true, kk) else kkeut(false, "보내지 못했습니다. " + gul(o, "msg"))
            }
        }
    }

    /** 보폭 잰 것을 나스에 남김(웹과 같은 자리) */
    fun bopokNamgigi(m: Double, n: Int, s: Double, mode: String) {
        Tongsin.json("jeom.php", mapOf("a" to "bopok", "m" to String.format(Locale.US, "%.1f", m), "n" to n.toString(),
            "s" to String.format(Locale.US, "%.3f", s), "mo" to mode)) { }
    }

    /** 여기 문제 있어요 — 알릴 말을 돌려줌 */
    fun munje(k: String, mal: String, w: Jari?, kkeut: (String) -> Unit) {
        var q = mapOf("a" to "georim", "kind" to k, "mal" to mal, "who_kind" to "sigak")
        q = if (w != null) q + jari(w.lat, w.lon) else q + mapOf("lat" to "", "lon" to "")
        Tongsin.json("jeom_db.php", q, 20000) { o ->
            if (o == null) { kkeut("적어 두지 못했습니다. 통신을 확인해 주십시오."); return@json }
            val dama = (su(o, "dama") ?: 1.0).toInt()
            kkeut("적어 두었습니다. $k. 이 자리에서 ${max(1, dama)}번째입니다.")
        }
    }

    /** 걸음 오차 재기 결과 담기(jaegi.php a=damgi, 글 꼴로 보냄) */
    fun jaegiDamgi(mal: List<Pair<String, String>>, kkeut: (String) -> Unit) {
        il.execute {
            var r = "담지 못했습니다. 통신을 확인해 주십시오."
            try {
                val c = URL("https://lvd.ada.or.kr/jeom/jaegi.php?a=damgi").openConnection() as HttpURLConnection
                c.requestMethod = "POST"
                c.doOutput = true
                c.connectTimeout = 20000
                c.readTimeout = 20000
                c.setRequestProperty("Content-Type", "application/x-www-form-urlencoded")
                val b = (mal + listOf("nuga" to "")).joinToString("&") { it.first + "=" + URLEncoder.encode(it.second, "UTF-8").replace("+", "%20") }
                c.outputStream.use { it.write(b.toByteArray(Charsets.UTF_8)) }
                if (c.responseCode == 200) {
                    val o = JSONObject(c.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() })
                    val m = gul(o, "msg")
                    r = if (m.isEmpty()) "담았습니다." else m
                }
                c.disconnect()
            } catch (e: Exception) {
                Girok.namgi("jaegi_oryu", mapOf("e" to (e.message ?: "")))
            }
            mainH.post { kkeut(r) }
        }
    }

    /** 걸음 오차 재기 목록 — 못 받으면 null */
    fun jaegiMokrok(kkeut: (List<JaegiJul>?) -> Unit) {
        Tongsin.json("jaegi.php", mapOf("a" to "mokrok"), 20000) { o ->
            if (o == null) { kkeut(null); return@json }
            val out = ArrayList<JaegiJul>()
            val rows = o.optJSONArray("rows")
            if (rows != null) for (i in 0 until rows.length()) {
                val r = rows.optJSONObject(i) ?: continue
                val sil = su(r, "sil") ?: 0.0
                val chu = su(r, "chujeong") ?: 0.0
                val og = if (sil > 0) abs(chu - sil) / sil * 100 else 0.0
                var nal = ""
                val t = su(r, "at")
                if (t != null && t > 0) {
                    val c = Calendar.getInstance()
                    c.timeInMillis = (t * 1000).toLong()
                    nal = "${c.get(Calendar.MONTH) + 1}월 ${c.get(Calendar.DAY_OF_MONTH)}일 · "
                }
                val m = nal + "${gul(r, "sokdo")} · 지팡이 ${gul(r, "jipangi")} · ${(su(r, "geoleum") ?: 0.0).toInt()}걸음 · 오차 " +
                    String.format(Locale.US, "%.1f", og) + "퍼센트"
                out.add(JaegiJul(i, m))
            }
            kkeut(out)
        }
    }

    /** JSON 보내고 JSON 받기(아이폰 Nas.postJson) — 결과는 화면 줄에서, 못 받으면 null */
    fun postJson(pail: String, q: Map<String, String>, body: JSONObject, kkeut: (JSONObject?) -> Unit) {
        il.execute {
            var o: JSONObject? = null
            try {
                val c = URL(Tongsin.juso(pail, q)).openConnection() as HttpURLConnection
                c.requestMethod = "POST"
                c.doOutput = true
                c.connectTimeout = 20000
                c.readTimeout = 20000
                c.setRequestProperty("Content-Type", "application/json")
                c.setRequestProperty("Accept", "application/json")
                c.outputStream.use { it.write(body.toString().toByteArray(Charsets.UTF_8)) }
                if (c.responseCode == 200) o = JSONObject(c.inputStream.bufferedReader(Charsets.UTF_8).use { it.readText() })
                c.disconnect()
            } catch (e: Exception) {
                o = null
            }
            val r = o
            mainH.post { kkeut(r) }
        }
    }

    // MARK: 셈과 말(아이폰 Chatgi.su, Nas.gul, Annae.geoMal, WichiEngine.bangwi)

    /** 숫자든 글자든 수로(아이폰 Chatgi.su) */
    fun su(o: JSONObject, k: String): Double? {
        if (o.isNull(k)) return null
        return when (val v = o.opt(k)) {
            is Number -> v.toDouble()
            is String -> v.trim().toDoubleOrNull()
            else -> null
        }
    }

    /** 글자로(아이폰 Nas.gul) — 없으면 빈칸 */
    fun gul(o: JSONObject, k: String): String {
        if (o.isNull(k)) return ""
        return when (val v = o.opt(k)) {
            is String -> v
            is Number -> v.toString()
            else -> ""
        }
    }

    fun geulOrNull(o: JSONObject, k: String): String? = if (o.isNull(k)) null else (o.opt(k) as? String)

    /** 반올림(아이폰 rounded 와 같이 0.5는 0에서 먼 쪽으로) */
    fun bannol(x: Double): Double = if (x >= 0) floor(x + 0.5) else -floor(-x + 0.5)

    /** 거리를 말로 — 5미터, 120미터, 1.2킬로미터(아이폰 Annae.geoMal) */
    fun geoMal(d: Double): String {
        if (d >= 995) {
            val k = bannol(d / 100) / 10
            return if (k == bannol(k)) "${k.toInt()}킬로미터" else String.format(Locale.US, "%.1f킬로미터", k)
        }
        if (d >= 100) return "${bannol(d / 10).toInt() * 10}미터"
        return "${max(1, bannol(d / 5).toInt() * 5)}미터"
    }

    /** 앞 자리에서 뒤 자리를 보는 방위(북쪽 0도, 시계 방향) */
    fun bangwi(a1: Double, o1: Double, a2: Double, o2: Double): Double {
        val p = Math.PI / 180
        val y = sin((o2 - o1) * p) * cos(a2 * p)
        val x = cos(a1 * p) * sin(a2 * p) - sin(a1 * p) * cos(a2 * p) * cos((o2 - o1) * p)
        val b = atan2(y, x) / p
        return (b + 360) % 360
    }

    /** 내가 보는 쪽을 12시로 할 때 목표가 몇 시 방향인지(1~12) */
    fun sigyeBanghyang(jeongmyeon: Double, mokpyo: Double): Int {
        var d = (mokpyo - jeongmyeon) % 360
        if (d < 0) d += 360
        val s = bannol(d / 30).toInt() % 12
        return if (s == 0) 12 else s
    }
}
