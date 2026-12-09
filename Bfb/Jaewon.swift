// LVD 방송 아이폰(듣는 앱) — 폰 살림 지키기와 재기 (2.18.0판, 빌드 261209-LI31, 새방클, 이사장님 승인 2026-12-09 「1부터 순서대로 수정하자」)
// 이사장님 말씀(2026-12-09): 안경 시험 앱과 같은 기준으로 — 메모리에 주는 영향, 손쉬운 사용, 길눈과 여러 앱에서 되던 것을 놓치면 안 됨.
// 하는 일
//   1. 재기: 현장영상해설 듣기·영상으로 보기·앱 라디오 가운데 하나라도 도는 동안 30초마다 앱이 쓰는 메모리(MB),
//      계산 힘(CPU 퍼센트), 폰 온도 상태, 전지, 한 시간당 전지 소모, 저전력 모드를 이용 기록(applog, bfb-ios)에 남김.
//      이름·전화번호·위치는 남기지 않음. 「괜찮다」를 말로 하지 않고 잰 숫자로 보고하기 위함.
//   2. 열: 듣는 분이 고른 것은 앱이 스스로 끄지 않음(방송하는 사람·듣는 사람이 고른 대로 — 이사장님 원칙 11-24).
//      아주 뜨거워지면 한 번만 까닭과 할 수 있는 일을 알림, 식으면 한 번 알림.
//   3. 메모리 경고가 오면 그때의 메모리를 기록함.
import Foundation
import UIKit

final class Jaewon {
    static let shared = Jaewon()

    private var sigye: Timer?
    private var doneun = Set<String>()
    private var neomu = false
    private var jeonjiSijak: Float = -1
    private var jeonjiSijakT = Date()
    private var cpuAp: (Double, Date)?

    private init() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.yeolBogi() }
        nc.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in self?.yeolBogi() }
        nc.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { [weak self] _ in
            BfbGirok.shared.namgi("memory_gyeonggo", ["mb": Jaewon.memoryMB(), "doneun": self?.doneunMal() ?? ""])
        }
    }

    /// 앱이 켜질 때 한 번(main)
    func sijak() { yeolBogi() }

    /// 듣기·보기·라디오가 켜지고 꺼질 때 부름(어느 줄기에서나)
    func dolgi(_ i: String, _ on: Bool) {
        DispatchQueue.main.async {
            let ap = self.doneun
            if on { self.doneun.insert(i) } else { self.doneun.remove(i) }
            if !self.doneun.isEmpty && self.sigye == nil {
                UIDevice.current.isBatteryMonitoringEnabled = true
                self.jeonjiSijak = UIDevice.current.batteryLevel
                self.jeonjiSijakT = Date()
                self.cpuAp = nil
                _ = self.cpuBaek()
                self.sigye = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.jaegi("jaewon") }
                BfbGirok.shared.namgi("jaewon_sijak", ["mb": Jaewon.memoryMB(), "yeol": Jaewon.yeolIreum(), "jeonji": Jaewon.jeonjiBaek(), "doneun": self.doneunMal()])
            } else if self.doneun.isEmpty && self.sigye != nil {
                let s = self.doneun
                self.doneun = ap
                self.jaegi("jaewon_kkeut")
                self.doneun = s
                self.sigye?.invalidate(); self.sigye = nil
            }
        }
    }

    private func doneunMal() -> String { doneun.sorted().joined(separator: ",") }

    private func jaegi(_ e: String) {
        var d: [String: Any] = ["mb": Jaewon.memoryMB(), "cpu": cpuBaek(), "yeol": Jaewon.yeolIreum(), "jeonji": Jaewon.jeonjiBaek(),
                                "jeojeollyeok": ProcessInfo.processInfo.isLowPowerModeEnabled, "doneun": doneunMal()]
        let jigeum = UIDevice.current.batteryLevel
        let bun = Date().timeIntervalSince(jeonjiSijakT) / 60
        if jeonjiSijak >= 0, jigeum >= 0, bun >= 5, UIDevice.current.batteryState == .unplugged {
            d["jeonji_siganmada"] = Int(((jeonjiSijak - jigeum) * 100) / Float(bun) * 60)
        }
        BfbGirok.shared.namgi(e, d)
    }

    // MARK: 열

    private func yeolBogi() {
        let nm = (ProcessInfo.processInfo.thermalState == .critical)
        guard nm != neomu else { return }
        neomu = nm
        BfbGirok.shared.namgi("yeol", ["yeol": Jaewon.yeolIreum(), "jeojeollyeok": ProcessInfo.processInfo.isLowPowerModeEnabled,
                                       "mb": Jaewon.memoryMB(), "doneun": doneunMal()])
        guard !doneun.isEmpty else { return }
        if nm {
            allim(doneun.contains("bogi")
                  ? "폰이 아주 뜨겁습니다. 영상 화면에서 뒤로 나와 소리로만 들으시면 폰이 빨리 식습니다. 해설은 그대로 들립니다."
                  : "폰이 아주 뜨겁습니다. 듣기는 그대로 이어집니다. 햇볕을 피하고 폰 덮개를 벗기면 빨리 식습니다.")
        } else {
            allim("폰이 식었습니다.")
        }
    }

    // MARK: 재는 도구

    /// 앱이 지금 쓰는 메모리(MB) — 설정 앱이 보여 주는 것과 같은 셈(phys_footprint)
    static func memoryMB() -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        guard kr == KERN_SUCCESS else { return -1 }
        return Int(info.phys_footprint / 1_048_576)
    }

    /// 앞에 잰 뒤로 이 앱이 쓴 계산 힘(퍼센트, 코어 하나가 꽉 차면 100) — 앱이 버벅거림을 만드는지 가리기 위함
    private func cpuBaek() -> Int {
        var t = task_thread_times_info_data_t()
        var c = mach_msg_type_number_t(MemoryLayout<task_thread_times_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &t) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(c)) { task_info(mach_task_self_, task_flavor_t(TASK_THREAD_TIMES_INFO), $0, &c) }
        }
        var b = mach_task_basic_info()
        var c2 = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size / MemoryLayout<natural_t>.size)
        let kr2 = withUnsafeMutablePointer(to: &b) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(c2)) { task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &c2) }
        }
        guard kr == KERN_SUCCESS, kr2 == KERN_SUCCESS else { return -1 }
        // 살아 있는 줄기(thread_times)와 끝난 줄기(basic_info)의 쓴 시간을 더함
        func cho(_ v: time_value_t) -> Double { Double(v.seconds) + Double(v.microseconds) / 1_000_000 }
        let modu = cho(t.user_time) + cho(t.system_time) + cho(b.user_time) + cho(b.system_time)
        let jigeum = Date()
        defer { cpuAp = (modu, jigeum) }
        guard let c = cpuAp else { return -1 }
        let sai = jigeum.timeIntervalSince(c.1)
        guard sai > 1 else { return -1 }
        return Int(((modu - c.0) / sai) * 100)
    }

    static func yeolIreum() -> String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return "보통"
        case .fair: return "조금 따뜻"
        case .serious: return "뜨거움"
        case .critical: return "아주 뜨거움"
        @unknown default: return "모름"
        }
    }

    static func jeonjiBaek() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let l = UIDevice.current.batteryLevel
        return l < 0 ? -1 : Int(l * 100)
    }
}
