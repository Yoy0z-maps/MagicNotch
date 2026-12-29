import BuddyCore
import SwiftUI

struct BuddySettingsView: View {
    @Bindable var settings: BuddySettings
    let animator: BuddyAnimator
    /// 고른 캐릭터로 이펙트를 미리 볼 사용률
    @State private var previewUsage = 0.6

    private let columns = [GridItem(.adaptive(minimum: 92), spacing: 8)]

    var body: some View {
        Form {
            Section(L("캐릭터")) {
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(BuddyCharacter.allCases) { character in
                        CharacterCell(character: character, selected: settings.character == character, colorful: settings.colorful) {
                            settings.character = character
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            Section {
                HStack(spacing: 16) {
                    BuddyPreview(character: settings.character, usage: previewUsage, colorful: settings.colorful, scale: 2.4)
                        .frame(width: 76, height: 48)
                    Slider(value: $previewUsage, in: 0...1) { Text(L("CPU 사용량")) }
                        .labelsHidden()
                        .accessibilityLabel(L("CPU 사용량"))
                    Text(verbatim: "\(Int((previewUsage * 100).rounded()))%")
                        .monospacedDigit().foregroundStyle(.secondary)
                        .frame(width: 44, alignment: .trailing)
                }
                LabeledContent(L("지금 CPU 사용량")) {
                    Text(verbatim: animator.usage.map { "\(Int(($0 * 100).rounded()))%" } ?? "–").monospacedDigit()
                }
            } header: {
                Text(L("이펙트 미리 보기"))
            } footer: {
                Text(L("CPU를 많이 쓸수록 빨라지고, 20%·45%·75%를 넘을 때마다 이펙트가 화려해집니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Picker(L("보일 곳"), selection: $settings.placement) {
                    Text(L("마법봉 대신")).tag(BuddyPlacement.replace)
                    Text(L("마법봉 옆에 따로")).tag(BuddyPlacement.beside)
                }
                .disabled(settings.character == .wand)
                Toggle(L("이펙트에 색 입히기"), isOn: $settings.colorful)
                Toggle(L("사용량 숫자 함께 보이기"), isOn: $settings.showPercent)
            } header: {
                Text(L("표시"))
            } footer: {
                Text(L("마법봉 대신 보여도 클릭하면 노치가 열리고, 오른쪽 클릭하면 메뉴가 열립니다. 시스템 설정에서 동작 줄이기를 켜면 움직이지 않고 이펙트만 바뀝니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

private struct CharacterCell: View {
    let character: BuddyCharacter
    let selected: Bool
    let colorful: Bool
    let pick: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: pick) {
            VStack(spacing: 6) {
                // 마우스를 올리면 바쁠 때 모습을 보여 준다
                BuddyPreview(character: character, usage: hovering ? 0.9 : 0.1, colorful: colorful, scale: 1.7, animates: hovering || selected)
                    .frame(height: 32)
                Text(verbatim: character.title).font(.caption).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(selected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(hovering ? 0.08 : 0.04),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? Color.accentColor : .clear, lineWidth: 1.5)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// 설정 화면의 움직이는 미리 보기. 메뉴 막대와 같은 그림과 속도를 쓴다.
private struct BuddyPreview: View {
    let character: BuddyCharacter
    let usage: Double
    let colorful: Bool
    let scale: CGFloat
    var animates = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let interval = BuddyPace.frameInterval(usage: usage)
        TimelineView(.animation(minimumInterval: interval, paused: !animates || reduceMotion)) { timeline in
            let frame = animates && !reduceMotion
                ? Int(timeline.date.timeIntervalSinceReferenceDate / interval) % BuddyPace.frameCount : 2
            Canvas { context, size in
                let art = character.size
                context.translateBy(x: (size.width - art.width * scale) / 2, y: (size.height + art.height * scale) / 2)
                context.scaleBy(x: scale, y: -scale)
                context.withCGContext { cg in
                    cg.clip(to: CGRect(origin: .zero, size: art))
                    cg.beginTransparencyLayer(auxiliaryInfo: nil)
                    character.draw(Sketch(context: cg, ink: colorScheme == .dark ? .white : .black, colorful: colorful,
                                          phase: CGFloat(frame) / CGFloat(BuddyPace.frameCount),
                                          tier: BuddyTier.tier(for: usage, current: .calm)))
                    cg.endTransparencyLayer()
                }
            }
        }
        .accessibilityHidden(true)
    }
}
