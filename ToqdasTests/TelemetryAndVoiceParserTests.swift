import Foundation
import Testing
@testable import Toqdas

struct TelemetryAndVoiceParserTests {
    @Test func parsesRootDataRemainingPercentAndRejectsBoolean() throws {
        let valid = Data(#"""
        {
          "dataVolume": 84,
          "telemetry": {}
        }
        """#.utf8)
        let telemetry = try VehicleTelemetry(data: valid)
        #expect(telemetry.dataRemainingPercent == 84)

        let boolean = Data(#"""
        {
          "dataVolume": true,
          "telemetry": {}
        }
        """#.utf8)
        let booleanTelemetry = try VehicleTelemetry(data: boolean)
        #expect(booleanTelemetry.dataRemainingPercent == nil)
    }

    @Test func parsesExplicitSpeedAndExtrasWithoutInventingSpeed() throws {
        let data = Data(#"""
        {
          "telemetry": {
            "vehicleSpeed": 72.5,
            "battery": {
              "content": {
                "batteryTotalEnergy": {
                  "batteryTotalEnergyValue": 75.2
                },
                "cycle": 12,
                "temperature": 31
              }
            },
            "tireTemperature": {
              "tireTemperatureContent": {
                "frontLeftTireTemp": { "frontLeftTireTempValue": 28 },
                "frontRightTireTemp": { "frontRightTireTempValue": 29 },
                "rearLeftTireTemp": { "rearLeftTireTempValue": 30 },
                "rearRightTireTemp": { "rearRightTireTempValue": 31 }
              }
            }
          },
          "lastTripInfo": {
            "currentTrip": {
              "distance": 103164,
              "avgSpeed": 48,
              "avgConsumptions": 18.4,
              "duration": { "hours": 1, "minutes": 25 }
            }
          },
          "manufacture": "Togg",
          "model": "T10X",
          "year": "2026",
          "color": "blue",
          "versionInfo": { "version": "1.2.3" }
        }
        """#.utf8)

        let telemetry = try VehicleTelemetry(data: data)
        let extras = VehicleExtras(data: data)

        #expect(telemetry.currentSpeedKPH == 72.5)
        #expect(extras?.currentTrip?.distance == 103.164)
        #expect(extras?.currentTrip?.durationMinutes == 85)
        #expect(extras?.batteryTotalEnergy == 75.2)
        #expect(extras?.tireTemperatures == [28, 29, 30, 31])
        #expect(extras?.softwareVersion == "1.2.3")
        #expect(extras?.manufacture == "Togg")
    }

    @Test func voiceParserNormalizesAndKeepsAmbiguousCommandsSafe() {
        let parser = VoiceCommandParser()

        let result = parser.parseDetailed("  Klimayı 22 derece yap! ")
        #expect(result.normalizedText == "klimayi 22 derece yap")
        #expect(result.command == .climate(on: true, temperature: 22))

        #expect(parser.parse("kapıları açma") == .unknown)
        #expect(parser.parse("klima ve batarya durumu") == .ambiguous)
    }

    @Test func voiceParserParsesAutoLockDurationAndToggle() {
        let parser = VoiceCommandParser()

        #expect(parser.parse("oto kilit 20 dakika") == .autoOff(enabled: nil, minutes: 20))
        #expect(parser.parse("oto kilit süresiz") == .autoOff(enabled: false, minutes: nil))
        #expect(parser.parse("oto kilit sayacı aç") == .autoOff(enabled: true, minutes: nil))
        #expect(parser.parse("otomatik kilidi kapat") == .automaticLock(on: false))
    }
}
