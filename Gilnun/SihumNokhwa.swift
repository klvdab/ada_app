// 시험 녹화 — 길눈 2.516.19 (대클, 할일장 대클 270번, 이사장님 2026-12-31 21시 15분 말씀, 2027-01-01 0시 13분 「다 넣지 말라한적도없다」)
//   길에서 시험하실 때 카메라(폰이나 메타 안경)에 보인 영상, 마이크에 들린 소리, 하신 말씀과 길눈의 대답·기록을 때와 함께 담아 협회 서버로 보냄.
//   협회가 허락한 시험용 폰에서만 켜짐(허락 명단은 서버에만 있음). 와이파이에서만 저절로 올라가고, 다 올라가면 폰에서 지움.
//   3분마다 한 토막씩 나누어, 길눈이 갑자기 꺼져도 앞 토막은 남음. 카메라 눈(Nun)을 함께 나누어 쓰므로 다른 눈은 그대로 봄.
import AVFoundation
import CoreImage
import Foundation
import Network
import UIKit

final class SihumNokhwa: NSObject, URLSessionTaskDelegate {
    static let shared = SihumNokhwa()
    static let changgu = "https://lvd.ada.or.kr/jeom/sihum_nokhwa.php"
    private static let IREUM = "sihumnokhwa"
    private static let TOMAK = 180.0        // 한 토막 초
    private static let GAJANG = 3600.0      // 한 번에 길어야 한 시간

    private let jul = DispatchQueue(label: "gilnun.sihum.nokhwa", qos: .utility)
    private let ctx = CIContext(options: [.cacheIntermediates: false])
    private let jamgeum = NSLock()
    private var _dolda = false
    /// 녹화 중(어느 줄에서나 읽음)
    var dolda: Bool { jamgeum.lock(); defer { jamgeum.unlock() }; return _dolda }
    private func doldaJeong(_ v: Bool) { jamgeum.lock(); _dolda = v; jamgeum.unlock() }

    // 아래는 jul 에서만
    private var id = ""
    private var pol: URL?
    private var sijak = Date()
    private var beon = 0
    private var w: AVAssetWriter?
    private var wi: AVAssetWriterInput?
    private var wa: AVAssetWriterInputPixelBufferAdaptor?
    private var tomakT = Date()
    private var ijeonPT = CMTime.zero
    private var jangSu = 0
    private var soriF: AVAudioFile?
    private var soriHz = 0.0
    private var soriSu = 0
    private var girokF: FileHandle?
    // 메인에서만
    private var sigye: Timer?
    private let gil = NWPathMonitor()
    private var gilSijak = false
    private var ollineun: Set<String> = []

    static var bada: URL {
        let u = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("sihum_nokhwa", isDirectory: true)
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    // MARK: 말로

    /// 시험 녹화를 켜고 끄는 말이면 처리하고 참
    func malro(_ z: String, _ dap: @escaping (String, Bool) -> Void) -> Bool {
        let kkeul = ["끝", "그만", "멈춰", "멈추", "종료", "꺼", "끄"].contains { z.contains($0) }
        if dolda, z.contains("녹화"), kkeul { kkeutnaegi(); dap("시험 녹화를 마쳤습니다. 와이파이에 연결되면 저절로 협회 서버로 올립니다.", false); return true }
        guard z.contains("시험녹화") else { return false }
        if kkeul { dap("시험 녹화를 하고 있지 않습니다.", false); return true }
        if dolda { dap("시험 녹화를 하고 있습니다. 마치시려면 시험 녹화 끝이라고 말씀해 주십시오.", false); return true }
        Task { @MainActor in
            let ok = await self.heorak()
            guard ok else { dap("시험 녹화는 협회 시험용 폰에서만 됩니다.", false); return }
            self.kyeogi(dap)
        }
        return true
    }

    /// 협회 서버의 허락 명단에 이 폰이 있는가 — 통신이 끊겼으면 전에 받은 대답으로
    private func heorak() async -> Bool {
        let ki = "gn.sihumNokhwaHeorak"
        guard let u = URL(string: SihumNokhwa.changgu + "?a=heorak&dev=" + Girok.shared.dev) else { return false }
        var r = URLRequest(url: u); r.timeoutInterval = 6
        guard let (d, _) = try? await URLSession.shared.data(for: r), let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], let ok = o["ok"] as? Bool else { return UserDefaults.standard.bool(forKey: ki) }
        UserDefaults.standard.set(ok, forKey: ki)
        return ok
    }

    private func kyeogi(_ dap: @escaping (String, Bool) -> Void) {
        guard !dolda else { return }
        // 빈 자리가 2기가보다 적으면 켜지 않음
        if let v = try? SihumNokhwa.bada.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]).volumeAvailableCapacityForImportantUsage, v < 2_000_000_000 {
            dap("폰에 빈 자리가 모자라 시험 녹화를 켜지 못했습니다.", false); return
        }
        Nun.shared.deul(SihumNokhwa.IREUM, gan: 0.2, jul: jul, jang: { [weak self] j in self?.jang(j) }) { [weak self] ok in
            guard let self = self else { return }
            guard ok else { dap("카메라를 열지 못해 시험 녹화를 켜지 못했습니다.", false); return }
            self.jul.async {
                let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(identifier: "Asia/Seoul"); f.dateFormat = "yyMMdd-HHmmss"
                self.sijak = Date(); self.id = f.string(from: self.sijak); self.beon = 0; self.jangSu = 0; self.soriSu = 0
                let p = SihumNokhwa.bada.appendingPathComponent(self.id, isDirectory: true)
                try? FileManager.default.createDirectory(at: p, withIntermediateDirectories: true)
                self.pol = p
                let g = p.appendingPathComponent("girok.txt")
                FileManager.default.createFile(atPath: g.path, contents: nil)
                self.girokF = try? FileHandle(forWritingTo: g)
                self.sseugi("시작", "길눈 \(Pan.pan) · \(Nun.shared.bakkatIneun ? "메타 안경" : "폰 카메라")")
                self.doldaJeong(true)
            }
            Girok.shared.namgi("sihum_nokhwa", ["sijak": true])
            dap("시험 녹화를 시작합니다. 카메라에 보이는 것과 하시는 말씀, 길눈의 대답을 함께 담습니다. 마치시려면 시험 녹화 끝이라고 말씀해 주십시오.", false)
            self.sigye?.invalidate()
            self.sigye = Timer.scheduledTimer(withTimeInterval: SihumNokhwa.GAJANG, repeats: false) { [weak self] _ in
                guard let self = self, self.dolda else { return }
                self.kkeutnaegi()
                SoriEngine.shared.kkokMal("한 시간이 지나 시험 녹화를 마쳤습니다.")
            }
        }
    }

    func kkeutnaegi() {
        guard dolda else { return }
        sigye?.invalidate(); sigye = nil
        Nun.shared.naga(SihumNokhwa.IREUM)
        jul.async {
            self.sseugi("끝", "장면 \(self.jangSu)장, 소리 조각 \(self.soriSu)개, \(Int(Date().timeIntervalSince(self.sijak)))초")
            self.doldaJeong(false)
            let n = self.jangSu, s = self.soriSu
            DispatchQueue.main.async { Girok.shared.namgi("sihum_nokhwa", ["kkeut": true, "jang": n, "sori": s]) }
            self.tomakMaeum { [weak self] in
                guard let self = self else { return }
                try? self.girokF?.close(); self.girokF = nil
                self.soriF = nil
                // 다 담았다는 표시 — 이 표시가 있는 것만 올림
                if let p = self.pol { FileManager.default.createFile(atPath: p.appendingPathComponent("da.txt").path, contents: Data("da".utf8)) }
                self.pol = nil
                DispatchQueue.main.async { self.olligi() }
            }
        }
    }

    // MARK: 담기

    /// 말씀·대답·기록 한 줄 — 어느 줄에서나 부름
    func jeokgi(_ jong: String, _ mal: String) {
        guard dolda else { return }
        jul.async { self.sseugi(jong, mal) }
    }
    private func sseugi(_ jong: String, _ mal: String) {
        let c = Date().timeIntervalSince(sijak)
        let j = String(format: "%02d:%02d.%d", Int(c) / 60, Int(c) % 60, Int(c * 10) % 10) + " [\(jong)] " + mal.replacingOccurrences(of: "\n", with: " ") + "\r\n"
        if let d = j.data(using: .utf8) { try? girokF?.write(contentsOf: d) }
    }

    /// 마이크 소리 — 말 듣는 귀가 열려 있을 때만 들어옴
    func sori(_ buf: AVAudioPCMBuffer) {
        guard dolda, buf.frameLength > 0 else { return }
        jul.async {
            guard let p = self.pol else { return }
            let hz = buf.format.sampleRate
            if self.soriF == nil || hz != self.soriHz || self.soriF?.processingFormat != buf.format {
                self.soriHz = hz
                let u = p.appendingPathComponent(String(format: "sori_%05d.m4a", Int(Date().timeIntervalSince(self.sijak))))
                self.soriF = try? AVAudioFile(forWriting: u, settings: [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: hz, AVNumberOfChannelsKey: Int(buf.format.channelCount), AVEncoderBitRateKey: 48000],
                                              commonFormat: buf.format.commonFormat, interleaved: buf.format.isInterleaved)
                self.sseugi("소리", "\(u.lastPathComponent) 시작")
            }
            if (try? self.soriF?.write(from: buf)) != nil { self.soriSu += 1 }
        }
    }

    private func jang(_ j: NunJang) {
        guard dolda, let p = pol else { return }
        let im0 = CIImage(cvPixelBuffer: j.px).oriented(j.bang)
        let e = im0.extent
        guard e.width > 1, e.height > 1 else { return }
        if w != nil, Date().timeIntervalSince(tomakT) > SihumNokhwa.TOMAK { tomakMaeum(nil) }
        if w == nil {
            // 긴 쪽 960칸, 짝수로
            let b = min(1, 960 / max(e.width, e.height))
            let gw = Int(e.width * b / 2) * 2, gh = Int(e.height * b / 2) * 2
            beon += 1
            let u = p.appendingPathComponent(String(format: "yeongsang_%03d.mp4", beon))
            guard let nw = try? AVAssetWriter(outputURL: u, fileType: .mp4) else { return }
            let ni = AVAssetWriterInput(mediaType: .video, outputSettings: [AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: gw, AVVideoHeightKey: gh,
                                                                            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 1_000_000]])
            ni.expectsMediaDataInRealTime = true
            let na = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: ni, sourcePixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                                                                                                              kCVPixelBufferWidthKey as String: gw, kCVPixelBufferHeightKey as String: gh])
            guard nw.canAdd(ni) else { return }
            nw.add(ni)
            guard nw.startWriting() else { sseugi("영상", "쓰기를 시작하지 못함"); return }
            nw.startSession(atSourceTime: .zero)
            w = nw; wi = ni; wa = na; tomakT = Date(); ijeonPT = CMTime(value: -1, timescale: 600)
            sseugi("영상", "\(u.lastPathComponent) 시작")
        }
        guard let wi = wi, let wa = wa, wi.isReadyForMoreMediaData, let pool = wa.pixelBufferPool else { return }
        var pb: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &pb)
        guard let q = pb else { return }
        let gw = CGFloat(CVPixelBufferGetWidth(q)), gh = CGFloat(CVPixelBufferGetHeight(q))
        // 도중에 폰을 돌리셔도 처음 크기 안에 맞춤
        let b = min(gw / e.width, gh / e.height)
        let im = im0.transformed(by: CGAffineTransform(translationX: -e.minX, y: -e.minY)).transformed(by: CGAffineTransform(scaleX: b, y: b))
            .transformed(by: CGAffineTransform(translationX: (gw - e.width * b) / 2, y: (gh - e.height * b) / 2))
        let teul = CGRect(x: 0, y: 0, width: gw, height: gh)
        ctx.render(im.composited(over: CIImage(color: .black).cropped(to: teul)), to: q, bounds: teul, colorSpace: CGColorSpaceCreateDeviceRGB())
        let pt = CMTime(seconds: Date().timeIntervalSince(tomakT), preferredTimescale: 600)
        guard pt > ijeonPT else { return }
        if wa.append(q, withPresentationTime: pt) { ijeonPT = pt; jangSu += 1 }
    }

    /// 지금 토막을 마무리함(jul)
    private func tomakMaeum(_ kkeut: (() -> Void)?) {
        guard let nw = w, let ni = wi else { kkeut?(); return }
        w = nil; wi = nil; wa = nil
        ni.markAsFinished()
        nw.finishWriting { [weak self] in
            guard let self = self else { return }
            self.jul.async { kkeut?() }
        }
    }

    // MARK: 올리기 — 와이파이에서만

    /// 앱을 켤 때와 녹화를 마쳤을 때 부름
    func junbi() {
        guard !gilSijak else { olligi(); return }
        gilSijak = true
        // 길눈이 녹화 중에 꺼졌던 것도 올림
        for p in (try? FileManager.default.contentsOfDirectory(at: SihumNokhwa.bada, includingPropertiesForKeys: nil)) ?? [] {
            FileManager.default.createFile(atPath: p.appendingPathComponent("da.txt").path, contents: Data("da".utf8))
        }
        gil.pathUpdateHandler = { [weak self] g in
            if g.status == .satisfied, g.usesInterfaceType(.wifi) { DispatchQueue.main.async { self?.olligi() } }
        }
        gil.start(queue: DispatchQueue(label: "gilnun.sihum.gil"))
    }

    private lazy var ses: URLSession = {
        let c = URLSessionConfiguration.default
        c.allowsCellularAccess = false
        c.waitsForConnectivity = false
        c.timeoutIntervalForRequest = 60
        return URLSession(configuration: c)
    }()

    private func olligi() {
        if !gilSijak { junbi(); return }
        let g = gil.currentPath
        guard g.status == .satisfied, g.usesInterfaceType(.wifi), !dolda, ollineun.isEmpty else { return }
        let fm = FileManager.default
        for p in ((try? fm.contentsOfDirectory(at: SihumNokhwa.bada, includingPropertiesForKeys: nil)) ?? []).sorted(by: { $0.path < $1.path }) {
            guard fm.fileExists(atPath: p.appendingPathComponent("da.txt").path) else { continue }
            let l = ((try? fm.contentsOfDirectory(at: p, includingPropertiesForKeys: nil)) ?? []).filter { $0.lastPathComponent != "da.txt" }.sorted { $0.path < $1.path }
            guard let f = l.first else { try? fm.removeItem(at: p); Girok.shared.namgi("sihum_nokhwa", ["ollim": p.lastPathComponent]); continue }
            hanaOlligi(p.lastPathComponent, f)
            return
        }
    }

    private func hanaOlligi(_ i: String, _ f: URL) {
        let ki = i + "/" + f.lastPathComponent
        guard let sz = (try? FileManager.default.attributesOfItem(atPath: f.path)[.size] as? NSNumber)?.intValue, sz > 0 else {
            try? FileManager.default.removeItem(at: f); olligi(); return       // 빈 파일
        }
        guard let u = URL(string: SihumNokhwa.changgu + "?a=neoki&dev=" + Girok.shared.dev + "&id=" + i + "&n=" + f.lastPathComponent + "&s=\(sz)") else { return }
        ollineun.insert(ki)
        var r = URLRequest(url: u); r.httpMethod = "PUT"; r.timeoutInterval = 600
        r.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        ses.uploadTask(with: r, fromFile: f) { [weak self] d, _, _ in
            let o = d.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
            let ok = (o?["ok"] as? Bool) == true && (o?["size"] as? Int) == sz      // 받은 크기가 같을 때만 폰에서 지움
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.ollineun.remove(ki)
                if ok { try? FileManager.default.removeItem(at: f); self.olligi() }
                else {
                    Girok.shared.namgi("sihum_nokhwa", ["mot": ki, "why": (o?["why"] as? String) ?? "tongsin"])
                    DispatchQueue.main.asyncAfter(deadline: .now() + 120) { self.olligi() }
                }
            }
        }.resume()
    }
}
