import Foundation
import CoreLocation

struct Restroom: Identifiable, Hashable {
    enum Access: String, Hashable {
        case publicAccess = "Public"
        case customers = "Customers"
        case code = "Code needed"
    }

    let id = UUID()
    let name: String
    let category: String
    let address: String
    let distance: String
    let walkMinutes: Int
    let score: Double
    let access: Access
    let verified: String
    let details: String
    let cleanliness: Int
    let privacy: Int
    let supplies: Int
    let accessible: Bool
    let latitude: Double
    let longitude: Double
    let featured: Bool

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var location: CLLocation {
        CLLocation(latitude: latitude, longitude: longitude)
    }

    func distanceInMiles(from userLocation: CLLocation?) -> Double? {
        guard let userLocation else { return nil }
        return location.distance(from: userLocation) / 1_609.344
    }

    func distanceDescription(from userLocation: CLLocation?) -> String {
        guard let miles = distanceInMiles(from: userLocation) else { return distance }
        if miles < 0.1 {
            return "\(Int((miles * 5_280).rounded())) ft"
        }
        return String(format: "%.1f mi", miles)
    }

    func walkMinutes(from userLocation: CLLocation?) -> Int {
        guard let miles = distanceInMiles(from: userLocation) else { return walkMinutes }
        return max(1, Int((miles * 20).rounded()))
    }
}

struct RoyalActivity: Identifiable {
    let id = UUID()
    let icon: String
    let title: String
    let detail: String
    let points: String
    let colorName: String
}

struct RoyalOffer: Identifiable {
    let id = UUID()
    let merchant: String
    let title: String
    let detail: String
    let symbol: String
    let expires: String
}

enum PrototypeData {
    static let restrooms = [
        Restroom(
            name: "The Coffee House",
            category: "Coffee shop",
            address: "1106 S Broadway St, Carrollton, TX",
            distance: "0.2 mi",
            walkMinutes: 4,
            score: 4.8,
            access: .customers,
            verified: "Verified 12 min ago",
            details: "Single-user restroom near the back counter.",
            cleanliness: 5,
            privacy: 5,
            supplies: 4,
            accessible: true,
            latitude: 32.95158,
            longitude: -96.90872,
            featured: true
        ),
        Restroom(
            name: "Carrollton Public Library",
            category: "Public building",
            address: "1700 Keller Springs Rd, Carrollton, TX",
            distance: "0.4 mi",
            walkMinutes: 7,
            score: 4.6,
            access: .publicAccess,
            verified: "Verified today",
            details: "Family and accessible restrooms on the first floor.",
            cleanliness: 5,
            privacy: 4,
            supplies: 5,
            accessible: true,
            latitude: 32.96883,
            longitude: -96.89030,
            featured: true
        ),
        Restroom(
            name: "Royal Fuel",
            category: "Gas station",
            address: "2145 N Josey Ln, Carrollton, TX",
            distance: "0.7 mi",
            walkMinutes: 12,
            score: 3.9,
            access: .code,
            verified: "Verified 3 days ago",
            details: "Ask the cashier for the restroom code.",
            cleanliness: 4,
            privacy: 3,
            supplies: 4,
            accessible: false,
            latitude: 32.97486,
            longitude: -96.88972,
            featured: false
        ),
        Restroom(
            name: "Mary Heads Carter Park",
            category: "Park",
            address: "2320 Heads Ln, Carrollton, TX",
            distance: "0.9 mi",
            walkMinutes: 16,
            score: 4.3,
            access: .publicAccess,
            verified: "Verified yesterday",
            details: "Restroom building beside the main playground.",
            cleanliness: 4,
            privacy: 4,
            supplies: 4,
            accessible: true,
            latitude: 32.98612,
            longitude: -96.86592,
            featured: false
        )
    ]

    static func nearestRestroom(to userLocation: CLLocation?) -> Restroom? {
        guard let userLocation else {
            return restrooms.min { $0.walkMinutes < $1.walkMinutes }
        }
        return restrooms.min {
            $0.location.distance(from: userLocation) < $1.location.distance(from: userLocation)
        }
    }

    static let activities = [
        RoyalActivity(icon: "checkmark.seal.fill", title: "The Coffee House", detail: "A noble deposit was recorded.", points: "+25", colorName: "green"),
        RoyalActivity(icon: "mappin.and.ellipse", title: "New throne discovered", detail: "You added Carrollton Public Library.", points: "+50", colorName: "blue"),
        RoyalActivity(icon: "flame.fill", title: "Seven-day reign", detail: "Your streak continues.", points: "+75", colorName: "orange")
    ]

    static let offers = [
        RoyalOffer(merchant: "The Coffee House", title: "Free size upgrade", detail: "Save after checking in", symbol: "cup.and.saucer.fill", expires: "2h 18m"),
        RoyalOffer(merchant: "Royal Fuel", title: "20¢ off any drink", detail: "Available nearby", symbol: "takeoutbag.and.cup.and.straw.fill", expires: "Today")
    ]
}
