# 안드로이드 비행기 결제 시험 — 흉내 기계에서만 쓸 말 넣기·지어낸 카드를 지을 때만 끼움. 저장소의 앱 코드와 배포하는 앱에는 들어가지 않음(270102 대클)
import os
K = 'android/app/src/gilnun/java/kr/or/ada/app/gilnun/'
def ed(f, l):
    s = open(f, encoding='utf-8').read()
    for a, b in l:
        assert s.count(a) == 1, (f, s.count(a), a[:90]); s = s.replace(a, b)
    open(f, 'w', encoding='utf-8').write(s)
open(K + 'SihumYb.kt', 'w', encoding='utf-8').write('''package kr.or.ada.app.gilnun
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.util.Base64
import android.util.Log
internal object SihumYb {
    var kadeu: List<String> = emptyList(); var bonin = true
    private val main = Handler(Looper.getMainLooper())
    fun log(s: String) { Log.i("SIHUM", s.replace("\\n", " ")) }
    fun kadeuMok() = kadeu.map { n -> GyeoljeKadeu(ireum = n, beonho = if (n == "번호모자람카드") "11112222333344" else "1111222233334444", yuhyo = "05/29", bimil = if (n == "비번없음카드") "" else "1234") }
    fun sijak(i: Intent?) {
        fun g(k: String) = String(Base64.decode(i?.getStringExtra(k) ?: "", Base64.DEFAULT))
        val l = g("mal").split("|"); if (l.size < 2) return
        kadeu = g("kadeu").split(",").map { it.trim() }.filter { it.isNotEmpty() }; bonin = g("bonin") == "1"
        main.postDelayed({ log("시작"); dolgi(l, 0) }, 15000)
    }
    private fun dolgi(l: List<String>, i: Int) {
        if (i >= l.size) { log("끝"); return }
        val m = l[i]; log("나: $m")
        val a = MalHagi.hwalseong?.get()
        when (m) {
            "[비행기열기]" -> YemaeDoumi.sijak(YemaeChapyeon("", "동서울", "", "속초", "20270110", "14:00", jong = "hanggong_yb"))
            "[시외버스열기]" -> YemaeDoumi.sijak(YemaeChapyeon("0511601", "동서울", "2482701", "속초", "20270110", "14:00", jong = "siwoe"))
            "[나가기]" -> a?.cheotHwamyeonEuro(null)
            "[첫째 단추]" -> YemaeDoumi.gari.firstOrNull()?.let { YemaeDoumi.gilGoreugi(it) }
            "[기다리기]" -> {}
            else -> MalHagi.cheori(listOf(m)) { t, mu -> log("길눈: $t [듣기 $mu]") }
        }
        main.postDelayed({ dolgi(l, i + 1) }, 13000)
    }
}
''')
ed(K + 'GilnunActivity.kt', [('        MalHagi.hwalseong = WeakReference(this)\n        WatchLink', '        MalHagi.hwalseong = WeakReference(this)\n        SihumYb.sijak(intent)\n        WatchLink')])
ed(K + 'Sori.kt', [('        val t = Jjalge.juri(t0.trim(), geup)', '        SihumYb.log("꼭: $t0")\n        val t = Jjalge.juri(t0.trim(), geup)')])
ed(K + 'YbGyeolje.kt', [
    ('        return u.scheme == "https" && u.host == "domfly.ybtour.co.kr" &&', '        return u.host == "localhost" &&'),
    ('GyeoljeSudan.kadeu(a).map {', 'SihumYb.kadeuMok().map {'),
    ('"네이버페이" in GyeoljeSudan.pay(a)', 'true'),
    ('if (km == null || !km.isDeviceSecure)', 'if (km == null)'),
    ('NnJungyo.hwagin(a, "결제하려고 본인인지 확인합니다.") { ok ->', '(fun(f: (Boolean) -> Unit) { main.postDelayed({ f(SihumYb.bonin) }, 1000) }) hwagin@{ ok ->'),
    ('val s = yd.naJeongbo()', 'val s = mapOf("ireum" to "홍길동", "saengil" to "19700101", "imeil" to "a@gmail.com")'),
    ('if (n >= 60)', 'if (n >= 12)')])
ed(K + 'Yemae.kt', [('w.loadUrl(d.chapyeon?.juso ?: "https://www.kobus.co.kr/mrs/rotinf.do")', 'w.loadUrl(if (d.chapyeon?.jong == "siwoe") "http://localhost:8125/main.do" else "http://localhost:8124/domair/domairCreate.lts")'),
    ('        Tongsin.geul(c.daebon, mapOf(', '        if (c.jong == "siwoe") Thread { val s = java.net.URL("http://localhost:8125/daebon.js").readText(); main.post { daebon = s; web?.let { neoki(it) } } }.start() else Tongsin.geul(c.daebon, mapOf('),
    ('    fun naJeongbo(): Map<String, String> {\n', '    fun naJeongbo(): Map<String, String> {\n        if (chapyeon?.jong == "siwoe") return mapOf("ireum" to "홍길동", "saengil" to "19700101", "yeonrak" to "010-1234-5678")\n')])
ed(K + 'TxGyeolje.kt', [
    ('        return u.scheme == "https" && u.host == "txbus.t-money.co.kr" &&', '        return u.host == "localhost" &&'),
    ('GyeoljeSudan.kadeu(a).map {', 'SihumYb.kadeuMok().map {'),
    ('if (km == null || !km.isDeviceSecure)', 'if (km == null)'),
    ('NnJungyo.hwagin(a, "결제하려고 본인인지 확인합니다.") { ok ->', '(fun(f: (Boolean) -> Unit) { main.postDelayed({ f(SihumYb.bonin) }, 1000) }) hwagin@{ ok ->'),
    ('if (n >= 60)', 'if (n >= 12)')])
p = K + 'MalHagi.kt'; s = open(p, encoding='utf-8').read()
i = s.index('fun yeolgi('); j = s.index('{', i); j = s.index('\n', i) if s.index('\n', i) < j else j
s = s[:j + 1] + '\n        if (SihumYb.hashCode() != 0) return   // 시험에서는 마이크를 열지 않음\n' + s[j + 1:]
open(p, 'w', encoding='utf-8').write(s)
m = 'android/app/src/main/AndroidManifest.xml'; s = open(m, encoding='utf-8').read()
if 'usesCleartextTraffic="true"' not in s:
    import re; s = re.sub(r'android:usesCleartextTraffic="false"', '', s); s = s.replace('<application', '<application android:usesCleartextTraffic="true"', 1)
open(m, 'w', encoding='utf-8').write(s)
