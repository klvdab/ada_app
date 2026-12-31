// LVD 송출 안드로이드 1.23.0 (261231-B42, 새방클, 이사장님 승인 261229 「계획한 대로 모두 수정해」 — 조사 B-5)
// 조각 mp4(fMP4) 만들개 — 안드로이드 기능을 쓰지 않는 순수 코틀린(컴퓨터에서도 시험할 수 있게).
//   아이폰 InteonetYeongsang 이 AVAssetWriter 로 만드는 것과 같은 꼴: 처음에 머리(ftyp·moov), 그 뒤 2초쯤마다 moof·mdat.
//   중계(jungye.js)는 첫 조각이 ftyp 로 시작해야 머리로 받고, 그 뒤를 ffmpeg 로 흘려 HLS·녹화를 만듦.
//   1번 줄기 = 영상(H.264, 90000), 2번 줄기 = 소리(AAC-LC, 16000, 한 덩이 1024).
package kr.or.ada.app.byod

import java.io.ByteArrayOutputStream

class Fmp4(private val neolbi: Int, private val nopi: Int, private val soriRate: Int = 16000) {
    private class Gari(val data: ByteArray, val ptsUs: Long, val sync: Boolean)

    private var sps: ByteArray? = null
    private var pps: ByteArray? = null
    private var asc: ByteArray? = null
    private var meoriNaem = false
    private var t0 = -1L                 // 첫 영상 열쇠 틀의 때(마이크로초)
    private var seq = 0
    private val yeong = ArrayList<Gari>()
    private val sori = ArrayList<ByteArray>()
    private var soriDaeum = -1L          // 다음 소리 덩이의 때(소리 단위, 16000)
    private var soriCheotPts = -1L

    /** 영상 머리(SPS·PPS, 시작 부호가 붙은 꼴 그대로 받음) */
    fun yeongsangMeori(csd0: ByteArray, csd1: ByteArray?) {
        val n = nalNanugi(csd0) + (csd1?.let { nalNanugi(it) } ?: emptyList())
        for (x in n) { if (x.isEmpty()) continue; when (x[0].toInt() and 0x1F) { 7 -> sps = x; 8 -> pps = x } }
    }

    /** 소리 머리(AudioSpecificConfig 2바이트) */
    fun soriMeori(csd0: ByteArray) { asc = csd0.copyOf() }

    val junbi: Boolean get() = sps != null && pps != null && asc != null

    /**
     * 영상 한 틀(시작 부호 꼴). 열쇠 틀이 오고 지난 조각이 2초를 넘었으면 지난 조각을 묶어 돌려줌(첫 번째는 머리를 앞에 붙임).
     * 첫 열쇠 틀 전의 틀은 버림.
     */
    fun yeongsangNeoki(annexB: ByteArray, ptsUs: Long, yeolsoe: Boolean): ByteArray? {
        if (!junbi) return null
        val sample = avccBakkugi(annexB)
        if (sample.isEmpty()) return null
        if (t0 < 0) { if (!yeolsoe) return null; t0 = ptsUs }
        var naem: ByteArray? = null
        if (yeolsoe && yeong.isNotEmpty() && ptsUs - yeong[0].ptsUs >= 1_900_000) naem = mukgi(ptsUs)
        yeong.add(Gari(sample, ptsUs, yeolsoe))
        return naem
    }

    /** 소리 한 덩이(AAC 날것, 1024 표본) — ptsUs 는 영상과 같은 시계 */
    fun soriNeoki(aac: ByteArray, ptsUs: Long) {
        if (!junbi || t0 < 0 || aac.isEmpty() || ptsUs < t0) return
        if (soriCheotPts < 0) { soriCheotPts = ptsUs; soriDaeum = (ptsUs - t0) * soriRate / 1_000_000 }
        sori.add(aac)
    }

    /** 멈출 때 남은 것을 묶음(마지막 틀 길이는 앞 틀과 같게) */
    fun majimak(): ByteArray? {
        if (yeong.isEmpty()) return null
        val gil = if (yeong.size >= 2) yeong[yeong.size - 1].ptsUs - yeong[yeong.size - 2].ptsUs else 41_666L
        return mukgi(yeong.last().ptsUs + gil)
    }

    private fun mukgi(daeumPts: Long): ByteArray {
        val o = ByteArrayOutputStream()
        if (!meoriNaem) { o.write(meori()); meoriNaem = true }
        seq++
        val v = ArrayList(yeong); yeong.clear()
        val a = ArrayList(sori); sori.clear()
        val vBase = (v[0].ptsUs - t0) * 90_000 / 1_000_000
        val vDur = IntArray(v.size) { i ->
            val dap = (if (i + 1 < v.size) v[i + 1].ptsUs else daeumPts) - v[i].ptsUs
            maxOf(1L, dap * 90_000 / 1_000_000).toInt()
        }
        val aBase = if (soriDaeum < 0) 0L else soriDaeum
        if (a.isNotEmpty()) soriDaeum = aBase + 1024L * a.size

        fun traf(tid: Int, base: Long, n: Int, dur: (Int) -> Int, size: (Int) -> Int, flag: (Int) -> Int): ByteArray {
            val tfhd = fullBox("tfhd", 0, 0x020000, u32(tid))
            val tfdt = fullBox("tfdt", 1, 0, u64(base))
            val b = ByteArrayOutputStream()
            b.write(u32(n)); b.write(u32(0))   // 자료 자리(뒤에 채움)
            for (i in 0 until n) { b.write(u32(dur(i))); b.write(u32(size(i))); b.write(u32(flag(i))) }
            val trun = fullBox("trun", 0, 0x000701, b.toByteArray())
            return box("traf", tfhd + tfdt + trun)
        }
        val trafs = ArrayList<ByteArray>()
        trafs.add(traf(1, vBase, v.size, { vDur[it] }, { v[it].data.size }, { if (v[it].sync) 0x02000000 else 0x01010000 }))
        if (a.isNotEmpty()) trafs.add(traf(2, aBase, a.size, { 1024 }, { a[it].size }, { 0x02000000 }))
        val mfhd = fullBox("mfhd", 0, 0, u32(seq))
        var moof = box("moof", mfhd + trafs.fold(ByteArray(0)) { s, x -> s + x })
        // 자료 자리 채우기: moof 크기 + mdat 머리 8
        val vBytes = v.sumOf { it.data.size }
        val ofs = intArrayOf(moof.size + 8, moof.size + 8 + vBytes)
        var p = 8 + mfhd.size
        for ((k, t) in trafs.withIndex()) {
            val trunAt = p + 8 + 16 + 20   // traf 머리 8, tfhd 16, tfdt 20
            putU32(moof, trunAt + 16, ofs[k])   // trun: 크기4 종류4 판·깃발4 개수4 → 자료 자리
            p += t.size
        }
        o.write(moof)
        val mdatSize = 8 + vBytes + a.sumOf { it.size }
        o.write(u32(mdatSize)); o.write("mdat".toByteArray())
        for (x in v) o.write(x.data)
        for (x in a) o.write(x)
        return o.toByteArray()
    }

    private fun meori(): ByteArray {
        val s = sps!!; val pp = pps!!; val ac = asc!!
        val ftyp = box("ftyp", "isom".toByteArray() + u32(0x200) + "isomiso5iso6avc1mp41".toByteArray())
        val mvhd = fullBox("mvhd", 0, 0, u32(0) + u32(0) + u32(1000) + u32(0) + u32(0x00010000) + u16(0x0100) + ByteArray(10) +
            matrix() + ByteArray(24) + u32(3))
        // 영상 줄기
        val avcC = box("avcC", byteArrayOf(1, s[1], s[2], s[3], 0xFF.toByte(), 0xE1.toByte()) + u16(s.size) + s + byteArrayOf(1) + u16(pp.size) + pp)
        val avc1 = box("avc1", ByteArray(6) + u16(1) + ByteArray(16) + u16(neolbi) + u16(nopi) + u32(0x00480000) + u32(0x00480000) +
            u32(0) + u16(1) + ByteArray(32) + u16(0x0018) + u16(0xFFFF) + avcC)
        val vTrak = trak(1, 90_000, "vide", "VideoHandler", fullBox("vmhd", 0, 1, ByteArray(8)), avc1, neolbi, nopi, 0)
        // 소리 줄기
        val dsi = byteArrayOf(5, ac.size.toByte()) + ac
        val dcd = byteArrayOf(4, (13 + dsi.size).toByte(), 0x40, 0x15, 0, 0, 0) + u32(32000) + u32(32000) + dsi
        val esd = byteArrayOf(3, (3 + dcd.size + 3).toByte(), 0, 2, 0) + dcd + byteArrayOf(6, 1, 2)
        val esds = fullBox("esds", 0, 0, esd)
        val mp4a = box("mp4a", ByteArray(6) + u16(1) + ByteArray(8) + u16(1) + u16(16) + u16(0) + u16(0) + u32(soriRate shl 16) + esds)
        val aTrak = trak(2, soriRate, "soun", "SoundHandler", fullBox("smhd", 0, 0, ByteArray(4)), mp4a, 0, 0, 0x0100)
        val trex = { id: Int -> fullBox("trex", 0, 0, u32(id) + u32(1) + u32(0) + u32(0) + u32(0)) }
        val mvex = box("mvex", trex(1) + trex(2))
        return ftyp + box("moov", mvhd + vTrak + aTrak + mvex)
    }

    private fun trak(id: Int, ts: Int, hd: String, ireum: String, mhd: ByteArray, entry: ByteArray, w: Int, h: Int, vol: Int): ByteArray {
        val tkhd = fullBox("tkhd", 0, 3, u32(0) + u32(0) + u32(id) + u32(0) + u32(0) + ByteArray(8) + u16(0) + u16(0) + u16(vol) + u16(0) +
            matrix() + u32(w shl 16) + u32(h shl 16))
        val mdhd = fullBox("mdhd", 0, 0, u32(0) + u32(0) + u32(ts) + u32(0) + u16(0x55C4) + u16(0))
        val hdlr = fullBox("hdlr", 0, 0, u32(0) + hd.toByteArray() + ByteArray(12) + ireum.toByteArray() + byteArrayOf(0))
        val dinf = box("dinf", fullBox("dref", 0, 0, u32(1) + fullBox("url ", 0, 1, ByteArray(0))))
        val stbl = box("stbl", fullBox("stsd", 0, 0, u32(1) + entry) + fullBox("stts", 0, 0, u32(0)) + fullBox("stsc", 0, 0, u32(0)) +
            fullBox("stsz", 0, 0, u32(0) + u32(0)) + fullBox("stco", 0, 0, u32(0)))
        return box("trak", tkhd + box("mdia", mdhd + hdlr + box("minf", mhd + dinf + stbl)))
    }

    companion object {
        fun u16(v: Int) = byteArrayOf((v shr 8).toByte(), v.toByte())
        fun u32(v: Int) = byteArrayOf((v shr 24).toByte(), (v shr 16).toByte(), (v shr 8).toByte(), v.toByte())
        fun u64(v: Long) = u32((v shr 32).toInt()) + u32(v.toInt())
        fun putU32(b: ByteArray, at: Int, v: Int) { val x = u32(v); System.arraycopy(x, 0, b, at, 4) }
        fun box(t: String, body: ByteArray) = u32(8 + body.size) + t.toByteArray() + body
        fun fullBox(t: String, ver: Int, flags: Int, body: ByteArray) = box(t, byteArrayOf(ver.toByte(), (flags shr 16).toByte(), (flags shr 8).toByte(), flags.toByte()) + body)
        fun matrix() = u32(0x00010000) + u32(0) + u32(0) + u32(0) + u32(0x00010000) + u32(0) + u32(0) + u32(0) + u32(0x40000000)

        /** 시작 부호(00 00 01 / 00 00 00 01)로 나눈 NAL 들(시작 부호 없는 꼴) */
        fun nalNanugi(b: ByteArray): List<ByteArray> {
            val r = ArrayList<ByteArray>()
            var i = 0; var st = -1
            while (i + 2 < b.size) {
                if (b[i].toInt() == 0 && b[i + 1].toInt() == 0 && b[i + 2].toInt() == 1) {
                    if (st >= 0) { var e = i; while (e > st && b[e - 1].toInt() == 0) e--; r.add(b.copyOfRange(st, e)) }
                    i += 3; st = i
                } else i++
            }
            if (st >= 0 && st < b.size) r.add(b.copyOfRange(st, b.size))
            if (st < 0 && b.isNotEmpty()) r.add(b.copyOf())   // 시작 부호가 없으면 통째로 하나
            return r
        }

        /** 시작 부호 꼴 → 4바이트 길이 꼴(SPS·PPS·AUD 는 뺌 — 머리에 있음) */
        fun avccBakkugi(b: ByteArray): ByteArray {
            val o = ByteArrayOutputStream()
            for (n in nalNanugi(b)) {
                if (n.isEmpty()) continue
                val t = n[0].toInt() and 0x1F
                if (t == 7 || t == 8 || t == 9) continue
                o.write(u32(n.size)); o.write(n)
            }
            return o.toByteArray()
        }
    }
}
