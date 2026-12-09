// LVD 송출 아이폰 — 폰 살림 지키기와 재기 (1.22.0판, 빌드 261209-BI37, 새방클, 이사장님 승인 2026-12-09 「1부터 순서대로 수정하자」)
// 이사장님 말씀(2026-12-09): 안경 시험 앱과 같은 기준으로 — 메모리에 주는 영향, 손쉬운 사용, 길눈과 여러 앱에서 되던 것을 놓치면 안 됨.
//   또 「LVD 송출이 켜져 있으면 아이폰이 심하게 버벅거린다」 하심 — 말로 「괜찮다」 하지 않고 잰 숫자로 보고하기 위함.
// 하는 일
//   1. 재기: 현장 방송·무대 영상 녹화·인터넷 영상·교육 녹화·플린트 준비 가운데 하나라도 도는 동안(화면 꺼짐 막기가 켜진 동안)
//      30초마다 앱이 쓰는 메모리(MB), 앱이 쓰는 계산 힘(CPU 퍼센트), 폰 온도 상태, 전지, 한 시간당 전지 소모, 저전력 모드,
//      듣는 분 수, 인터넷 영상 화질을 이용 기록(applog, byod-ios)에 남김. 이름·전화번호·위치·해설 소리는 남기지 않음.
//   2. 열 지키기: 뜨거워지거나(serious) 저전력 모드면 인터넷 영상 화질을 한 단계 낮춤(영상과 소리는 계속).
//      아주 뜨거우면(critical) 인터넷 영상만 쉬고 해설 소리는 계속, 첫 화면 한 줄로 까닭을 알림. 식으면 저절로 영상으로 돌아감.
//      현장 방송(듣는 분께 가는 해설 소리)과 녹화는 어떤 경우에도 멈추지 않음.
//   3. 메모리 경고가 오면 그때의 메모리를 기록함.
import Foundation
import UIKit

final class Jaewon {
    static let shared = Jaewon()

    private var sigye: Timer?
    private var doneun = Set<String>()
    private var ddeugeoum = false
    private var neomu = false
    private var jeonjiSijak: Float = -1
    private var jeonjiSijakT = Date()
    private var cpuAp: (Double, Date)?

    private init() {
        let nc = NotificationCenter.default
        nc.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.yeolBogi() }
        nc.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in self?.yeolBogi() }
        nc.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { [weak self] _ in
            ByodGirok.shared.namgi("memory_gyeonggo", ["mb": Jaewon.memoryMB(), "doneun": self?.doneunMal() ?? ""])
        }
    }

    /// 앱이 켜질 때 한 번(main)
    func sijak() { yeolBogi() }

    /// 화면 꺼짐 막기(HwamyeonKkeumMakgi)가 바뀔 때 부름(main) — 도는 일이 하나라도 있으면 잼
    func dolgiBakkwim(_ s: Set<String>) {
        let ap = doneun
        doneun = s
        if !s.isEmpty && sigye == nil {
            UIDevice.current.isBatteryMonitoringEnabled = true
            jeonjiSijak = UIDevice.current.batteryLevel
            jeonjiSijakT = Date()
            cpuAp = nil
            _ = cpuBaek()   // 기준 잡기
            sigye = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.jaegi("jaewon") }
            ByodGirok.shared.namgi("jaewon_sijak", ["mb": Jaewon.memoryMB(), "yeol": Jaewon.yeolIreum(), "jeonji": Jaewon.jeonjiBaek(), "doneun": doneunMal()])
        } else if s.isEmpty && sigye != nil {
            doneun = ap
            jaegi("jaewon_kkeut")
            doneun = s
            sigye?.invalidate(); sigye = nil
        }
    }

    private func doneunMal() -> String { doneun.sorted().joined(separator: ",") }

    private func jaegi(_ e: String) {
        var d: [String: Any] = ["mb": Jaewon.memoryMB(), "cpu": cpuBaek(), "yeol": Jaewon.yeolIreum(), "jeonji": Jaewon.jeonjiBaek(),
                                "jeojeollyeok": ProcessInfo.processInfo.isLowPowerModeEnabled, "doneun": doneunMal(),
                                "deutneun": Bang.shared.deutnunSu, "bps": InteonetYeongsang.shared.bitRate]
        let jigeum = UIDevice.current.batteryLevel
        let bun = Date().timeIntervalSince(jeonjiSijakT) / 60
        if jeonjiSijak >= 0, jigeum >= 0, bun >= 5, UIDevice.current.batteryState == .unplugged {
            d["jeonji_siganmada"] = Int(((jeonjiSijak - jigeum) * 100) / Float(bun) * 60)
        }
        ByodGirok.shared.namgi(e, d)
    }

    // MARK: 열 지키기

    private func yeolBogi() {
        let y = ProcessInfo.processInfo.thermalState
        let dd = (y == .serious || y == .critical || ProcessInfo.processInfo.isLowPowerModeEnabled)
        let nm = (y == .critical)
        guard dd != ddeugeoum || nm != neomu else { return }
        ddeugeoum = dd; neomu = nm
        ByodGirok.shared.namgi("yeol", ["yeol": Jaewon.yeolIreum(), "jeojeollyeok": ProcessInfo.processInfo.isLowPowerModeEnabled,
                                        "mb": Jaewon.memoryMB(), "doneun": doneunMal()])
        InteonetBonaegi.shared.yeolBakkwim(ddeugeoum: dd, neomu: nm)
        let b = Bang.shared
        if nm {
            if b.jalmot.isEmpty { b.jalmot = Jaewon.NEOMU_MAL }
        } else if b.jalmot == Jaewon.NEOMU_MAL {
            b.jalmot = ""
        }
    }

    static let NEOMU_MAL = "폰이 아주 뜨겁습니다. 현장 방송과 녹화는 그대로 합니다. 인터넷 영상만 잠시 쉬고 해설 소리는 계속 나갑니다. 햇볕을 피하고 폰 덮개를 벗기면 빨리 식습니다."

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
