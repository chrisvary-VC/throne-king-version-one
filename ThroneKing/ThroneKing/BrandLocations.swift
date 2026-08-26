import SwiftUI
import Foundation
import MapKit
import CoreLocation
import Combine

enum LocationBrand: String, CaseIterable, Codable {
    case bucees, starbucks, shell, exxon, chevron, valero, quikTrip, loves, pilot, circleK, raceTrac, murphyUSA, sevenEleven, texaco, phillips66, conoco, marathon
    case bp, sunoco, speedway, caseys, wawa, sheetz, kwikTrip, sinclair, citgo, arco, maverik, kumAndGo
    case unknown

    var displayName: String {
        switch self {
        case .bucees: return "Buc-ee's"
        case .starbucks: return "Starbucks"
        case .shell: return "Shell"
        case .exxon: return "Exxon"
        case .chevron: return "Chevron"
        case .valero: return "Valero"
        case .quikTrip: return "QuikTrip"
        case .loves: return "Love's"
        case .pilot: return "Pilot"
        case .circleK: return "Circle K"
        case .raceTrac: return "RaceTrac"
        case .murphyUSA: return "Murphy USA"
        case .sevenEleven: return "7-Eleven"
        case .texaco: return "Texaco"
        case .phillips66: return "Phillips 66"
        case .conoco: return "Conoco"
        case .marathon: return "Marathon"
        case .bp: return "BP"
        case .sunoco: return "Sunoco"
        case .speedway: return "Speedway"
        case .caseys: return "Casey's"
        case .wawa: return "Wawa"
        case .sheetz: return "Sheetz"
        case .kwikTrip: return "Kwik Trip"
        case .sinclair: return "Sinclair"
        case .citgo: return "CITGO"
        case .arco: return "ARCO"
        case .maverik: return "Maverik"
        case .kumAndGo: return "Kum & Go"
        case .unknown: return "Local partner"
        }
    }

    var query: String {
        switch self {
        case .bucees: return "Buc-ee's"
        case .starbucks: return "Starbucks"
        case .shell: return "Shell gas station"
        case .exxon: return "Exxon gas station"
        case .chevron: return "Chevron gas station"
        case .valero: return "Valero gas station"
        case .quikTrip: return "QuikTrip"
        case .loves: return "Love's Travel Stop"
        case .pilot: return "Pilot Travel Center"
        case .circleK: return "Circle K"
        case .raceTrac: return "RaceTrac"
        case .murphyUSA: return "Murphy USA"
        case .sevenEleven: return "7-Eleven gas station"
        case .texaco: return "Texaco gas station"
        case .phillips66: return "Phillips 66"
        case .conoco: return "Conoco gas station"
        case .marathon: return "Marathon gas station"
        case .bp: return "BP gas station"
        case .sunoco: return "Sunoco gas station"
        case .speedway: return "Speedway gas station"
        case .caseys: return "Casey's General Store"
        case .wawa: return "Wawa"
        case .sheetz: return "Sheetz"
        case .kwikTrip: return "Kwik Trip gas station"
        case .sinclair: return "Sinclair gas station"
        case .citgo: return "CITGO gas station"
        case .arco: return "ARCO gas station"
        case .maverik: return "Maverik Adventure's First Stop"
        case .kumAndGo: return "Kum & Go"
        case .unknown: return "gas station"
        }
    }

    var shortMark: String {
        switch self {
        case .bucees: return "B"
        case .starbucks: return "★"
        case .shell: return "S"
        case .exxon: return "X"
        case .chevron: return "C"
        case .valero: return "V"
        case .quikTrip: return "QT"
        case .loves: return "L"
        case .pilot: return "P"
        case .circleK: return "K"
        case .raceTrac: return "R"
        case .murphyUSA: return "M"
        case .sevenEleven: return "7"
        case .texaco: return "T"
        case .phillips66: return "66"
        case .conoco: return "CO"
        case .marathon: return "M"
        case .bp: return "bp"
        case .sunoco: return "SUN"
        case .speedway: return "SW"
        case .caseys: return "C"
        case .wawa: return "W"
        case .sheetz: return "SH"
        case .kwikTrip: return "KT"
        case .sinclair: return "DINO"
        case .citgo: return "CIT"
        case .arco: return "A"
        case .maverik: return "MV"
        case .kumAndGo: return "K&G"
        case .unknown: return "?"
        }
    }

    var demoProduct: String {
        switch self {
        case .bucees: return "Beaver Nuggets"
        case .starbucks: return "Grande brewed coffee"
        case .shell: return "Fountain drink"
        case .exxon: return "Bottled water"
        case .chevron: return "Coffee"
        case .valero: return "Fountain drink"
        case .quikTrip: return "Roller grill item"
        case .loves: return "Fresh coffee"
        case .pilot: return "Fountain drink"
        case .circleK: return "Polar Pop"
        case .raceTrac: return "Frozen beverage"
        case .murphyUSA: return "Bottled soda"
        case .sevenEleven: return "Big Gulp"
        case .texaco: return "Packaged snack"
        case .phillips66: return "Fountain drink"
        case .conoco: return "Coffee"
        case .marathon: return "Bottled water"
        case .bp: return "Coffee"
        case .sunoco: return "Fountain drink"
        case .speedway: return "Speedy Freeze"
        case .caseys: return "Pizza slice"
        case .wawa: return "Fresh coffee"
        case .sheetz: return "Fountain drink"
        case .kwikTrip: return "Glazer donut"
        case .sinclair: return "Bottled water"
        case .citgo: return "Packaged snack"
        case .arco: return "Fountain drink"
        case .maverik: return "BonFire burrito"
        case .kumAndGo: return "Fountain drink"
        case .unknown: return "Fountain drink"
        }
    }

    static func matching(_ value: String) -> LocationBrand {
        let normalized = value.lowercased().filter { $0.isLetter || $0.isNumber }
        if normalized.contains("bucee") { return .bucees }
        if normalized.contains("starbucks") { return .starbucks }
        if normalized.contains("shell") { return .shell }
        if normalized.contains("exxon") || normalized.contains("mobil") { return .exxon }
        if normalized.contains("chevron") { return .chevron }
        if normalized.contains("valero") { return .valero }
        if normalized.contains("quiktrip") || normalized == "qt" { return .quikTrip }
        if normalized.contains("love") && normalized.contains("travel") { return .loves }
        if normalized.contains("pilot") || normalized.contains("flyingj") { return .pilot }
        if normalized.contains("circlek") { return .circleK }
        if normalized.contains("racetrac") { return .raceTrac }
        if normalized.contains("murphy") { return .murphyUSA }
        if normalized.contains("7eleven") { return .sevenEleven }
        if normalized.contains("texaco") { return .texaco }
        if normalized.contains("phillips66") { return .phillips66 }
        if normalized.contains("conoco") { return .conoco }
        if normalized.contains("marathon") { return .marathon }
        if normalized == "bp" || normalized.contains("bpgas") { return .bp }
        if normalized.contains("sunoco") { return .sunoco }
        if normalized.contains("speedway") { return .speedway }
        if normalized.contains("caseys") { return .caseys }
        if normalized.contains("wawa") { return .wawa }
        if normalized.contains("sheetz") { return .sheetz }
        if normalized.contains("kwiktrip") || normalized.contains("kwikstar") { return .kwikTrip }
        if normalized.contains("sinclair") { return .sinclair }
        if normalized.contains("citgo") { return .citgo }
        if normalized.contains("arco") { return .arco }
        if normalized.contains("maverik") { return .maverik }
        if normalized.contains("kumgo") || normalized.contains("kumandgo") { return .kumAndGo }
        return .unknown
    }
}

struct TexasBuceesSeed {
    let store: String
    let address: String
}

extension Restroom {
    var locationBrand: LocationBrand {
        LocationBrand.matching(name + " " + category)
    }

    var freewayAdjacent: Bool {
        let text = (name + " " + address).lowercased()
        let corridorTerms = ["interstate", "i-", "ih-", "ih ", "freeway", " fwy", "highway", " hwy", "us-", "loop", "state highway", "expressway", "turnpike"]
        return corridorTerms.contains { text.contains($0) }
    }
}

@MainActor
final class NearbyBrandSearch: ObservableObject {
    @Published private(set) var restrooms: [Restroom] = PrototypeData.restrooms
    @Published private(set) var isSearching = false
    @Published private(set) var loadedTexasBucees = 0

    private var lastSearchCenter: CLLocation?
    private var hasCompletedNearbySearch = false
    private var hasLoadedTexasBucees = false
    private var activeSearchID = UUID()

    private let searchableBrands: [LocationBrand] = [
        .starbucks, .shell, .exxon, .chevron, .valero, .quikTrip, .loves,
        .pilot, .circleK, .raceTrac, .murphyUSA, .sevenEleven, .texaco,
        .phillips66, .conoco, .marathon, .bp, .sunoco, .speedway, .caseys,
        .wawa, .sheetz, .kwikTrip, .sinclair, .citgo, .arco, .maverik, .kumAndGo
    ]

    func search(near location: CLLocation?) async {
        let center = location ?? CLLocation(latitude: 32.9662, longitude: -96.8897)
        if let lastSearchCenter,
           hasCompletedNearbySearch,
           center.distance(from: lastSearchCenter) < 4_000 {
            return
        }

        lastSearchCenter = center
        let searchID = UUID()
        activeSearchID = searchID
        isSearching = true
        defer {
            if activeSearchID == searchID { isSearching = false }
        }

        var discovered: [Restroom] = []
        for brand in searchableBrands {
            discovered.append(contentsOf: await search(brand: brand, near: center))
        }
        for query in ["gas station", "travel center", "coffee shop", "public restroom"] {
            discovered.append(contentsOf: await search(query: query, near: center))
        }

        if !hasLoadedTexasBucees {
            let texas = await geocodeTexasBucees()
            discovered.append(contentsOf: texas)
            hasLoadedTexasBucees = true
        }

        guard activeSearchID == searchID else { return }
        let combined = PrototypeData.restrooms + discovered
        let unique = Dictionary(grouping: combined) {
            "\($0.name.lowercased())|\(String(format: "%.4f", $0.latitude))|\(String(format: "%.4f", $0.longitude))"
        }
        restrooms = unique.values.compactMap(\.first).sorted {
            $0.location.distance(from: center) < $1.location.distance(from: center)
        }
        hasCompletedNearbySearch = true
    }

    private func search(query: String, near center: CLLocation) async -> [Restroom] {
        var request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query
        request.resultTypes = .pointOfInterest
        request.region = MKCoordinateRegion(
            center: center.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.45, longitudeDelta: 0.45)
        )

        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }
        return response.mapItems.compactMap { item in
            makeRestroom(from: item, brand: LocationBrand.matching(item.name ?? ""))
        }
    }

    private func search(brand: LocationBrand, near center: CLLocation) async -> [Restroom] {
        var request = MKLocalSearch.Request()
        request.naturalLanguageQuery = brand.query
        request.resultTypes = .pointOfInterest
        request.region = MKCoordinateRegion(
            center: center.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.45, longitudeDelta: 0.45)
        )

        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }
        return response.mapItems.compactMap { makeRestroom(from: $0, brand: brand) }
    }

    private func makeRestroom(from mapItem: MKMapItem, brand: LocationBrand) -> Restroom? {
        guard let name = mapItem.name else { return nil }
        let coordinate = mapItem.placemark.coordinate
        guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
        let address = mapItem.placemark.title ?? "Address available in Maps"
        let isFreeway = (name + " " + address).lowercased()
        let corridor = ["interstate", "i-", "ih-", "freeway", " fwy", "highway", " hwy", "us-", "loop", "expressway"].contains { isFreeway.contains($0) }

        return Restroom(
            name: name,
            category: corridor ? "Gas station • freeway corridor" : (brand == .starbucks ? "Coffee shop" : "Gas station"),
            address: address,
            distance: "Nearby",
            walkMinutes: 1,
            score: brand == .bucees ? 4.9 : 4.2,
            access: .customers,
            verified: "Apple Maps location",
            details: brand == .starbucks
                ? "Customer restroom availability may vary. Check in here to test the Starbucks offer."
                : "A branded fuel stop near your route. Check in here to test the (brand.displayName) offer.",
            cleanliness: brand == .bucees ? 5 : 4,
            privacy: 4,
            supplies: brand == .bucees ? 5 : 4,
            accessible: true,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            featured: brand == .bucees || corridor
        )
    }

    private func geocodeTexasBucees() async -> [Restroom] {
        var results: [Restroom] = []
        let geocoder = CLGeocoder()

        for seed in Self.texasBucees {
            do {
                let placemarks = try await geocoder.geocodeAddressString(seed.address)
                guard let coordinate = placemarks.first?.location?.coordinate else { continue }
                results.append(
                    Restroom(
                        name: seed.store,
                        category: "Buc-ee's • Texas travel center",
                        address: seed.address,
                        distance: "Texas",
                        walkMinutes: 1,
                        score: 4.9,
                        access: .customers,
                        verified: "Official Buc-ee's directory",
                        details: "24-hour travel center with famously clean restrooms. Check in to unlock the Buc-ee's product offer.",
                        cleanliness: 5,
                        privacy: 5,
                        supplies: 5,
                        accessible: true,
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude,
                        featured: true
                    )
                )
                loadedTexasBucees += 1
            } catch {
                continue
            }
        }
        return results
    }

    private static let texasBucees: [TexasBuceesSeed] = [
        .init(store: "Buc-ee's Alvin", address: "780 Hwy-35 N Byp, Alvin, TX 77511"),
        .init(store: "Buc-ee's Amarillo", address: "9900 East Interstate 40, Amarillo, TX 79118"),
        .init(store: "Buc-ee's Angleton East", address: "2299 E Mulberry St, Angleton, TX 77515"),
        .init(store: "Buc-ee's Angleton Loop", address: "931 Loop 274, Angleton, TX 77515"),
        .init(store: "Buc-ee's Angleton West", address: "2304 W Mulberry St, Angleton, TX 77515"),
        .init(store: "Buc-ee's Bastrop", address: "1700 Highway 71 East, Bastrop, TX 78602"),
        .init(store: "Buc-ee's Baytown", address: "4080 East Freeway, Baytown, TX 77521"),
        .init(store: "Buc-ee's Brazoria", address: "801 N Brooks, Brazoria, TX 77422"),
        .init(store: "Buc-ee's Cypress", address: "27106 US-290, Cypress, TX 77433"),
        .init(store: "Buc-ee's Denton", address: "2800 S Interstate 35 E, Denton, TX 76210"),
        .init(store: "Buc-ee's Eagle Lake", address: "505 E Main St, Eagle Lake, TX 77434"),
        .init(store: "Buc-ee's Ennis", address: "1402 South IH-45, Ennis, TX 75119"),
        .init(store: "Buc-ee's Fort Worth", address: "15901 N Freeway, Fort Worth, TX 76177"),
        .init(store: "Buc-ee's Freeport East", address: "4231 E Hwy 332, Freeport, TX 77541"),
        .init(store: "Buc-ee's Freeport North", address: "1002 N Brazosport Blvd, Freeport, TX 77541"),
        .init(store: "Buc-ee's Giddings", address: "2375 E Austin St, Giddings, TX 78942"),
        .init(store: "Buc-ee's Hillsboro", address: "165 State Highway 77, Hillsboro, TX 76645"),
        .init(store: "Buc-ee's Katy", address: "27700 Katy Fwy, Katy, TX 77494"),
        .init(store: "Buc-ee's Lake Jackson Oyster Creek", address: "899 Oyster Creek Drive, Lake Jackson, TX 77566"),
        .init(store: "Buc-ee's Lake Jackson Hwy 2004", address: "101 N Hwy 2004, Lake Jackson, TX 77566"),
        .init(store: "Buc-ee's Lake Jackson Hwy 332", address: "598 Hwy 332, Lake Jackson, TX 77566"),
        .init(store: "Buc-ee's League City", address: "1702 League City Pkwy, League City, TX 77573"),
        .init(store: "Buc-ee's Luling", address: "10070 West IH 10, Luling, TX 78648"),
        .init(store: "Buc-ee's Madisonville", address: "205 IH-45 South, Madisonville, TX 77864"),
        .init(store: "Buc-ee's Melissa", address: "1550 Central Texas Expressway, Melissa, TX 75454"),
        .init(store: "Buc-ee's New Braunfels", address: "2760 IH 35 North, New Braunfels, TX 78130"),
        .init(store: "Buc-ee's Pearland Main", address: "2541 S Main St, Pearland, TX 77584"),
        .init(store: "Buc-ee's Pearland Shadow Creek", address: "11151 Shadow Creek Pkwy, Pearland, TX 77584"),
        .init(store: "Buc-ee's Port Lavaca", address: "2318 W Main, Port Lavaca, TX 77979"),
        .init(store: "Buc-ee's Richmond", address: "1243 Crabb River Rd, Richmond, TX 77469"),
        .init(store: "Buc-ee's Royse City", address: "5005 E Interstate 30, Royse City, TX 75189"),
        .init(store: "Buc-ee's Temple", address: "4155 N General Bruce Dr, Temple, TX 76501"),
        .init(store: "Buc-ee's Terrell", address: "506 W IH 20, Terrell, TX 75160"),
        .init(store: "Buc-ee's Texas City", address: "6201 Gulf Fwy (IH 45), Texas City, TX 77591"),
        .init(store: "Buc-ee's Waller", address: "40900 US Hwy 290 Bypass, Waller, TX 77484"),
        .init(store: "Buc-ee's Wharton", address: "10484 US 59 Road, Wharton, TX 77488")
    ]
}

struct BrandMarker: View {
    let restroom: Restroom

    var body: some View {
        let brand = restroom.locationBrand
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(brand == .unknown ? (restroom.featured ? TKColor.goldGradient : TKColor.royalGradient) : brand.markerGradient)
                    .frame(width: 42, height: 42)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
                    .shadow(color: TKColor.navy.opacity(0.25), radius: 8, y: 5)
                if brand == .starbucks {
                    Image("StarbucksLogo")
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFit()
                        .padding(10)
                        .foregroundStyle(.white)
                } else if brand == .shell {
                    Image("ShellLogo")
                        .resizable()
                        .renderingMode(.template)
                        .scaledToFit()
                        .padding(10)
                        .foregroundStyle(.white)
                } else {
                    Text(brand.shortMark)
                        .font(.system(size: brand.shortMark.count > 1 ? 12 : 20, weight: .black, design: .rounded))
                        .foregroundStyle(brand == .unknown ? .white : TKColor.navy)
                        .minimumScaleFactor(0.55)
                }
            }
            Text(restroom.score.formatted(.number.precision(.fractionLength(1))))
                .font(.caption2.weight(.black))
                .foregroundStyle(TKColor.navy)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.white, in: Capsule())
                .shadow(color: .black.opacity(0.08), radius: 3, y: 2)
        }
        .accessibilityLabel("\(brand.displayName), \(restroom.name), \(restroom.score) crowns")
    }
}

private extension LocationBrand {
    var markerGradient: LinearGradient {
        switch self {
        case .bucees: return LinearGradient(colors: [Color(red: 0.92, green: 0.72, blue: 0.12), Color(red: 0.75, green: 0.12, blue: 0.08)], startPoint: .top, endPoint: .bottom)
        case .starbucks: return LinearGradient(colors: [Color(red: 0.01, green: 0.38, blue: 0.22), Color(red: 0.00, green: 0.22, blue: 0.12)], startPoint: .top, endPoint: .bottom)
        case .shell: return LinearGradient(colors: [Color(red: 0.95, green: 0.12, blue: 0.05), Color(red: 0.95, green: 0.72, blue: 0.02)], startPoint: .top, endPoint: .bottom)
        case .exxon: return LinearGradient(colors: [Color.blue, Color.red], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .chevron: return LinearGradient(colors: [Color.red, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .valero: return LinearGradient(colors: [Color.blue, Color(red: 0.0, green: 0.35, blue: 0.80)], startPoint: .top, endPoint: .bottom)
        case .quikTrip: return LinearGradient(colors: [Color.red, Color.orange], startPoint: .top, endPoint: .bottom)
        case .loves: return LinearGradient(colors: [Color.red, Color(red: 0.98, green: 0.68, blue: 0.04)], startPoint: .top, endPoint: .bottom)
        case .pilot: return LinearGradient(colors: [Color.red, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .circleK: return LinearGradient(colors: [Color.red, Color.orange], startPoint: .top, endPoint: .bottom)
        case .raceTrac: return LinearGradient(colors: [Color.purple, Color.red], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .murphyUSA: return LinearGradient(colors: [Color.blue, Color.green], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sevenEleven: return LinearGradient(colors: [Color.green, Color.orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .texaco: return LinearGradient(colors: [Color.red, Color.gray], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .phillips66: return LinearGradient(colors: [Color.red, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .conoco: return LinearGradient(colors: [Color.red, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .marathon: return LinearGradient(colors: [Color.red, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .bp: return LinearGradient(colors: [Color.green, Color.yellow], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .sunoco: return LinearGradient(colors: [Color.yellow, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .speedway: return LinearGradient(colors: [Color.red, Color.black], startPoint: .top, endPoint: .bottom)
        case .caseys: return LinearGradient(colors: [Color.red, Color.orange], startPoint: .top, endPoint: .bottom)
        case .wawa: return LinearGradient(colors: [Color.red, Color.yellow], startPoint: .top, endPoint: .bottom)
        case .sheetz: return LinearGradient(colors: [Color.red, Color.black], startPoint: .top, endPoint: .bottom)
        case .kwikTrip: return LinearGradient(colors: [Color.red, Color.white], startPoint: .top, endPoint: .bottom)
        case .sinclair: return LinearGradient(colors: [Color.green, Color(red: 0.0, green: 0.25, blue: 0.1)], startPoint: .top, endPoint: .bottom)
        case .citgo: return LinearGradient(colors: [Color.red, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .arco: return LinearGradient(colors: [Color.blue, Color.red], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .maverik: return LinearGradient(colors: [Color.orange, Color.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .kumAndGo: return LinearGradient(colors: [Color.red, Color.white], startPoint: .top, endPoint: .bottom)
        case .unknown: return TKColor.royalGradient
        }
    }
}
