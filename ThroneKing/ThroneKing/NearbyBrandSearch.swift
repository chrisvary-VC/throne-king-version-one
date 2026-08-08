import Foundation
import MapKit
import CoreLocation
import Combine

@MainActor
final class NearbyBrandSearch: ObservableObject {
    @Published private(set) var restrooms: [Restroom] = PrototypeData.restrooms
    @Published private(set) var isSearching = false

    private var lastSearchCenter: CLLocation?

    func search(near location: CLLocation?) async {
        let center = location ?? CLLocation(latitude: 32.9662, longitude: -96.8897)
        if let lastSearchCenter, center.distance(from: lastSearchCenter) < 4_000, restrooms.contains(where: { $0.category.contains("Test partner") }) {
            return
        }

        lastSearchCenter = center
        isSearching = true
        defer { isSearching = false }

        var discovered: [Restroom] = []
        for merchant in ["Buc-ee's", "Starbucks"] {
            var request = MKLocalSearch.Request()
            request.naturalLanguageQuery = merchant
            request.resultTypes = .pointOfInterest
            request.region = MKCoordinateRegion(
                center: center.coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.75, longitudeDelta: 0.75)
            )

            if let response = try? await MKLocalSearch(request: request).start() {
                discovered.append(contentsOf: response.mapItems.compactMap { mapItem in
                    makeRestroom(from: mapItem, merchant: merchant)
                })
            }
        }

        let unique = Dictionary(grouping: discovered) {
            "\($0.name.lowercased())|\(String(format: "%.4f", $0.latitude))|\(String(format: "%.4f", $0.longitude))"
        }
        let sorted = unique.values.compactMap(\.first).sorted {
            $0.location.distance(from: center) < $1.location.distance(from: center)
        }

        if !sorted.isEmpty {
            restrooms = sorted
        }
    }

    private func makeRestroom(from mapItem: MKMapItem, merchant: String) -> Restroom? {
        guard let name = mapItem.name,
              name.localizedCaseInsensitiveContains(merchant.replacingOccurrences(of: "'", with: "")) ||
              normalized(name).contains(normalized(merchant)) else {
            return nil
        }

        let coordinate = mapItem.placemark.coordinate
        let isBucees = normalized(merchant).contains("bucee")
        return Restroom(
            name: name,
            category: isBucees ? "Test partner • Travel center" : "Test partner • Coffee shop",
            address: mapItem.placemark.title ?? "Address available in Maps",
            distance: "Nearby",
            walkMinutes: 1,
            score: isBucees ? 4.9 : 4.4,
            access: .customers,
            verified: "Apple Maps location",
            details: isBucees
                ? "Known for abundant, well-maintained restrooms. Check in here to test the Buc-ee's offer."
                : "Customer restroom availability may vary. Check in here to test the Starbucks offer.",
            cleanliness: isBucees ? 5 : 4,
            privacy: 4,
            supplies: isBucees ? 5 : 4,
            accessible: true,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            featured: true
        )
    }

    private func normalized(_ value: String) -> String {
        value.lowercased().filter(\.isLetter)
    }
}
