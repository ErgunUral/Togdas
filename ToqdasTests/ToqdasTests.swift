//
//  ToqdasTests.swift
//  ToqdasTests
//
//  Created by Ergün Ural on 21.11.2026.
//

import Foundation
import Testing
@testable import Toqdas

struct ToqdasTests {

    @Test func telemetryFreshnessPrefersNewestSource() {
        let now = Date(timeIntervalSince1970: 1_000)
        let freshness = TelemetryFreshness.resolve(
            bleReceivedAt: now.addingTimeInterval(-30),
            cloudUpdatedAt: now.addingTimeInterval(-10),
            now: now
        )

        #expect(freshness.source == .cloud)
        #expect(freshness.age == 10)
        #expect(!freshness.isStale)
    }

    @Test func telemetryFreshnessMarksMissingAndOldDataStale() {
        let now = Date(timeIntervalSince1970: 1_000)
        let missing = TelemetryFreshness.resolve(now: now)
        let old = TelemetryFreshness.resolve(
            bleReceivedAt: now.addingTimeInterval(-121),
            now: now
        )

        #expect(missing.source == .none)
        #expect(missing.isStale)
        #expect(old.source == .ble)
        #expect(old.isStale)
    }

    @Test func watchVehicleCommandCodesRemainMapped() {
        #expect(BLEProtocol.commandCode("lock") == 1)
        #expect(BLEProtocol.commandCode("unlock") == 2)
        #expect(BLEProtocol.commandCode("trunkOpen") == 4)
        #expect(BLEProtocol.commandCode("trunkClose") == 5)
        #expect(BLEProtocol.commandCode("windowsOpen") == 6)
        #expect(BLEProtocol.commandCode("windowsClose") == 7)
        #expect(BLEProtocol.commandCode("climateOn") == nil)
    }

    @Test func watchVehicleCommandsRequireFreshSignedTelemetry() {
        let now = Date(timeIntervalSince1970: 1_000)
        let telemetry = BleTelemetry(
            locked: 1,
            doors: [0, 0, 0, 0],
            trunkAjar: 0,
            powerState: 4,
            counter: 1,
            receivedAt: now.addingTimeInterval(-21)
        )

        #expect(BLECommandPolicy.rejection(code: 6, linkReady: true,
                                           telemetry: telemetry, now: now) == .telemetryStale)
        #expect(BLECommandPolicy.rejection(code: 6, linkReady: false,
                                           telemetry: telemetry, now: now) == .linkNotReady)
    }

    @Test func watchLockCommandsRequireKnownLockState() {
        let now = Date(timeIntervalSince1970: 1_000)
        let telemetry = BleTelemetry(
            locked: 0,
            doors: [0, 0, 0, 0],
            trunkAjar: 0,
            powerState: 4,
            counter: 1,
            receivedAt: now
        )

        #expect(BLECommandPolicy.rejection(code: 1, linkReady: true,
                                           telemetry: telemetry, now: now) == .lockStateUnknown)
    }

    @Test func watchSnapshotPreservesAPIReceiveTimeAndReadsLegacyPayload() throws {
        let receivedAt = Date(timeIntervalSince1970: 1_234)
        let snapshot = WatchSnapshot(
            vin: "TEST",
            vehicleName: "Test",
            locked: true,
            doorCount: 4,
            openDoors: 0,
            trunkAjar: false,
            powerState: 4,
            ready: true,
            bleState: "Hazır",
            updatedAt: 1_200,
            cloudReceivedAt: receivedAt.timeIntervalSince1970,
            telemetryAge: 5,
            batteryPercent: 70,
            rangeKM: 300,
            outsideTemperatureC: 20
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(WatchSnapshot.self, from: data)
        #expect(decoded.cloudReceivedAt == receivedAt.timeIntervalSince1970)

        var legacyPayload = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        legacyPayload.removeValue(forKey: "cloudReceivedAt")
        let legacyData = try JSONSerialization.data(withJSONObject: legacyPayload)
        let legacyDecoded = try JSONDecoder().decode(WatchSnapshot.self, from: legacyData)
        #expect(legacyDecoded.cloudReceivedAt == nil)
    }

    @Test func widgetSnapshotPreservesAPIReceiveTimeAndFormatsIt() throws {
        let receivedAt = Date(timeIntervalSince1970: 1_234)
        let snapshot = VehicleWidgetSnapshot(
            vehicleName: "Test",
            plate: nil,
            locked: true,
            batteryPercent: 70,
            rangeKM: 300,
            monthlyChargeSpendTRY: nil,
            bleReady: false,
            bleUpdatedAt: nil,
            cloudUpdatedAt: receivedAt.addingTimeInterval(-60),
            cloudReceivedAt: receivedAt,
            savedAt: receivedAt
        )

        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(VehicleWidgetSnapshot.self, from: data)
        #expect(decoded.cloudReceivedAt == receivedAt)
        #expect(decoded.displayAPIReceivedAt == receivedAt.formatted(date: .omitted, time: .shortened))
    }

}
