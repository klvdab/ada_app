// LVD 송출 안드로이드 — 조각 mp4(fMP4) 만들기 (1.21.0판, 빌드 261209-B39, 새방클, 이사장님 승인 2026-12-09 「1」 — 아이폰에 있는 인터넷 영상을 안드로이드에도)
// 아이폰 InteonetYeongsang 이 AVAssetWriter 로 만드는 것과 같은 꼴입니다: 머리 조각(ftyp + moov) 한 번, 그 뒤 2초마다 moof + mdat.
//   영상: H.264(avc1, 시간 단위 90000), 소리: AAC(mp4a, 1초에 16000, 한 줄기).
//   폰을 세워 찍으면 영상을 돌려 보이도록 tkhd 의 돌림 표(무대 녹화의 MediaRecorder 와 같은 방식)를 적습니다.
// 바깥 부품 없이 상자(box)를 직접 씁니다. 한 실(byod-inteonet-yeongsang)에서만 부릅니다.
package kr.or.ada.app.byod

import java.io.ByteArrayOutputStream

class Fmp4(private val pok: Int, private val nopi: Int, private val dollim: Int, private val aRate: Int) {
    var sps: ByteArray? = null
    var pps: ByteArray? = null
    var asc: ByteArray? = null
    private var seq = 0

    class Pyobon(val data: ByteArray, val dts: Long, val dur: Int, val key: Boolean)

    val junbiDoem: Boolean get() = sps != null && pps != null && asc != null

    // ───── 상자 쓰개 ─────
    private class S {
        val o = ByteArrayOutputStream()
        fun u8(v: Int) = apply { o.write(v and 0xFF) }
        fun u16(v: Int) = apply { u8(v shr 8); u8(v) }
        fun u24(v: Int) = apply { u8(v shr 16); u8(v shr 8); u8(v) }
        fun u32(v: Long) = apply { u8((v shr 24).toInt()); u8((v shr 16).toInt()); u8((v shr 8).toInt()); u8(v.toInt()) }
        fun u32(v: Int) = u32(v.toLong() and 0xFFFFFFFFL)
        fun u64(v: Long) = apply { u32((v ushr 32) and 0xFFFFFFFFL); u32(v and 0xFFFFFFFFL) }
        fun b(a: ByteArray) = apply { o.write(a) }
        fun s4(t: String) = apply { o.write(t.toByteArray(Charsets.US_ASCII), 0, 4) }
        fun zero(n: Int) = apply { repeat(n) { o.write(0) } }
        fun bytes(): ByteArray = o.toByteArray()
    }

    private fun box(t: String, vararg p: ByteArray): ByteArray {
        val n = 8 + p.sumOf { it.size }
        return S().u32(n).s4(t).also { s -> p.forEach { s.b(it) } }.bytes()
    }
    private fun full(t: String, ver: Int, flags: Int, vararg p: ByteArray): ByteArray = box(t, S().u8(ver).u24(flags).bytes(), *p)

    private fun pyo(d: Int): ByteArray {
        val one = 0x00010000; val mone = 0xFFFF0000.toInt(); val w = 0x40000000
        val m = when (d) {
            90 -> intArrayOf(0, one, 0, mone, 0, 0, 0, 0, w)
            180 -> intArrayOf(mone, 0, 0, 0, mone, 0, 0, 0, w)
            270 -> intArrayOf(0, mone, 0, one, 0, 0, 0, 0, w)
            else -> intArrayOf(one, 0, 0, 0, one, 0, 0, 0, w)
        }
        val s = S(); m.forEach { s.u32(it) }; return s.bytes()
    }

    // ───── 머리 조각 ─────
    fun meori(): ByteArray {
        val ftyp = box("ftyp", S().s4("iso5").u32(512).s4("iso5").s4("iso6").s4("mp41").s4("avc1").bytes())
        val mvhd = full("mvhd", 0, 0, S().u32(0).u32(0).u32(1000).u32(0).u32(0x00010000).u16(0x0100).zero(10).b(pyo(0)).zero(24).u32(3).bytes())
        val moov = box("moov", mvhd, yeongsangTrak(), soriTrak(), box("mvex", trex(1), trex(2)))
        return ftyp + moov
    }

    private fun trex(id: Int) = full("trex", 0, 0, S().u32(id).u32(1).u32(0).u32(0).u32(0).bytes())

    private fun dinf() = box("dinf", full("dref", 0, 0, S().u32(1).bytes(), full("url ", 0, 1)))
    private fun binStbl(stsd: ByteArray) = box("stbl", stsd,
        full("stts", 0, 0, S().u32(0).bytes()), full("stsc", 0, 0, S().u32(0).bytes()),
        full("stsz", 0, 0, S().u32(0).u32(0).bytes()), full("stco", 0, 0, S().u32(0).bytes()))
    private fun mdhd(ts: Int) = full("mdhd", 0, 0, S().u32(0).u32(0).u32(ts).u32(0).u16(0x55C4).u16(0).bytes())
    private fun hdlr(t: String, nm: String) = full("hdlr", 0, 0, S().u32(0).s4(t).zero(12).b((nm + "\u0000").toByteArray(Charsets.US_ASCII)).bytes())

    private fun yeongsangTrak(): ByteArray {
        val sp = sps!!; val pp = pps!!
        val tkhd = full("tkhd", 0, 3, S().u32(0).u32(0).u32(1).u32(0).u32(0).zero(8).u16(0).u16(0).u16(0).u16(0).b(pyo(dollim)).u32(pok shl 16).u32(nopi shl 16).bytes())
        val avcC = box("avcC", S().u8(1).u8(sp[1].toInt()).u8(sp[2].toInt()).u8(sp[3].toInt()).u8(0xFF).u8(0xE1).u16(sp.size).b(sp).u8(1).u16(pp.size).b(pp).bytes())
        val name = ByteArray(32)
        val avc1 = box("avc1", S().zero(6).u16(1).u16(0).u16(0).zero(12).u16(pok).u16(nopi).u32(0x00480000).u32(0x00480000).u32(0).u16(1).b(name).u16(0x0018).u16(0xFFFF).b(avcC).bytes())
        val stsd = full("stsd", 0, 0, S().u32(1).bytes(), avc1)
        val minf = box("minf", full("vmhd", 0, 1, S().u16(0).u16(0).u16(0).u16(0).bytes()), dinf(), binStbl(stsd))
        return box("trak", tkhd, box("mdia", mdhd(90000), hdlr("vide", "VideoHandler"), minf))
    }

    private fun soriTrak(): ByteArray {
        val a = asc!!
        val tkhd = full("tkhd", 0, 3, S().u32(0).u32(0).u32(2).u32(0).u32(0).zero(8).u16(0).u16(1).u16(0x0100).u16(0).b(pyo(0)).u32(0).u32(0).bytes())
        val dsi = S().u8(5).u8(a.size).b(a).bytes()
        val dcd = S().u8(4).u8(13 + dsi.size).u8(0x40).u8(0x15).u24(0).u32(32000).u32(32000).b(dsi).bytes()
        val sl = S().u8(6).u8(1).u8(2).bytes()
        val es = S().u8(3).u8(3 + dcd.size + sl.size).u16(2).u8(0).b(dcd).b(sl).bytes()
        val esds = full("esds", 0, 0, es)
        val mp4a = box("mp4a", S().zero(6).u16(1).zero(8).u16(1).u16(16).u16(0).u16(0).u32(aRate shl 16).b(esds).bytes())
        val stsd = full("stsd", 0, 0, S().u32(1).bytes(), mp4a)
        val minf = box("minf", full("smhd", 0, 0, S().u16(0).u16(0).bytes()), dinf(), binStbl(stsd))
        return box("trak", tkhd, box("mdia", mdhd(aRate), hdlr("soun", "SoundHandler"), minf))
    }

    // ───── 2초 조각 ─────
    /** 영상 표본(시간 단위 90000)과 소리 표본(시간 단위 aRate)으로 moof + mdat 하나 */
    fun jogak(v: List<Pyobon>, a: List<Pyobon>): ByteArray {
        seq++
        fun moof(vOff: Int, aOff: Int): ByteArray {
            val trafs = ArrayList<ByteArray>()
            if (v.isNotEmpty()) {
                val tr = S().u32(v.size).u32(vOff)
                v.forEach { tr.u32(it.dur).u32(it.data.size).u32(if (it.key) 0x02000000 else 0x01010000) }
                trafs.add(box("traf", full("tfhd", 0, 0x020000, S().u32(1).bytes()), full("tfdt", 1, 0, S().u64(v[0].dts).bytes()),
                    full("trun", 0, 0x000701, tr.bytes())))
            }
            if (a.isNotEmpty()) {
                val tr = S().u32(a.size).u32(aOff)
                a.forEach { tr.u32(it.dur).u32(it.data.size) }
                trafs.add(box("traf", full("tfhd", 0, 0x020000, S().u32(2).bytes()), full("tfdt", 1, 0, S().u64(a[0].dts).bytes()),
                    full("trun", 0, 0x000301, tr.bytes())))
            }
            return box("moof", full("mfhd", 0, 0, S().u32(seq).bytes()), *trafs.toTypedArray())
        }
        val vLen = v.sumOf { it.data.size }; val aLen = a.sumOf { it.data.size }
        val k = moof(0, 0).size
        val mf = moof(k + 8, k + 8 + vLen)
        val o = ByteArrayOutputStream(k + 8 + vLen + aLen)
        o.write(mf)
        o.write(S().u32(8 + vLen + aLen).s4("mdat").bytes())
        v.forEach { o.write(it.data) }
        a.forEach { o.write(it.data) }
        return o.toByteArray()
    }

    companion object {
        /** 부호(00 00 01)로 나뉜 H.264 를 NAL 낱개로 */
        fun nalNanugi(b: ByteArray, off: Int = 0, len: Int = b.size): List<ByteArray> {
            val out = ArrayList<ByteArray>()
            var i = off; val end = off + len
            var st = -1
            while (i + 2 < end) {
                if (b[i].toInt() == 0 && b[i + 1].toInt() == 0 && b[i + 2].toInt() == 1) {
                    if (st >= 0) { var e = i; while (e > st && b[e - 1].toInt() == 0) e--; out.add(b.copyOfRange(st, e)) }
                    i += 3; st = i
                } else i++
            }
            if (st >= 0 && st < end) out.add(b.copyOfRange(st, end))
            if (st < 0 && len > 0) out.add(b.copyOfRange(off, end))   // 부호 없이 온 것
            return out
        }

        /** 표본 하나: 길이(4바이트) + NAL 들 — SPS·PPS·AUD 는 뺌 */
        fun pyobonMandeul(nals: List<ByteArray>): ByteArray {
            val o = ByteArrayOutputStream()
            for (n in nals) {
                if (n.isEmpty()) continue
                val t = n[0].toInt() and 0x1F
                if (t == 7 || t == 8 || t == 9) continue
                val l = n.size
                o.write(l ushr 24); o.write(l ushr 16); o.write(l ushr 8); o.write(l)
                o.write(n)
            }
            return o.toByteArray()
        }
    }
}
