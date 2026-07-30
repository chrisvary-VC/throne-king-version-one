import Foundation

struct Restroom: Identifiable, Hashable {
    enum Access: String, Hashable {
        case publicAccess = "Public"
        case customers = "Customers"
        case code = "Code needed"
    }

    let id = UUID()
    let name: String
    let category: String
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
    let positionX: Double
    let positionY: Double
    let featured: Bool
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
            positionX: 0.57,
            positionY: 0.31,
            featured: true
        ),
        Restroom(
            name: "Carrollton Public Library",
            category: "Public building",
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
            positionX: 0.28,
            positionY: 0.47,
            featured: true
        ),
        Restroom(
            name: "Royal Fuel",
            category: "Gas station",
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
            positionX: 0.72,
            positionY: 0.64,
            featured: false
        ),
        Restroom(
            name: "Mary Heads Carter Park",
            category: "Park",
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
            positionX: 0.38,
            positionY: 0.76,
            featured: false
        )
    ]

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
