import Testing
@testable import ThroneKing

struct ThroneKingTests {
    @Test func prototypeContainsNearbyRestrooms() {
        #expect(PrototypeData.restrooms.count >= 4)
    }

    @Test func restroomScoresStayWithinFiveCrowns() {
        #expect(PrototypeData.restrooms.allSatisfy { (1.0...5.0).contains($0.score) })
    }

    @Test func nearestThroneIsWalkable() {
        let nearest = PrototypeData.restrooms.min { $0.walkMinutes < $1.walkMinutes }
        #expect(nearest?.walkMinutes == 4)
    }
}
