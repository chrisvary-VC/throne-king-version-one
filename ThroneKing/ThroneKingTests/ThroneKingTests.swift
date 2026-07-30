import Testing
import CoreLocation
@testable import ThroneKing

struct ThroneKingTests {
    @Test func prototypeContainsNearbyRestrooms() {
        #expect(PrototypeData.restrooms.count >= 4)
    }

    @Test func restroomScoresStayWithinFiveCrowns() {
        #expect(PrototypeData.restrooms.allSatisfy { (1.0...5.0).contains($0.score) })
    }

    @Test func nearestThroneIsWalkable() {
        let nearest = PrototypeData.nearestRestroom(to: nil)
        #expect(nearest?.walkMinutes == 4)
    }

    @Test func restroomCoordinatesAreValid() {
        #expect(PrototypeData.restrooms.allSatisfy {
            (-90.0...90.0).contains($0.latitude) &&
            (-180.0...180.0).contains($0.longitude)
        })
    }

    @Test func nearestThroneUsesLiveDistance() {
        let library = PrototypeData.restrooms[1]
        let nearby = CLLocation(
            latitude: library.latitude + 0.0001,
            longitude: library.longitude + 0.0001
        )
        #expect(PrototypeData.nearestRestroom(to: nearby)?.name == library.name)
    }
}
