import ConvertCore
import SwiftUI

struct ConvertSettingsView: View {
    @Bindable var settings: ConvertSettings
    let openWindow: () -> Void

    var body: some View {
        Form {
            Section {
                Picker(L("JPG 품질"), selection: $settings.jpegQuality) {
                    Text(L("높음 (\(95)%)")).tag(0.95)
                    Text(L("보통 (\(85)%)")).tag(0.85)
                    Text(L("작은 파일 (\(70)%)")).tag(0.7)
                }
                Picker(L("크기"), selection: $settings.maxImageSize) {
                    Text(L("원본 크기")).tag(0)
                    ForEach([4096, 2048, 1280], id: \.self) { Text(L("긴 변 \($0)px까지")).tag($0) }
                }
                Toggle(L("위치 정보(GPS) 빼기"), isOn: $settings.removeLocation)
            } header: {
                Text(L("사진"))
            } footer: {
                Text(L("HEIC·WebP·AVIF·JPEG XL·RAW 등을 JPG나 PNG로 바꿉니다. 회전 정보는 그림에 적용하고, 촬영 날짜 등은 남깁니다. 투명한 부분은 JPG에서 흰색이 됩니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Picker(L("MP4 해상도"), selection: $settings.videoResolution) {
                    Text(L("원본")).tag(VideoResolution.original)
                    Text(verbatim: "1080p").tag(VideoResolution.fullHD)
                    Text(verbatim: "720p").tag(VideoResolution.hd)
                }
                Picker(L("GIF 초당 프레임"), selection: $settings.gifFPS) {
                    ForEach([10, 12, 15, 20], id: \.self) { Text(verbatim: "\($0) fps").tag($0) }
                }
                Picker(L("GIF 가로 크기"), selection: $settings.gifWidth) {
                    ForEach([480, 640, 800, 1080], id: \.self) { Text(verbatim: "\($0)px").tag($0) }
                }
            } header: {
                Text(L("동영상"))
            } footer: {
                Text(L("아이폰의 HEVC·ProRes MOV를 H.264·AAC MP4로 바꿔 Windows·Android·웹에서 재생되게 합니다. GIF는 처음 30초까지 만듭니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("저장")) {
                Picker(L("저장할 곳"), selection: $settings.destination) {
                    Text(L("원본과 같은 폴더")).tag(ConvertDestination.beside)
                    Text(L("다운로드 폴더")).tag(ConvertDestination.downloads)
                    Text(L("매번 묻기")).tag(ConvertDestination.ask)
                }
                Toggle(L("끝나면 파일 트레이에 담기"), isOn: $settings.addToTray)
                Toggle(L("끝나면 Finder에서 보기"), isOn: $settings.revealInFinder)
            }

            Section(L("사용법")) {
                Label(L("파일 트레이의 사진·동영상을 오른쪽 클릭하고 JPG로 변환 등을 고릅니다."), systemImage: "1.circle")
                Label(L("또는 마법봉 메뉴의 파일 변환…으로 창을 열고 파일을 끌어 놓습니다."), systemImage: "2.circle")
                Label(L("원본은 그대로 두고, 같은 이름의 새 파일을 만듭니다. 이름이 겹치면 뒤에 숫자를 붙입니다."), systemImage: "3.circle")
                Button(L("파일 변환 창 열기"), action: openWindow)
            }
        }
        .formStyle(.grouped)
    }
}
