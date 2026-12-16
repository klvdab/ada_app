// AI 안경 시험 아이폰 — 폰 살림 지키기와 재기 (0.2.0판, 빌드 261209-AG2, 새방클, 이사장님 승인 2026-12-09 「1」)
// 이사장님 말씀(2026-12-09): 시험 앱도 길눈과 급이 같아야 함 — 메모리에 주는 영향과 손쉬운 사용, 길눈·여러 앱에서 되던 것을 놓치면 안 됨.
// 하는 일
//   1. 재기: 카메라 일이 켜진 동안 30초마다 앱이 쓰는 메모리(MB), 폰 온도 상태, 전지, 저전력 모드, 보는 대로 읽기 묻기 수·답 시간을
//      협회 서버 기록(applog, aigr-app)에 남김 — 「괜찮다」를 말로 하지 않고 이사장님 아이폰에서 잰 숫자로 보고하기 위함
//   2. 열 지키기: 폰이 뜨거워지면(serious) 살피는 간격을 두 배로, 아주 뜨거우면(critical) 카메라 일을 잠시 멈추고 알림
//      저전력 모드에서도 간격을 두 배로
//   3. 메모리 경고가 오면 기록하고 즉시 겹을 30초 쉬게 함
//   4. 전화: 전화가 오거나 걸거나 통화 중이면 하던 말을 멈추고 저절로 읽기를 쉼(길눈 원칙 2026-10-09). 끊으면 이어서
//   5. 상황 저절로 가리기: 폰의 흔들림(가속도)으로 걸어가는 중인지 멈춰 서 있는지 가림 — 허락 창이 뜨지 않는 방법
import CoreMotion
import CallKit
import UIKit

final class Jaewon: NSObject, CXCallObserverDelegate {
    static let shared = Jaewon()

    /// 상황이 바뀌면 부름(main)
    var sanghwangBakkwim: ((String) -> Void)?
    /// 열·전화 때문에 멈춰야 하거나 다시 해도 될 때 부름(main) — 참이면 멈춤
    var meomchum: ((Bool, String) -> Void)?

    private let motion = CMMotionManager()
    private let mq = OperationQueue()
    private var heundeullim: [Double] = []
    /// 0.3.2 폰이 도는 빠르기(초당 라디안) — 크면 장면이 움직여 번짐(보는 대로 읽기가 보내지 않음)
    private(set) var dolim: Double = 0
    /// 0.3.2 상황을 바꾸려면 새 상황이 4초 이어져야 함(3~4초마다 뒤바뀌던 것 막음)
    private var hubo: String?
    private var huboSijak = Date.distantPast
    private(set) var sanghwang = "멈춰 서서"
    private var sigye: Timer?
    private let callObs = CXCallObserver()
    private(set) var tonghwaJung = false
    private(set) var ddeugeoum = false
    private var jeonjiSijak: Float = -1
    private var jeonjiSijakT = Date()

    override init() {
        super.init()
        mq.maxConcurrentOperationCount = 1
        callObs.setDelegate(self, queue: .main)
        let nc = NotificationCenter.default
        nc.addObserver(forName: ProcessInfo.thermalStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.yeolBogi() }
        nc.addObserver(forName: .NSProcessInfoPowerStateDidChange, object: nil, queue: .main) { [weak self] _ in self?.yeolBogi() }
        nc.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: .main) { _ in
            Girok.shared.namgi("memory_gyeonggo", ["mb": Jaewon.memoryMB()])
            Jeukssi.shared.swigi(30)
        }
        UIDevice.current.isBatteryMonitoringEnabled = true
    }

    // MARK: 켜고 끄기 — 카메라 일(보는 대로 읽기·즉시 겹)이 하나라도 켜지면 켬

    func kyeogi() {
        guard sigye == nil else { return }
        jeonjiSijak = UIDevice.current.batteryLevel
        jeonjiSijakT = Date()
        yeolBogi()
        undongKyeogi()
        sigye = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in self?.jaegi() }
        Girok.shared.namgi("jaewon_sijak", ["mb": Jaewon.memoryMB(), "yeol": Jaewon.yeolIreum(), "jeonji": Jaewon.jeonjiBaek()])
    }

    func kkeugi() {
        guard sigye != nil else { return }
        jaegi()
        sigye?.invalidate(); sigye = nil
        motion.stopDeviceMotionUpdates()
        mq.addOperation { [weak self] in self?.heundeullim = []; self?.dolim = 0; self?.hubo = nil }   // 흔들림 줄은 mq 에서만 만짐
        Girok.shared.namgi("jaewon_kkeut", ["mb": Jaewon.memoryMB(), "jeonji": Jaewon.jeonjiBaek()])
    }

    private func jaegi() {
        var d: [String: Any] = ["mb": Jaewon.memoryMB(), "yeol": Jaewon.yeolIreum(), "jeonji": Jaewon.jeonjiBaek(),
                                "jeojeollyeok": ProcessInfo.processInfo.isLowPowerModeEnabled, "sanghwang": sanghwang]
        // 한 시간에 전지가 얼마나 주는지(충전 중이 아닐 때만)
        let jigeum = UIDevice.current.batteryLevel
        let bun = Date().timeIntervalSince(jeonjiSijakT) / 60
        if jeonjiSijak >= 0, jigeum >= 0, bun >= 5, UIDevice.current.batteryState == .unplugged {
            d["jeonji_siganmada"] = Int(((jeonjiSijak - jigeum) * 100) / Float(bun) * 60)
        }
        for (k, v) in Bogi.shared.jaegiGajyeogagi() { d["bogi_" + k] = v }
        Girok.shared.namgi("jaewon", d)
    }

    // MARK: 열 지키기

    private func yeolBogi() {
        let y = ProcessInfo.processInfo.thermalState
        let jeojeon = ProcessInfo.processInfo.isLowPowerModeEnabled
        let baesu: Double = (y == .serious || jeojeon) ? 2 : 1
        Bogi.shared.baesu = baesu
        Jeukssi.shared.baesu = baesu
        KameraNun.shared.baesu = baesu   // 0.3.0 카메라 눈도 함께
        let neomu = (y == .critical)
        if neomu != ddeugeoum {
            ddeugeoum = neomu
            Girok.shared.namgi("yeol", ["yeol": Jaewon.yeolIreum()])
            meomchum?(neomu, neomu ? "폰이 너무 뜨거워 보는 대로 읽기와 바로 알림을 잠시 멈췄습니다. 식으면 저절로 다시 켭니다."
                                    : "폰이 식어 보는 대로 읽기와 바로 알림을 다시 켰습니다.")
        }
    }

    // MARK: 전화

    func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) {
        let jung = callObs.calls.contains { !$0.hasEnded }
        guard jung != tonghwaJung else { return }
        tonghwaJung = jung
        Girok.shared.namgi("tonghwa", ["jung": jung])
        if jung { Sori.shared.meomchugi() }
        meomchum?(jung, "")
    }

    // MARK: 상황 저절로 가리기 — 2초 동안의 흔들림으로

    private func undongKyeogi() {
        guard motion.isDeviceMotionAvailable, !motion.isDeviceMotionActive else { return }
        motion.deviceMotionUpdateInterval = 0.1
        motion.startDeviceMotionUpdates(to: mq) { [weak self] m, _ in
            guard let self = self, let a = m?.userAcceleration else { return }
            if let r = m?.rotationRate { self.dolim = sqrt(r.x * r.x + r.y * r.y + r.z * r.z) }
            self.heundeullim.append(sqrt(a.x * a.x + a.y * a.y + a.z * a.z))
            if self.heundeullim.count > 20 { self.heundeullim.removeFirst(self.heundeullim.count - 20) }
            guard self.heundeullim.count == 20 else { return }
            let pyeong = self.heundeullim.reduce(0, +) / 20
            // 걸을 때는 발걸음마다 0.1g 넘게 흔들림. 사이 값에서는 앞 상황을 그대로 둠(자꾸 바뀌지 않게)
            let sae: String? = pyeong > 0.09 ? "걸어가는 중" : pyeong < 0.04 ? "멈춰 서서" : nil
            guard let sae = sae, sae != self.sanghwang else { self.hubo = nil; return }
            let ji = Date()
            if self.hubo != sae { self.hubo = sae; self.huboSijak = ji; return }
            guard ji.timeIntervalSince(self.huboSijak) >= 4 else { return }
            self.hubo = nil
            self.sanghwang = sae
            DispatchQueue.main.async { self.sanghwangBakkwim?(sae) }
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
        let l = UIDevice.current.batteryLevel
        return l < 0 ? -1 : Int(l * 100)
    }
}
