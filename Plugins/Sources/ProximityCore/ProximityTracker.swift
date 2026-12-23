import Foundation

/// 등록한 iPhone이 "가까이 왔다"고 볼지 정하는 규칙 (블루투스 광고 신호 세기만으로).
///
/// 매직 플러그인(1.0) 때 고친 문제:
/// - 감지를 켜는 순간(앱 실행, 설정 변경) iPhone이 이미 옆에 있어도 "도착"으로 보고 앱 배치를 실행했다
///   → 시작하고 `startGrace` 안에 보이면 원래 있던 것으로 본다.
/// - 신호가 기준값 근처에서 흔들리면 20초마다 화면 깨우기·앱 배치를 되풀이했다
///   → 한 번 가까이 온 뒤에는 기준보다 10 dBm 약해도 계속 근처로 보고(`hysteresis`), `awayAfter` 동안 안 보여야 멀어진 것으로 본다.
///   → 실행한 뒤 `cooldown` 동안은 다시 실행하지 않는다.
public struct ProximityTracker: Sendable {
    /// 감지 거리 (신호 세기 기준)
    public enum Range: String, CaseIterable, Sendable {
        case near, normal, far
        /// 이보다 센 신호(dBm)면 가까이 있는 것으로 본다
        public var threshold: Int {
            switch self {
            case .near: -65     // 책상 위, 1m 안쪽
            case .normal: -75   // 같은 방
            case .far: -85      // 문 근처
            }
        }
    }

    public var threshold: Int
    public var startGrace: TimeInterval = 15
    public var awayAfter: TimeInterval = 60
    public var cooldown: TimeInterval = 10 * 60
    public var hysteresis = 10

    public private(set) var isNearby = false
    public private(set) var lastSeen: Date?
    private var startedAt: Date
    private var lastArrival: Date?

    public init(threshold: Int, now: Date = Date()) {
        self.threshold = threshold
        startedAt = now
    }

    /// 감지를 (다시) 시작할 때. 근처에 있던 상태는 그대로 둔다 → 다시 시작해도 바로 "도착"하지 않는다.
    public mutating func restart(now: Date = Date()) {
        startedAt = now
    }

    /// 등록 기기의 광고를 받았을 때. 이번에 "도착"으로 볼지 돌려준다.
    public mutating func seen(rssi: Int, now: Date = Date()) -> Bool {
        // 127은 신호 세기를 모른다는 뜻
        guard rssi != 127 else { return false }
        let limit = isNearby ? threshold - hysteresis : threshold
        guard rssi > limit else { return false }
        lastSeen = now
        guard !isNearby else { return false }
        isNearby = true
        if now.timeIntervalSince(startedAt) < startGrace { return false }       // 원래 옆에 있었다
        if let lastArrival, now.timeIntervalSince(lastArrival) < cooldown { return false }
        lastArrival = now
        return true
    }

    /// 몇 초마다 부른다: 한동안 보이지 않으면 멀어진 것으로 본다
    public mutating func tick(now: Date = Date()) {
        guard isNearby, let lastSeen, now.timeIntervalSince(lastSeen) > awayAfter else { return }
        isNearby = false
    }

    /// 등록 기기를 바꾸거나 지웠을 때
    public mutating func reset(now: Date = Date()) {
        isNearby = false
        lastSeen = nil
        lastArrival = nil
        startedAt = now
    }
}

/// 블루투스로 보이는 기기가 등록한 기기인지
public enum ProximityMatcher {
    /// iPhone은 개인정보 보호를 위해 블루투스 주소를 주기적으로 바꾼다. 같은 Apple 계정의 기기는 macOS가 같은 기기로
    /// 알아보지만, 그렇지 않으면 등록할 때의 식별자가 나중에 안 맞을 수 있다. 그래서 식별자가 다르더라도
    /// 사용자가 붙인 이름(예: "민수의 iPhone")이 같으면 같은 기기로 본다. "iPhone"처럼 흔한 이름은 쓰지 않는다.
    public static func matches(id: UUID, name: String?, registeredID: UUID?, registeredName: String?) -> Bool {
        guard let registeredID else { return false }
        if id == registeredID { return true }
        guard let name = normalized(name), let registered = normalized(registeredName) else { return false }
        return name == registered && !isGeneric(name)
    }

    /// 사용자가 붙이지 않은 기본 이름 ("iPhone", "iPad", "Apple Watch" …)
    public static func isGeneric(_ name: String) -> Bool {
        let generic: Set<String> = ["iphone", "ipad", "ipod", "apple watch", "airpods", "mac", "macbook"]
        return generic.contains(name.lowercased())
    }

    private static func normalized(_ name: String?) -> String? {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? nil : trimmed
    }

    /// 광고의 제조사 데이터가 Apple 것인지 (회사 번호 0x004C, 작은 끝 순서)
    public static func isApple(manufacturerData: Data?) -> Bool {
        guard let data = manufacturerData, data.count >= 2 else { return false }
        return data[data.startIndex] == 0x4C && data[data.startIndex + 1] == 0x00
    }
}
