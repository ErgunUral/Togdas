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

    @Test func rejectsImpossibleCurrentTripDistance() throws {
        let data = Data(#"""
        {
          "lastTripInfo": {
            "currentTrip": {
              "distance": 3299000,
              "avgSpeed": 48,
              "duration": { "hours": 1, "minutes": 25 }
            }
          }
        }
        """#.utf8)

        let extras = try #require(VehicleExtras(data: data))

        #expect(extras.currentTrip?.distance == nil)
        #expect(extras.currentTrip?.avgSpeed == 48)
    }

    @Test func parsesAllWindowPositionsAsApproximatePercentages() throws {
        let data = Data(#"""
        {
          "windowPositions": {
            "frontLeft": { "percent": 4.5 },
            "frontRight": { "percent": 5.5 },
            "rearLeft": { "percent": 2 },
            "rearRight": { "percent": 6.5 }
          }
        }
        """#.utf8)

        let extras = try #require(VehicleExtras(data: data))

        #expect(extras.windowPositions.count == 4)
        #expect(extras.windowPositions.map { $0.percent } == [4.5, 5.5, 2, 6.5])
        #expect(extras.windowPositions.allSatisfy { $0.isApproximate })
    }
}
