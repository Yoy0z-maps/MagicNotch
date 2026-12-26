import Foundation

/// 터널 인터페이스(utun 등)의 주소로 VPN인지 가린다.
public enum TunnelAddress {
    /// 인터넷에서 쓰는 IPv6 주소(2000::/3)인지.
    /// 링크 로컬(fe80::/10)은 macOS 시스템 터널이, 사설 주소(ULA, fc00::/7)는 Xcode가 iPhone·iPad와
    /// 연결할 때 만드는 터널이 쓴다. 둘 다 VPN이 아니므로 세지 않는다.
    /// (주소가 사설 IPv6뿐인 VPN은 이 기기 터널과 구분할 수 없어 VPN으로 보지 않는다)
    public static func isGlobalIPv6(firstByte: UInt8) -> Bool {
        firstByte & 0xE0 == 0x20
    }
}
