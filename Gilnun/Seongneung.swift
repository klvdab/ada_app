// 성능 재기 — 2.504.0 (이사장님 승인 2026-12-09 20시 39분 「1」 폰 버벅거림 줄이기)
// 길눈·자봉이 폰을 얼마나 무겁게 쓰는지 숫자로 남깁니다.
//  ① 앱이 앞에 있는 동안 5분마다: 메모리(실제 차지), 앱 CPU(5분 평균 %), 폰 열 상태, 저전력 모드 → 기록 "seongneung"
//  ② 애플이 하루 한 번 보내 주는 성능 보고(MetricKit): CPU 시간, 멈칫거림, 가장 컸던 메모리, 배터리 쓴 것 → 기록 "seongneung_mx"
//     멈칫거림·끊김 진단이 오면 → 기록 "seongneung_jindan"
// 기록은 길눈 기록과 함께 나스로 가고, 대클이 1시간 점검·아침 보고에서 폰 사양별로 견주어 봅니다. 개인 정보는 담지 않습니다.
import Foundation
import UIKit
import MetricKit

final class Seongneung: NSObject, MXMetricManagerSubscriber {
    static let shared = Seongneung()

    private var sigye: Timer?
    private var apCpu: Double = 0
    private var apTtae = Date()

    func sijak() {
        MXMetricManager.shared.add(self)
        apCpu = Seongneung.cpuSigan()
        apTtae = Date()
        sigye = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in self?.jaegi() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { [weak self] in self?.jaegi() }
    }

    /// 5분마다 한 번 — 앱이 앞에 있을 때만
    private func jaegi() {
        guard UIApplication.shared.applicationState == .active else { apCpu = Seongneung.cpuSigan(); apTtae = Date(); return }
        let cpu = Seongneung.cpuSigan()
        let cho = max(Date().timeIntervalSince(apTtae), 1)
        let pct = max(0, (cpu - apCpu) / cho * 100)
        apCpu = cpu; apTtae = Date()
        let yeol: Int
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: yeol = 0
        case .fair: yeol = 1
        case .serious: yeol = 2
        case .critical: yeol = 3
        @unknown default: yeol = -1
        }
        Girok.shared.namgi("seongneung", [
            "mb": Seongneung.memoriMB(),
            "cpu": (pct * 10).rounded() / 10,
            "yeol": yeol,
            "jeojeollyeok": ProcessInfo.processInfo.isLowPowerModeEnabled,
            "gigi": Seongneung.gigiIreum(),
            // 무거울 때 무엇을 쓰고 있었는지
            "yeojeong": YeojeongEngine.shared.jigeum != nil,
            "jeom": JeomEngine.shared.gil != nil,
            "hai": Seoljeong.shared.haiGilnun,
            "bangsong": BangsongEngine.shared.jong != .eopseum && !BangsongEngine.shared.meomchum
        ])
    }

    /// 앱이 실제로 차지한 메모리(메가바이트)
    static func memoriMB() -> Int {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size) / 4
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
        }
        return kr == KERN_SUCCESS ? Int(info.phys_footprint / 1_048_576) : -1
    }

    /// 앱이 지금까지 쓴 CPU 시간(초)
    static func cpuSigan() -> Double {
        var u = rusage()
        getrusage(RUSAGE_SELF, &u)
        return Double(u.ru_utime.tv_sec) + Double(u.ru_utime.tv_usec) / 1e6 + Double(u.ru_stime.tv_sec) + Double(u.ru_stime.tv_usec) / 1e6
    }

    /// 기종 번호(예: iPhone13,2) — 폰 사양별로 견주기 위함
    static func gigiIreum() -> String {
        var s = utsname(); uname(&s)
        return withUnsafePointer(to: &s.machine) { $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) } }
    }

    // MARK: 애플 성능 보고
    func didReceive(_ payloads: [MXMetricPayload]) {
        for p in payloads {
            var d: [String: Any] = ["gigi": Seongneung.gigiIreum(), "pan": p.latestApplicationVersion]
            if let c = p.cpuMetrics { d["cpu_cho"] = Int(c.cumulativeCPUTime.converted(to: .seconds).value) }
            if let m = p.memoryMetrics { d["mem_kkokdaegi_mb"] = Int(m.peakMemoryUsage.converted(to: .megabytes).value) }
            if let r = p.applicationResponsivenessMetrics {
                d["meomchit"] = r.histogrammedApplicationHangTime.totalBucketCount
            }
            if let ex = p.applicationExitMetrics {
                d["kkeunkim_meomori"] = ex.backgroundExitData.cumulativeMemoryResourceLimitExitCount + ex.foregroundExitData.cumulativeMemoryResourceLimitExitCount
                d["kkeunkim_cpu"] = ex.backgroundExitData.cumulativeCPUResourceLimitExitCount
                d["kkeunkim_watchdog"] = ex.foregroundExitData.cumulativeAppWatchdogExitCount + ex.backgroundExitData.cumulativeAppWatchdogExitCount
            }
            if let lc = p.locationActivityMetrics {
                d["wiseong_best_cho"] = Int(lc.cumulativeBestAccuracyForNavigationTime.converted(to: .seconds).value)
            }
            Girok.shared.namgi("seongneung_mx", d)
        }
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        for p in payloads {
            Girok.shared.namgi("seongneung_jindan", [
                "meomchit": p.hangDiagnostics?.count ?? 0,
                "cpu_neomchim": p.cpuExceptionDiagnostics?.count ?? 0,
                "jugeum": p.crashDiagnostics?.count ?? 0,
                "gigi": Seongneung.gigiIreum()
            ])
        }
    }
}
