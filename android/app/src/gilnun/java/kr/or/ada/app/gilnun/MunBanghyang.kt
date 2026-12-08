// 2.502.0 (261206, 이사장님 발안·승인 「1」, 아이폰 MunBanghyang.swift 와 같음) 지하철에서 내리는 문 방향 —
//   ① 열차가 가는 쪽을 12시로 보면 3시 쪽 문인지 9시 쪽 문인지
//   ② 타신 쪽 문과 같은 쪽인지 반대쪽인지(서 계신 방향과 상관없이, 나침반 없이)
//   ③ 내리실 때 폰 움직임을 기록해 실제로 열린 문 쪽을 맞춰 보고 자료를 바로잡는 데 씀(시험 기록)
// 근거: 서울교통공사_역사심도정보_20241104(서울 열린데이터광장 OA-13305)의 승강장 형식(섬식·상대식) 256개 역,
//   통행 방향은 서울시 「좌측통행이냐 우측통행이냐」(2004) — 1호선 서울역~청량리 좌측통행, 그 밖의 서울교통공사 구간 우측통행.
//   우측통행: 섬식이면 9시 쪽(왼쪽), 상대식이면 3시 쪽(오른쪽). 좌측통행은 거꾸로.
//   섬식(복합)·단선, 종착역, 6호선 응암 순환 구간, 서울교통공사 밖은 모른다고 말씀드림 — 짐작하지 않음.
package kr.or.ada.app.gilnun

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper

object MunBanghyang {
    private val pyo: Map<String, Char> by lazy {
        val d = HashMap<String, Char>()
        for (e in "1서울:S;1시청:D;1종각:D;1종로3가:D;1종로5가:D;1동대문:D;1동묘앞:D;1신설동:D;1제기동:D;1청량리:S;2시청:S;2을지로입구:D;2을지3가:D;2을지4가:D;2동대문역사문화공원:D;2신당:D;2상왕십리:D;2왕십리:D;2한양대:D;2뚝섬:D;2건대입구:D;2구의:D;2강변:D;2잠실나루:D;2잠실:D;2잠실새내:D;2종합운동장:D;2삼성:S;2선릉:D;2역삼:D;2강남:D;2교대:D;2서초:D;2방배:D;2사당:D;2낙성대:D;2서울대입구:S;2봉천:S;2신림:S;2신대방:D;2구로디지털단지:D;2대림:D;2신도림:S;2문래:D;2영등포구청:D;2당산:D;2합정:D;2홍대입구:S;2신촌:D;2이대:S;2아현:D;2충정로:S;2용두:D;2신답:D;2용답:D;2도림천:D;2양천구청:D;2신정네거리:D;3지축:S;3구파발:S;3연신내:S;3불광:D;3녹번:S;3홍제:S;3무악재:D;3독립문:S;3경복궁:S;3안국:S;3종로3가:S;3을지로3가:S;3충무로:S;3동대입구:S;3약수:S;3금호:S;3옥수:D;3압구정:D;3신사:D;3잠원:D;3고속터미널:D;3교대:S;3남부터미널:D;3양재:D;3매봉:D;3도곡:D;3대치:S;3학여울:D;3대청:D;3일원:D;3수서:D;3가락시장:D;3경찰병원:D;4당고개:D;4상계:D;4노원:D;4창동:D;4쌍문:D;4수유:D;4미아:D;4미아사거리:D;4길음:S;4성신여대입구:D;4한성대입구:S;4혜화:D;4동대문:S;4동대문역사문화공원:S;4충무로:D;4명동:S;4회현:S;4서울:S;4숙대입구:D;4삼각지:D;4신용산:D;4이촌:D;4동작:D;4총신대입구:D;4사당:S;4남태령:S;5개화산:D;5김포공항:D;5송정:D;5마곡:D;5발산:D;5우장산:D;5화곡:S;5까치산:D;5신정:D;5목동:D;5오목교:D;5양평:D;5영등포구청:D;5영등포시장:D;5신길:D;5여의도:D;5여의나루:S;5마포:S;5공덕:S;5애오게:D;5충정로:S;5서대문:S;5광화문:S;5종로3가:S;5을지로4가:S;5동대문역사문화공원:S;5청구:S;5신금호:S;5행당:D;5왕십리:D;5마장:D;5답십리:D;5장한평:S;5군자:S;5아차산:D;5광나루:D;5천호:D;5길동:D;5굽은다리:D;5명일:D;5고덕:D;5둔촌:D;5올림픽공원:D;5방이:D;5오금:D;5개롱:D;5거여:D;5강일:D;5미사:D;5하남풍산:D;5하남시청:D;6새절:S;6증산:D;6디지털미디어시티:D;6월드컵경기장:D;6마포구청:D;6망원:D;6합정:D;6상수:S;6광흥창:S;6대흥:S;6공덕:D;6효창공원앞:S;6삼각지:S;6녹사평:S;6이태원:S;6한강진:D;6버티고개:D;6약수:D;6청구:D;6신당:S;6동묘앞:S;6창신:S;6보문:S;6안암:D;6고려대:D;6월곡:D;6상월곡:S;6돌곶이:D;6석계:D;6태릉입구:D;6화랑대:D;6봉화산:S;7도봉산:D;7마들:S;7노원:S;7중계:S;7하계:S;7공릉:D;7태릉입구:D;7먹골:D;7중화:D;7상봉:D;7면목:D;7사가정:D;7용마산:D;7중곡:D;7군자:D;7어린이대공원:D;7건대입구:D;7뚝섬유원지:D;7청담:S;7강남구청:D;7학동:D;7논현:D;7반포:D;7고속터미널:D;7내방:D;7이수:D;7남성:D;7숭실대:D;7상도:D;7장승배기:D;7신대방:D;7보라매:S;7신풍:D;7대림:D;7남구로:D;7가산디지털단지:D;7철산:D;7천왕:D;8암사:D;8천호:D;8강동구청:D;8몽촌토성:D;8잠실:D;8석촌:D;8송파:D;8가락시장:D;8문정:D;8장지:D;8복정:S;8남위례:D;8산성:D;8남한산성입구:D;8단대오거리:D;8신흥:D;8수진:D;8암사역사공원:D".split(";")) {
            val p = e.split(":")
            if (p.size == 2 && p[1].isNotEmpty()) d[p[0]] = p[1][0]
        }
        // 2.503.0 (261208 대클, 이사장님 승인 「1번부터 순서대로」) 서울 밖 지하철 — 부산 1~4호선(부산교통공사_부산도시철도 역사 건축현황 「역형식」), 대구 1~3호선·대전 1호선·광주 1호선(위키백과 역 문서 「승강장」 칸). 214역. 모두 우측통행. 종착역·혼합식·형식이 적히지 않은 역은 뺌
        for (e in "부산1다대포항:D;부산1낫개:D;부산1신장림:D;부산1장림:D;부산1동매:D;부산1신평:D;부산1하단:D;부산1당리:D;부산1사하:D;부산1괴정:D;부산1대티:S;부산1서대신:S;부산1동대신:D;부산1토성:D;부산1자갈치:D;부산1남포:D;부산1중앙:S;부산1부산:D;부산1초량:D;부산1부산진:D;부산1좌천:D;부산1범일:D;부산1범내골:S;부산1서면:D;부산1부전:D;부산1양정:D;부산1시청:D;부산1연산:D;부산1교대:D;부산1동래:D;부산1명륜:D;부산1온천장:D;부산1부산대:D;부산1장전:D;부산1구서:D;부산1두실:D;부산1남산:D;부산1범어사:D;부산2중동:D;부산2해운대:D;부산2동백:D;부산2센텀시티:D;부산2민락:D;부산2수영:S;부산2광안:D;부산2금련산:D;부산2남천:D;부산2대연:D;부산2못골:D;부산2지게골:D;부산2문현:D;부산2전포:D;부산2서면:S;부산2부암:D;부산2가야:D;부산2동의대:D;부산2개금:D;부산2냉정:D;부산2주례:D;부산2감전:D;부산2사상:D;부산2덕포:D;부산2모덕:D;부산2모라:D;부산2구남:D;부산2구명:D;부산2덕천:D;부산2수정:D;부산2화명:D;부산2율리:D;부산2동원:D;부산2금곡:D;부산2호포:S;부산2증산:D;부산2부산대양산캠퍼스:D;부산2남양산:D;부산3망미:D;부산3배산:D;부산3물만골:D;부산3연산:D;부산3거제:D;부산3종합운동장:D;부산3사직:D;부산3미남:S;부산3만덕:S;부산3남산정:D;부산3숙등:D;부산3덕천:S;부산3구포:D;부산3강서구청:D;부산3체육공원:D;부산4동래:D;부산4수안:D;부산4낙민:S;부산4충렬사:D;부산4명장:D;부산4서동:D;부산4금사:S;부산4반여농산물시장:D;부산4석대:S;부산4영산대:S;부산4윗반송:S;부산4고촌:S;부산2벡스코:D;대구1화원:D;대구1대곡:D;대구1진천:D;대구1월배:D;대구1상인:D;대구1월촌:D;대구1송현:D;대구1서부정류장:D;대구1대명:D;대구1안지랑:D;대구1현충로:D;대구1영대병원:D;대구1교대:D;대구1명덕:D;대구1반월당:D;대구1중앙로:D;대구1칠성시장:D;대구1신천:D;대구1동구청:D;대구1아양교:D;대구1동촌:D;대구1해안:D;대구1방촌:D;대구1용계:D;대구1율하:D;대구1신기:D;대구1반야월:D;대구1각산:D;대구1안심:S;대구2대실:D;대구2강창:D;대구2계명대:D;대구2이곡:S;대구2용산:S;대구2죽전:S;대구2두류:S;대구2내당:S;대구2반고개:S;대구2청라언덕:S;대구2반월당:S;대구2경대병원:S;대구2대구은행:S;대구2범어:S;대구2수성구청:S;대구2만촌:S;대구2담티:S;대구2연호:S;대구2고산:D;대구2신매:D;대구2사월:S;대구3학정:D;대구3팔거:D;대구3칠곡운암:D;대구3구암:D;대구3태전:D;대구3매천:D;대구3매천시장:D;대구3팔달:D;대구3공단:D;대구3만평:D;대구3팔달시장:D;대구3원대:D;대구3북구청:D;대구3달성공원:D;대구3서문시장:D;대구3청라언덕:D;대구3남산:D;대구3명덕:D;대구3건들바위:D;대구3대봉교:D;대구3수성시장:D;대구3수성구민운동장:D;대구3어린이세상:D;대구3황금:D;대구3수성못:D;대구3지산:D;대구3범물:D;대전1신흥:D;대전1대동:S;대전1대전:S;대전1중구청:S;대전1서대전네거리:S;대전1오룡:D;대전1용문:D;대전1탄방:D;대전1정부청사:D;대전1갈마:D;대전1월평:D;대전1갑천:D;대전1유성온천:D;대전1구암:D;대전1현충원:D;대전1월드컵경기장:D;대전1노은:D;대전1지족:D;광주1도산:D;광주1광주송정:D;광주1송정공원:D;광주1공항:D;광주1김대중컨벤션센터:D;광주1운천:D;광주1쌍촌:D;광주1화정:D;광주1농성:D;광주1돌고개:D;광주1양동시장:D;광주1금남로5가:D;광주1금남로4가:S;광주1남광주:D;광주1소태:D".split(";")) {
            val p = e.split(":")
            if (p.size == 2 && p[1].isNotEmpty()) d[p[0]] = p[1][0]
        }
        d
    }

    /** 「3호선」 → "3" (서울교통공사 1~8호선만) */
    fun hoBeonho(hoseon: String): String? {
        val t = hoseon.replace(" ", "")
        if (!t.endsWith("호선")) return null
        val n = t.dropLast(2)
        return if (n in listOf("1", "2", "3", "4", "5", "6", "7", "8")) n else null
    }

    /** 2.503.0 「부산2호선」 → "부산2" (부산·대구·광주·대전 도시철도) */
    fun jiyeokHo(hoseon: String): String? {
        val m = Regex("^(부산|대구|광주|대전)([1-4])호선$").find(hoseon.replace(" ", "")) ?: return null
        return m.groupValues[1] + m.groupValues[2]
    }

    private fun bon(yeok: String): String {
        var n = yeok.replace(" ", "").substringBefore("(")
        if (n.endsWith("역") && n.length > 2) n = n.dropLast(1)
        return n
    }

    /** 열차가 가는 쪽을 12시로 볼 때 열리는 문 — 3 또는 9, 모르면 null */
    fun si(hoseon: String, yeok: String): Int? {
        val h = hoBeonho(hoseon) ?: jiyeokHo(hoseon) ?: return null
        val k = pyo[h + bon(yeok)] ?: return null
        val ujeuk = h != "1"
        val oreun = (k == 'D') == ujeuk
        return if (oreun) 3 else 9
    }

    /** 다음 역(내리시거나 갈아타실 역) 문 안내 — tanSi: 타신 역에서 열린 문(모르면 null) */
    fun mal(yeok: String, hoseon: String, tanSi: Int?): String {
        val s = si(hoseon, yeok) ?: return " 역은 내리는 문이 어느 쪽인지 모릅니다."
        var m = " 역은 열차가 가는 쪽을 12시로 보면 시 쪽 문이 열립니다."
        if (tanSi != null) m += if (tanSi == s) " 타신 쪽과 같은 쪽입니다." else " 타신 쪽 반대쪽입니다."
        return m
    }
}

/** 2.502.0 (261207, 이사장님 「받아서 적용해 줘」, 아이폰과 같음) 서울교통공사 빠른하차정보 — 내리실 역 계단·엘리베이터·에스컬레이터와 가까운 칸-문 번호(나스 jeom/ppareun.php) */
object Ppareun {
    private val main = Handler(Looper.getMainLooper())
    fun malhagi(hoseon: String, yeok: String, jeon: String) {
        if (MunBanghyang.hoBeonho(hoseon) == null) return
        Tongsin.json("ppareun.php", mapOf("ho" to hoseon.replace(" ", ""), "yeok" to yeok, "jeon" to jeon)) { o ->
            val m = o?.optString("mal", "") ?: ""
            if (m.isNotEmpty()) main.postDelayed({
                Sori.mal("${yeok}역 빠른 하차입니다. $m")
                Girok.namgi("ppareun", mapOf("yeok" to yeok, "ho" to hoseon))
            }, 4000)
        }
    }
}

/** ③ 내리실 때 폰 움직임 기록 — 나침반 없이 회전 감지기 기준 틀에서 수평 가속과 돈 각도를 기록. 판정은 실제 승차 기록을 모아 살핀 뒤에 씀 */
object MunHwagin : SensorEventListener {
    private var sm: SensorManager? = null
    private val main = Handler(Looper.getMainLooper())
    private val gil = ArrayList<String>()
    private var sijak = 0L
    private var yeok = ""
    private var yesang = 0
    private var dolgo = false
    private val rot = FloatArray(9)
    private var rotItda = false

    fun sijakHagi(c: Context?, yeok: String, yesang: Int?) {
        if (dolgo || c == null) return
        val s = c.applicationContext.getSystemService(Context.SENSOR_SERVICE) as? SensorManager ?: return
        val rv = s.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR) ?: return
        val la = s.getDefaultSensor(Sensor.TYPE_LINEAR_ACCELERATION) ?: return
        sm = s
        dolgo = true
        this.yeok = yeok
        this.yesang = yesang ?: 0
        gil.clear()
        rotItda = false
        sijak = System.currentTimeMillis()
        s.registerListener(this, rv, 200000)
        s.registerListener(this, la, 200000)
    }

    override fun onSensorChanged(e: SensorEvent) {
        if (!dolgo) return
        if (e.sensor.type == Sensor.TYPE_GAME_ROTATION_VECTOR) {
            SensorManager.getRotationMatrixFromVector(rot, e.values); rotItda = true; return
        }
        if (!rotItda) return
        val a = e.values
        // 폰 틀의 가속을 땅 기준 틀(z 위, 북쪽 모름)로 돌림
        val x = rot[0] * a[0] + rot[1] * a[1] + rot[2] * a[2]
        val y = rot[3] * a[0] + rot[4] * a[1] + rot[5] * a[2]
        val o = FloatArray(3); SensorManager.getOrientation(rot, o)
        val t = (System.currentTimeMillis() - sijak) / 1000.0
        if (gil.isNotEmpty() && t - (gil.last().substringBefore(",").toDoubleOrNull() ?: 0.0) < 0.19) return
        gil.add(String.format(java.util.Locale.US, "%.1f,%.2f,%.2f,%.0f", t, x / 9.81, y / 9.81, Math.toDegrees(o[0].toDouble())))
        if (t > 300 || gil.size > 1500) kkeut()
    }

    override fun onAccuracyChanged(s: Sensor?, a: Int) {}

    fun dochak() {
        if (!dolgo) return
        main.postDelayed({ kkeut() }, 25000)
    }

    fun kkeut() {
        if (!dolgo) return
        dolgo = false
        sm?.unregisterListener(this)
        Girok.namgi("mun_hwagin", mapOf("yeok" to yeok, "yesang" to yesang, "n" to gil.size, "d" to gil.takeLast(400).joinToString(";")))
        gil.clear()
    }
}
