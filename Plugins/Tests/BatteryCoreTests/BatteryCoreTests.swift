import Foundation
import Testing
@testable import BatteryCore

@Suite struct BatteryCoreTests {
    @Test func parsesNativeLimit() {
        let output = """
        Battery level limits:
        (
                {
                Terminated = 0;
                chargeSocLimitReason = manualChargeLimit;
                chargeSocLimitSoc = 85;
            },
                {
                chargeSocLimitSoc = 85;
            }
        )
        """
        #expect(ChargeLimitParser.parse(output) == 85)
        #expect(ChargeLimitParser.parse("Battery level limits:\n(\n)") == nil)
        #expect(ChargeLimitParser.parse("chargeSocLimitSoc = 100;") == 100)
    }

    @Test func chargeStates() {
        #expect(ChargeState.of(BatteryStatus(level: 50, isCharging: true, isPluggedIn: true), limit: 85) == .charging)
        #expect(ChargeState.of(BatteryStatus(level: 85, isPluggedIn: true), limit: 85) == .heldAtLimit(85))
        #expect(ChargeState.of(BatteryStatus(level: 70, isPluggedIn: true), limit: 85) == .pluggedNotCharging)
        #expect(ChargeState.of(BatteryStatus(level: 100, isPluggedIn: true, isFullyCharged: true), limit: nil) == .full)
        #expect(ChargeState.of(BatteryStatus(level: 40), limit: 85) == .onBattery)
    }

    @Test func health() {
        #expect(BatteryStatus(level: 80, designCapacity: 6249, nominalCapacity: 5856).estimatedHealth == 94)
        #expect(BatteryStatus(level: 80).estimatedHealth == nil)
    }

    @Test func targetAlertFiresOnce() {
        var state = BatteryAlertState()
        func check(_ level: Int, charging: Bool, plugged: Bool = true) -> [BatteryAlertState.Alert] {
            state.evaluate(BatteryStatus(level: level, isCharging: charging, isPluggedIn: plugged), targetLevel: 80, lowLevel: 20, hotTemperature: nil)
        }
        #expect(check(78, charging: true).isEmpty)
        #expect(check(80, charging: true) == [.reachedTarget(80)])
        #expect(check(81, charging: true).isEmpty)
        // 뽑았다가 다시 꽂고 충전하면 다시 알린다
        #expect(check(79, charging: false, plugged: false).isEmpty)
        #expect(check(80, charging: true) == [.reachedTarget(80)])
        // 한도에 멈춘 채로 시작하면 알리지 않는다
        var held = BatteryAlertState()
        #expect(held.evaluate(BatteryStatus(level: 85, isPluggedIn: true), targetLevel: 80, lowLevel: nil, hotTemperature: nil).isEmpty)
        // 목표에 닿자마자 충전이 멈춰도 (목표 = macOS 한도) 알린다
        var exact = BatteryAlertState()
        #expect(exact.evaluate(BatteryStatus(level: 84, isCharging: true, isPluggedIn: true), targetLevel: 85, lowLevel: nil, hotTemperature: nil).isEmpty)
        #expect(exact.evaluate(BatteryStatus(level: 85, isPluggedIn: true), targetLevel: 85, lowLevel: nil, hotTemperature: nil) == [.reachedTarget(85)])
    }

    @Test func lowAndHotAlerts() {
        var state = BatteryAlertState()
        #expect(state.evaluate(BatteryStatus(level: 20), targetLevel: nil, lowLevel: 20, hotTemperature: nil) == [.low(20)])
        #expect(state.evaluate(BatteryStatus(level: 18), targetLevel: nil, lowLevel: 20, hotTemperature: nil).isEmpty)
        #expect(state.evaluate(BatteryStatus(level: 18, isPluggedIn: true), targetLevel: nil, lowLevel: 20, hotTemperature: nil).isEmpty)
        #expect(state.evaluate(BatteryStatus(level: 17), targetLevel: nil, lowLevel: 20, hotTemperature: nil) == [.low(17)])

        var hot = BatteryAlertState()
        #expect(hot.evaluate(BatteryStatus(level: 50, temperature: 41), targetLevel: nil, lowLevel: nil, hotTemperature: 40) == [.hot(41)])
        #expect(hot.evaluate(BatteryStatus(level: 50, temperature: 39), targetLevel: nil, lowLevel: nil, hotTemperature: 40).isEmpty)
        #expect(hot.evaluate(BatteryStatus(level: 50, temperature: 36), targetLevel: nil, lowLevel: nil, hotTemperature: 40).isEmpty)
        #expect(hot.evaluate(BatteryStatus(level: 50, temperature: 40), targetLevel: nil, lowLevel: nil, hotTemperature: 40) == [.hot(40)])
    }
}
