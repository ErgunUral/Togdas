import Foundation
import Testing
@testable import Toqdas

struct VehicleTelemetryTests {
    @Test func parsesCurrentSpeedFromExplicitVehicleSpeedField() throws {
        let data = Data(#"""
        {
          "telemetry": {
            "vehicleSpeed": 72.5
          }
        }
        """#.utf8)

        let telemetry = try VehicleTelemetry(data: data)

        #expect(telemetry.currentSpeedKPH == 72.5)
    }

    @Test func parsesNestedCurrentSpeed() throws {
        let data = Data(#"""
        {
          "telemetry": {
            "speed": {
              "content": {
                "speedValue": 48
              }
            }
          }
        }
        """#.utf8)

        let telemetry = try VehicleTelemetry(data: data)

        #expect(telemetry.currentSpeedKPH == 48)
    }

    @Test func doesNotUseAverageTripSpeedAsCurrentSpeed() throws {
        let data = Data(#"""
        {
          "telemetry": {
            "lastTripInfo": {
              "currentTrip": {
                "avgSpeed": 64
              }
            }
          }
        }
        """#.utf8)

        let telemetry = try VehicleTelemetry(data: data)

        #expect(telemetry.currentSpeedKPH == nil)
    }

    @Test func rejectsImpossibleCurrentSpeed() throws {
        let data = Data(#"""
        {
          "telemetry": {
            "vehicleSpeed": 401
          }
        }
        """#.utf8)

        let telemetry = try VehicleTelemetry(data: data)

        #expect(telemetry.currentSpeedKPH == nil)
    }
}
