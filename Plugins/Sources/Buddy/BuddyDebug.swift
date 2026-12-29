#if DEBUG
import AppKit
import BuddyCore
import SwiftUI

extension BuddyPlugin {
    /// 스토어 그림용 예시: 단계별 캐릭터 그림을 어두운·밝은 메뉴 막대용으로 저장하고, 설정 화면에 보일 값을 넣는다
    @objc func debugRenderSamples(_ folder: NSURL) {
        guard let folder = folder as URL? else { return }
        animator.debugSample(0.37)
        settings.character = .cat
        for character in BuddyCharacter.allCases {
            for tier in BuddyTier.allCases {
                let image = BuddyRenderer.image(character, frame: 2, tier: tier, colorful: true)
                let scale: CGFloat = 8
                guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(image.size.width * scale),
                                                 pixelsHigh: Int(image.size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                                                 hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                                 bytesPerRow: 0, bitsPerPixel: 0) else { continue }
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
                NSAppearance(named: .darkAqua)?.performAsCurrentDrawingAppearance {
                    image.draw(in: NSRect(x: 0, y: 0, width: image.size.width * scale, height: image.size.height * scale))
                }
                NSGraphicsContext.restoreGraphicsState()
                try? rep.representation(using: .png, properties: [:])?
                    .write(to: folder.appending(path: "buddy-\(character.rawValue)-\(tier.rawValue).png"))
            }
        }
    }
}
#endif
