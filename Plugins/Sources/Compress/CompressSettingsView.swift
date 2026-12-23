import AppKit
import ArchiveCore
import SwiftUI

struct CompressSettingsView: View {
    @Bindable var settings: CompressSettings

    var body: some View {
        Form {
            Section {
                Picker(L("파일 이름 인코딩"), selection: $settings.nameEncoding) {
                    ForEach(ZipNameEncoding.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                Toggle(L("Mac 전용 파일 빼기 (.DS_Store, __MACOSX, ._파일)"), isOn: $settings.skipMacJunk)
                Toggle(L("한글 자모 합치기 (NFC)"), isOn: $settings.composeNames)
                Toggle(L("Windows에서 못 쓰는 글자 바꾸기 (: ? * 등)"), isOn: $settings.windowsSafeNames)
                Toggle(L("사진·동영상처럼 이미 압축된 파일은 그대로 담기"), isOn: $settings.storeCompressedFormats)
            } header: {
                Text(L("압축하기"))
            } footer: {
                Text(L("Windows 10 이후와 대부분의 프로그램은 UTF-8 이름을 읽습니다. 받는 쪽이 오래된 한국어 Windows라면 CP949를 고르세요. 이때도 UTF-8 이름을 함께 넣어 둡니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section {
                Picker(L("이름 인코딩"), selection: $settings.extractEncoding) {
                    Text(L("자동으로 알아내기")).tag(ZipNameEncoding?.none)
                    ForEach(ZipNameEncoding.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
                Toggle(L("Mac 전용 파일 빼기 (.DS_Store, __MACOSX, ._파일)"), isOn: $settings.extractSkipJunk)
                Toggle(L("다 풀면 압축 파일을 휴지통으로"), isOn: $settings.trashArchiveAfterExtract)
            } header: {
                Text(L("압축 풀기"))
            } footer: {
                Text(L("zip은 Windows에서 만든 한국어·일본어·중국어 이름도 깨지지 않게 풉니다. 7z, rar, tar, gz, bz2, xz, iso, cab, lzh도 풀 수 있습니다."))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section(L("저장 위치")) {
                Picker(L("만든 파일 두기"), selection: $settings.destination) {
                    Text(L("원래 파일 옆")).tag(CompressSettings.Destination.beside)
                    Text(L("지정한 폴더")).tag(CompressSettings.Destination.folder)
                }
                if settings.destination == .folder {
                    HStack {
                        Text(settings.destinationFolderPath.replacingOccurrences(of: NSHomeDirectory(), with: "~"))
                            .foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
                        Spacer()
                        Button(L("바꾸기…"), action: chooseFolder)
                    }
                }
                Toggle(L("끝나면 Finder에서 보기"), isOn: $settings.revealResult)
            }

            Section(L("사용법")) {
                Label(L("메뉴 막대의 마법봉을 오른쪽 클릭 → 압축 → 압축 창 열기에서 파일을 끌어다 놓습니다."), systemImage: "1.circle")
                Label(L("파일 트레이의 파일을 오른쪽 클릭해도 압축하거나 풀 수 있습니다."), systemImage: "2.circle")
                Label(L("압축 파일을 오른쪽 클릭 → 다음으로 열기 → Magic Notch를 고르면 바로 풉니다."), systemImage: "3.circle")
            }
        }
        .formStyle(.grouped)
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.directoryURL = URL(fileURLWithPath: settings.destinationFolderPath)
        if panel.runModal() == .OK, let url = panel.url {
            settings.destinationFolderPath = url.path
        }
    }
}
