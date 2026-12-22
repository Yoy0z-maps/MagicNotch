import CoreGraphics

/// 창 정렬 동작 (메뉴·단축키·끌어서 정렬 공통)
public enum WindowAction: String, CaseIterable, Sendable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case leftThird, centerThird, rightThird
    case leftTwoThirds, centerTwoThirds, rightTwoThirds
    case nextDisplay, previousDisplay
    case maximize, center, restore

    public enum Group: CaseIterable, Sendable {
        case halves, quarters, thirds, twoThirds, displays, other
    }

    public var group: Group {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf: .halves
        case .topLeft, .topRight, .bottomLeft, .bottomRight: .quarters
        case .leftThird, .centerThird, .rightThird: .thirds
        case .leftTwoThirds, .centerTwoThirds, .rightTwoThirds: .twoThirds
        case .nextDisplay, .previousDisplay: .displays
        case .maximize, .center, .restore: .other
        }
    }

    public static func actions(in group: Group) -> [WindowAction] {
        allCases.filter { $0.group == group }
    }

    /// 화면 사용 영역 안에서 차지할 비율 (x, y, 너비, 높이). y는 위에서부터 잰다.
    public var unitRect: CGRect? {
        let third = 1.0 / 3.0
        switch self {
        case .leftHalf: return CGRect(x: 0, y: 0, width: 0.5, height: 1)
        case .rightHalf: return CGRect(x: 0.5, y: 0, width: 0.5, height: 1)
        case .topHalf: return CGRect(x: 0, y: 0, width: 1, height: 0.5)
        case .bottomHalf: return CGRect(x: 0, y: 0.5, width: 1, height: 0.5)
        case .topLeft: return CGRect(x: 0, y: 0, width: 0.5, height: 0.5)
        case .topRight: return CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)
        case .bottomLeft: return CGRect(x: 0, y: 0.5, width: 0.5, height: 0.5)
        case .bottomRight: return CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)
        case .leftThird: return CGRect(x: 0, y: 0, width: third, height: 1)
        case .centerThird: return CGRect(x: third, y: 0, width: third, height: 1)
        case .rightThird: return CGRect(x: 2 * third, y: 0, width: third, height: 1)
        case .leftTwoThirds: return CGRect(x: 0, y: 0, width: 2 * third, height: 1)
        case .centerTwoThirds: return CGRect(x: third / 2, y: 0, width: 2 * third, height: 1)
        case .rightTwoThirds: return CGRect(x: third, y: 0, width: 2 * third, height: 1)
        case .maximize: return CGRect(x: 0, y: 0, width: 1, height: 1)
        case .nextDisplay, .previousDisplay, .center, .restore: return nil
        }
    }
}

/// 창 정렬 계산. 좌표는 모두 왼쪽 위가 원점인 전역 좌표(손쉬운 사용 API와 같은 좌표)다.
public enum WindowLayout {
    /// 화면 안에서 동작이 정하는 목표 위치. 화면을 옮기거나 되돌리는 동작은 nil.
    /// - Parameters:
    ///   - current: 지금 창 위치 (가운데로 옮길 때 크기를 유지하려고 쓴다)
    ///   - visible: 메뉴 막대와 Dock을 뺀 화면 영역
    public static func targetFrame(for action: WindowAction, current: CGRect, visible: CGRect) -> CGRect? {
        if let unit = action.unitRect {
            // 이웃한 칸 사이에 틈이 생기지 않도록 양 끝을 각각 반올림한다
            let x0 = (visible.minX + visible.width * unit.minX).rounded()
            let x1 = (visible.minX + visible.width * unit.maxX).rounded()
            let y0 = (visible.minY + visible.height * unit.minY).rounded()
            let y1 = (visible.minY + visible.height * unit.maxY).rounded()
            return CGRect(x: x0, y: y0, width: x1 - x0, height: y1 - y0)
        }
        guard action == .center else { return nil }
        let width = min(current.width, visible.width)
        let height = min(current.height, visible.height)
        return CGRect(x: (visible.midX - width / 2).rounded(), y: (visible.midY - height / 2).rounded(),
                      width: width, height: height)
    }

    /// 다른 화면으로 옮길 때: 화면 안의 상대 위치와 비율을 그대로 유지한다 (절반은 절반으로)
    public static func move(_ frame: CGRect, from source: CGRect, to target: CGRect) -> CGRect {
        guard source.width > 0, source.height > 0 else { return frame }
        let scaleX = target.width / source.width
        let scaleY = target.height / source.height
        var width = min(frame.width * scaleX, target.width)
        var height = min(frame.height * scaleY, target.height)
        width = width.rounded()
        height = height.rounded()
        var x = target.minX + (frame.minX - source.minX) * scaleX
        var y = target.minY + (frame.minY - source.minY) * scaleY
        x = min(max(x, target.minX), target.maxX - width).rounded()
        y = min(max(y, target.minY), target.maxY - height).rounded()
        return CGRect(x: x, y: y, width: width, height: height)
    }

    /// 다음(또는 이전) 화면. 화면은 왼쪽부터, 같으면 위부터 순서를 매긴다.
    public static func neighbor(of screen: CGRect, in screens: [CGRect], forward: Bool) -> CGRect? {
        let ordered = screens.sorted { ($0.minX, $0.minY) < ($1.minX, $1.minY) }
        guard ordered.count > 1, let index = ordered.firstIndex(of: screen) else { return nil }
        let next = (index + (forward ? 1 : -1) + ordered.count) % ordered.count
        return ordered[next]
    }

    /// 창이 가장 많이 걸친 화면 (겹치지 않으면 가운데에서 가장 가까운 화면)
    public static func screen(for frame: CGRect, in screens: [CGRect]) -> CGRect? {
        let overlaps = screens.map { ($0, $0.intersection(frame)) }
            .filter { !$0.1.isNull }
            .map { ($0.0, $0.1.width * $0.1.height) }
        if let best = overlaps.max(by: { $0.1 < $1.1 }), best.1 > 0 { return best.0 }
        let center = CGPoint(x: frame.midX, y: frame.midY)
        return screens.min { distance(center, $0) < distance(center, $1) }
    }

    private static func distance(_ point: CGPoint, _ rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return dx * dx + dy * dy
    }

    /// 화면 좌표(왼쪽 아래 원점)와 전역 좌표(왼쪽 위 원점) 사이 변환. 두 번 하면 제자리.
    /// - Parameter primaryHeight: 메뉴 막대가 있는 주 화면의 높이
    public static func flip(_ rect: CGRect, primaryHeight: CGFloat) -> CGRect {
        CGRect(x: rect.minX, y: primaryHeight - rect.maxY, width: rect.width, height: rect.height)
    }

    public static func flip(_ point: CGPoint, primaryHeight: CGFloat) -> CGPoint {
        CGPoint(x: point.x, y: primaryHeight - point.y)
    }
}

/// 창을 끌어 화면 가장자리에 댔을 때 정렬할 동작
public enum SnapZone {
    /// 가장자리로 볼 거리
    public static let edgeMargin: CGFloat = 5
    /// 모서리로 볼 거리 (가장자리를 따라)
    public static let cornerSize: CGFloat = 64

    /// - 왼쪽·오른쪽 가장자리: 절반, 위: 최대화, 아래: 3분의 1 (포인터 위치에 따라)
    /// - 모서리: 4분의 1
    public static func action(at point: CGPoint, screen: CGRect) -> WindowAction? {
        guard screen.insetBy(dx: -1, dy: -1).contains(point) else { return nil }
        let nearLeft = point.x <= screen.minX + edgeMargin
        let nearRight = point.x >= screen.maxX - edgeMargin - 1
        let nearTop = point.y <= screen.minY + edgeMargin
        let nearBottom = point.y >= screen.maxY - edgeMargin - 1
        let inTopCorner = point.y <= screen.minY + cornerSize
        let inBottomCorner = point.y >= screen.maxY - cornerSize
        let inLeftCorner = point.x <= screen.minX + cornerSize
        let inRightCorner = point.x >= screen.maxX - cornerSize

        if nearLeft || nearRight {
            if inTopCorner { return nearLeft ? .topLeft : .topRight }
            if inBottomCorner { return nearLeft ? .bottomLeft : .bottomRight }
            return nearLeft ? .leftHalf : .rightHalf
        }
        if nearTop {
            if inLeftCorner { return .topLeft }
            if inRightCorner { return .topRight }
            return .maximize
        }
        if nearBottom {
            if inLeftCorner { return .bottomLeft }
            if inRightCorner { return .bottomRight }
            let third = screen.width / 3
            if point.x < screen.minX + third { return .leftThird }
            if point.x < screen.minX + 2 * third { return .centerThird }
            return .rightThird
        }
        return nil
    }
}
