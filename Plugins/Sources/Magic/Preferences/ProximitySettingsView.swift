import SwiftUI

struct ProximitySettingsView: View {
    @Binding var profile: LayoutProfile
    @ObservedObject var monitor: PhoneProximityMonitor

    @State private var isDiscovering = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                enableSection
                if profile.proximityEnabled {
                    registeredDeviceSection
                    discoverySection
                }
            }
            .padding(20)
        }
        .onDisappear {
            if isDiscovering { stopDiscovery() }
        }
    }

    // MARK: - Enable toggle

    private var enableSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("근접 감지"))
                .font(.headline)
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 8) {
                Toggle(L("등록된 기기가 근처에 오면 화면 깨우기 + 앱 배치"), isOn: $profile.proximityEnabled)
                Text(L("디스플레이 슬립 상태에서 블루투스로 기기를 감지합니다."))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }

    // MARK: - Registered device

    private var registeredDeviceSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("등록된 기기"))
                .font(.headline)
                .foregroundColor(.secondary)

            HStack {
                if let name = profile.registeredDeviceName, let idStr = profile.registeredDeviceID {
                    Image(systemName: "iphone")
                        .foregroundColor(.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(name).fontWeight(.medium)
                        Text(idStr)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer()
                    if monitor.isRegisteredDeviceNearby {
                        Label(L("근처에 있음"), systemImage: "dot.radiowaves.left.and.right")
                            .font(.caption)
                            .foregroundColor(.green)
                    }
                    Button(L("등록 해제")) {
                        profile.registeredDeviceID = nil
                        profile.registeredDeviceName = nil
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.red)
                } else {
                    Image(systemName: "iphone.slash")
                        .foregroundColor(.secondary)
                    Text(L("등록된 기기 없음"))
                        .foregroundColor(.secondary)
                }
            }
            .padding(12)
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
    }

    // MARK: - Discovery

    private var discoverySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L("주변 기기 스캔"))
                    .font(.headline)
                    .foregroundColor(.secondary)
                Spacer()
                Button(isDiscovering ? L("스캔 중지") : L("스캔 시작")) {
                    toggleDiscovery()
                }
                .buttonStyle(.bordered)
            }

            VStack(spacing: 0) {
                if monitor.discoveredDevices.isEmpty {
                    Text(isDiscovering ? L("스캔 중…  블루투스가 켜진 기기를 가까이 두세요.") : L("스캔을 시작하면 주변 기기가 표시됩니다."))
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(16)
                } else {
                    ForEach(monitor.discoveredDevices) { device in
                        DeviceRow(device: device, isRegistered: device.id.uuidString == profile.registeredDeviceID) {
                            profile.registeredDeviceID = device.id.uuidString
                            profile.registeredDeviceName = device.name
                            stopDiscovery()
                        }
                        if device.id != monitor.discoveredDevices.last?.id {
                            Divider().padding(.leading, 40)
                        }
                    }
                }
            }
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)

            Text(L("스캔 결과에서 등록할 기기를 탭하세요. iPhone은 보통 \"iPhone\" 또는 기기 이름으로 표시됩니다."))
                .font(.caption)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Helpers

    private func toggleDiscovery() {
        if isDiscovering { stopDiscovery() } else { startDiscovery() }
    }

    private func startDiscovery() {
        isDiscovering = true
        monitor.collectsDevices = true
        monitor.startScanning()
    }

    private func stopDiscovery() {
        isDiscovering = false
        monitor.collectsDevices = false
        // Keep monitoring if a device is registered and proximity is enabled
        if profile.proximityEnabled && profile.registeredDeviceID != nil {
            // Monitor keeps running (scanning continues in background)
        } else {
            monitor.stopScanning()
        }
    }
}

// MARK: - Device row

private struct DeviceRow: View {
    let device: DiscoveredDevice
    let isRegistered: Bool
    let onRegister: () -> Void

    var body: some View {
        HStack {
            Image(systemName: deviceIcon)
                .foregroundColor(.accentColor)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 2) {
                Text(device.name).fontWeight(isRegistered ? .semibold : .regular)
                Text(verbatim: "RSSI \(device.rssi) dBm")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            Spacer()
            if isRegistered {
                Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
            } else {
                Button(L("등록")) { onRegister() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var deviceIcon: String {
        let lower = device.name.lowercased()
        if lower.contains("iphone") { return "iphone" }
        if lower.contains("ipad")   { return "ipad" }
        if lower.contains("mac")    { return "laptopcomputer" }
        return "wifi"
    }
}
