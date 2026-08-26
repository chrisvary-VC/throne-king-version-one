import SwiftUI
import AuthenticationServices
import CoreLocation
import Combine

struct VisitRating: Codable {
    let cleanliness: Int
    let privacy: Int
    let supplies: Int
    let experience: Int

    var average: Double {
        Double(cleanliness + privacy + supplies + experience) / 4
    }
}

struct VisitRecord: Identifiable, Codable {
    let id: UUID
    let placeName: String
    let address: String
    let kind: String
    let date: Date
    let latitude: Double?
    let longitude: Double?
    let rating: VisitRating?
    let poopQuality: Int?
    let comments: String?

    init(
        placeName: String,
        address: String,
        kind: String,
        date: Date = .now,
        latitude: Double? = nil,
        longitude: Double? = nil,
        rating: VisitRating? = nil,
        poopQuality: Int? = nil,
        comments: String? = nil
    ) {
        id = UUID()
        self.placeName = placeName
        self.address = address
        self.kind = kind
        self.date = date
        self.latitude = latitude
        self.longitude = longitude
        self.rating = rating
        self.poopQuality = poopQuality
        self.comments = comments
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else { return nil }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct EarnedOffer: Identifiable, Codable {
    let id: UUID
    let merchant: String
    let title: String
    let detail: String
    let symbol: String
    let expiresAt: Date
    let productChoices: [String]
    let upcCodes: [String: String]
    let redemptionInstructions: String

    init(
        merchant: String,
        title: String,
        detail: String,
        symbol: String,
        expiresAt: Date,
        productChoices: [String] = [],
        upcCodes: [String: String] = [:],
        redemptionInstructions: String = "Show this offer at checkout."
    ) {
        id = UUID()
        self.merchant = merchant
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.expiresAt = expiresAt
        self.productChoices = productChoices
        self.upcCodes = upcCodes
        self.redemptionInstructions = redemptionInstructions
    }

    private enum CodingKeys: String, CodingKey {
        case id, merchant, title, detail, symbol, expiresAt, productChoices, upcCodes, redemptionInstructions
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        merchant = try values.decode(String.self, forKey: .merchant)
        title = try values.decode(String.self, forKey: .title)
        detail = try values.decode(String.self, forKey: .detail)
        symbol = try values.decode(String.self, forKey: .symbol)
        expiresAt = try values.decode(Date.self, forKey: .expiresAt)
        productChoices = try values.decodeIfPresent([String].self, forKey: .productChoices) ?? []
        upcCodes = try values.decodeIfPresent([String: String].self, forKey: .upcCodes) ?? [:]
        redemptionInstructions = try values.decodeIfPresent(String.self, forKey: .redemptionInstructions) ?? "Show this offer at checkout."
    }

    var timeRemaining: String {
        let seconds = max(0, Int(expiresAt.timeIntervalSinceNow))
        if seconds < 3_600 { return "\(max(1, seconds / 60))m left" }
        return "\(seconds / 3_600)h \((seconds % 3_600) / 60)m left"
    }

    func upc(for product: String) -> String? {
        upcCodes[product]
    }
}

struct RoyalBadge: Identifiable {
    let id: String
    let symbol: String
    let title: String
}

@MainActor
final class SessionStore: ObservableObject {
    @Published var hasIdentity = false
    @Published var hasProfile = false
    @Published var displayName = ""
    @Published var username = ""
    @Published var visits: [VisitRecord] = []
    @Published var offers: [EarnedOffer] = []

    private let defaults = UserDefaults.standard
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        username = defaults.string(forKey: "royalUsername") ?? ""
        displayName = defaults.string(forKey: "displayName") ?? ""
        hasProfile = !username.isEmpty
        hasIdentity = hasProfile

        if let data = defaults.data(forKey: "visitRecords"),
           let decoded = try? decoder.decode([VisitRecord].self, from: data) {
            visits = decoded
        }
        if let data = defaults.data(forKey: "earnedOffers"),
           let decoded = try? decoder.decode([EarnedOffer].self, from: data) {
            offers = decoded
        }
    }

    func handleAppleAuthorization(_ result: Result<ASAuthorization, Error>) {
        guard case .success(let authorization) = result,
              let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
            return
        }
        let components = credential.fullName
        let name = [components?.givenName, components?.familyName]
            .compactMap { $0 }
            .joined(separator: " ")
        displayName = name.isEmpty ? "Royal Traveler" : name
        hasIdentity = true
    }

    func continueAsGuest() {
        displayName = "Royal Traveler"
        hasIdentity = true
    }

    func completeProfile(with proposedName: String) {
        let cleaned = proposedName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .filter { $0.isLetter || $0.isNumber || $0 == "_" }
        guard cleaned.count >= 3 else { return }
        username = String(cleaned.prefix(24))
        hasProfile = true
        defaults.set(username, forKey: "royalUsername")
        defaults.set(displayName, forKey: "displayName")
    }

    func generatedUsername() -> String {
        let first = displayName.split(separator: " ").first.map(String.init) ?? "Royal"
        let stem = first == "Royal" ? "" : first
        let titles = ["Sir", "Duke", "Baron", "Captain", "Count", "Royal"]
        let nouns = ["FlushALot", "PorcelainPro", "ThroneRanger", "RestroomRoyal", "LooLegend", "BidetBoss"]
        return "\([stem, titles.randomElement()!].filter { !$0.isEmpty }.joined())\(nouns.randomElement()!)"
    }

    func recordVisit(to restroom: Restroom, kind: String, rating: VisitRating? = nil) -> EarnedOffer? {
        visits.insert(
            VisitRecord(
                placeName: restroom.name,
                address: restroom.address,
                kind: kind,
                latitude: restroom.latitude,
                longitude: restroom.longitude,
                rating: rating
            ),
            at: 0
        )
        persist()

        switch restroom.locationBrand {
        case .bucees:
            return EarnedOffer(
                merchant: restroom.name,
                title: "Choose a Buc-ee's reward",
                detail: "Pick one eligible product and show its UPC-style code at the counter.",
                symbol: "takeoutbag.and.cup.and.straw.fill",
                expiresAt: .now.addingTimeInterval(2 * 3_600),
                productChoices: ["Beaver Nuggets", "Beef Jerky", "Buc-ee's Fudge"],
                upcCodes: [
                    "Beaver Nuggets": uniqueOfferCode(prefix: "BUC-0010"),
                    "Beef Jerky": uniqueOfferCode(prefix: "BUC-0027"),
                    "Buc-ee's Fudge": uniqueOfferCode(prefix: "BUC-0042")
                ],
                redemptionInstructions: "Present this ThroneKing code to a participating Buc-ee's cashier. Prototype code only."
            )
        case .starbucks:
            return EarnedOffer(
                merchant: restroom.name,
                title: "Free size upgrade",
                detail: "Upgrade one handcrafted beverage by one size.",
                symbol: "cup.and.saucer.fill",
                expiresAt: .now.addingTimeInterval(90 * 60),
                productChoices: ["Any handcrafted beverage"],
                upcCodes: ["Any handcrafted beverage": uniqueOfferCode(prefix: "SBUX-0101")],
                redemptionInstructions: "Present this ThroneKing code to a participating Starbucks cashier. Prototype code only."
            )
        case .shell, .exxon, .chevron, .valero, .quikTrip, .loves, .pilot, .circleK, .raceTrac, .murphyUSA, .sevenEleven, .texaco, .phillips66, .conoco, .marathon:
            let brand = restroom.locationBrand.displayName
            return EarnedOffer(
                merchant: restroom.name,
                title: "(brand) road-trip reward",
                detail: "Save on a fountain drink or packaged snack after checking in.",
                symbol: "takeoutbag.and.cup.and.straw.fill",
                expiresAt: .now.addingTimeInterval(2 * 3_600),
                productChoices: ["Fountain drink", "Packaged snack"],
                upcCodes: [
                    "Fountain drink": uniqueOfferCode(prefix: "\(brand.uppercased().filter { $0.isLetter })-DRINK"),
                    "Packaged snack": uniqueOfferCode(prefix: "\(brand.uppercased().filter { $0.isLetter })-SNACK")
                ],
                redemptionInstructions: "Present this ThroneKing code at a participating (brand) checkout. Prototype code only."
            )
        case .unknown:
            return nil
        }
    }

    func recordCurrentLocation(
        location: CLLocation,
        placeName: String,
        address: String,
        kind: String,
        rating: VisitRating? = nil,
        poopQuality: Int? = nil,
        comments: String? = nil
    ) {
        visits.insert(
            VisitRecord(
                placeName: placeName,
                address: address,
                kind: kind,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                rating: rating,
                poopQuality: poopQuality,
                comments: comments
            ),
            at: 0
        )
        persist()
    }

    func saveOffer(_ offer: EarnedOffer) {
        guard !offers.contains(where: { $0.id == offer.id }) else { return }
        offers.insert(offer, at: 0)
        persist()
    }

    private func uniqueOfferCode(prefix: String) -> String {
        let userStem = String(username.uppercased().filter { $0.isLetter || $0.isNumber }.prefix(6))
        return "TK-\(prefix)-\(userStem)-\(UUID().uuidString.prefix(6))"
    }

    var badges: [RoyalBadge] {
        var result = [RoyalBadge(id: "first", symbol: "crown.fill", title: "First Flush")]
        if visits.count >= 3 {
            result.append(RoyalBadge(id: "wanderer", symbol: "map.fill", title: "Throne Scout"))
        }
        if Set(visits.map(\.placeName)).count >= 2 {
            result.append(RoyalBadge(id: "variety", symbol: "sparkles", title: "Royal Variety"))
        }
        if visits.contains(where: { $0.placeName.lowercased().contains("buc-ee") }) {
            result.append(RoyalBadge(id: "beaver", symbol: "star.fill", title: "Beaver Believer"))
        }
        return result
    }

    private func persist() {
        if let data = try? encoder.encode(visits) {
            defaults.set(data, forKey: "visitRecords")
        }
        if let data = try? encoder.encode(offers) {
            defaults.set(data, forKey: "earnedOffers")
        }
    }
}

struct AppEntryView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var showingSplash = true

    var body: some View {
        Group {
            if showingSplash {
                SplashView()
                    .transition(.opacity)
            } else if !session.hasIdentity {
                SignInView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else if !session.hasProfile {
                UsernameSetupView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                ContentView()
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.35), value: showingSplash)
        .animation(.easeInOut(duration: 0.35), value: session.hasIdentity)
        .animation(.easeInOut(duration: 0.35), value: session.hasProfile)
        .task {
            try? await Task.sleep(for: .seconds(1.5))
            showingSplash = false
        }
    }
}

private struct SplashView: View {
    @State private var glow = false

    var body: some View {
        ZStack {
            TKColor.royalGradient.ignoresSafeArea()
            Circle()
                .fill(TKColor.gold.opacity(0.18))
                .frame(width: 310, height: 310)
                .blur(radius: 42)
                .scaleEffect(glow ? 1.08 : 0.82)

            VStack(spacing: 20) {
                OfficialBrandMark(size: 150)
                Text("THRONEKING")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(.white)
                Text("Royal relief. Zero shame.")
                    .font(.headline)
                    .foregroundStyle(TKColor.paleGold)
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                glow = true
            }
        }
    }
}

private struct SignInView: View {
    @EnvironmentObject private var session: SessionStore

    var body: some View {
        ZStack {
            TKColor.royalGradient.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    Spacer(minLength: 54)
                    OfficialBrandMark(size: 112)
                    VStack(spacing: 9) {
                        Text("Claim your throne.")
                            .font(.largeTitle.weight(.black))
                            .foregroundStyle(.white)
                        Text("Sign in to map every throne, rate the experience and build your royal history.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.76))
                    }

                    VStack(spacing: 12) {
                        SignInWithAppleButton(.continue) { request in
                            request.requestedScopes = [.fullName, .email]
                        } onCompletion: { result in
                            session.handleAppleAuthorization(result)
                        }
                        .signInWithAppleButtonStyle(.white)
                        .frame(height: 54)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                        Button("Try the prototype as a guest") {
                            session.continueAsGuest()
                        }
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.top, 4)
                    }
                    .padding(20)
                    .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 24))
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 24)
            }
        }
        .fontDesign(.rounded)
    }
}

private struct UsernameSetupView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var proposedName = ""

    var body: some View {
        ZStack {
            TKColor.warmWhite.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    OfficialBrandMark(size: 100)
                    VStack(spacing: 8) {
                        Text("Choose your royal name")
                            .font(.title.weight(.black))
                        Text("Make your own, or let the court jester do the honors.")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    TextField("Your royal name", text: $proposedName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .font(.title3.weight(.bold))
                        .padding(16)
                        .background(.white, in: RoundedRectangle(cornerRadius: 18))
                        .overlay {
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(TKColor.royalBlue.opacity(0.22))
                        }

                    Button {
                        proposedName = session.generatedUsername()
                    } label: {
                        Label("Surprise me", systemImage: "wand.and.stars")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RoyalButtonStyle())

                    if !proposedName.isEmpty {
                        Text("@\(proposedName)")
                            .font(.title2.weight(.black))
                            .foregroundStyle(TKColor.royalBlue)
                            .padding()
                    }

                    Button("Enter the kingdom") {
                        session.completeProfile(with: proposedName)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(TKColor.deepBlue)
                    .controlSize(.large)
                    .disabled(proposedName.filter { $0.isLetter || $0.isNumber }.count < 3)
                }
                .padding(28)
            }
        }
        .fontDesign(.rounded)
        .onAppear {
            proposedName = session.generatedUsername()
        }
    }
}

struct CheckInView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var session: SessionStore
    let restroom: Restroom
    let userLocation: CLLocation?
    let completion: (EarnedOffer?) -> Void
    @State private var selection = "Poop"
    @State private var recorded = false
    @State private var cleanliness = 3
    @State private var supply = 3
    @State private var experience = 3
    @State private var quality = 3

    private var isNearby: Bool {
        #if DEBUG
        return true
        #else
        return (restroom.distanceInMiles(from: userLocation) ?? .infinity) <= 0.25
        #endif
    }

    var body: some View {
        VStack(spacing: 20) {
            CrownMark(size: 62)
            VStack(spacing: 5) {
                Text("Check in to \(restroom.name)")
                    .font(.title2.weight(.black))
                    .multilineTextAlignment(.center)
                Text(isNearby ? "You're close enough to claim this throne." : "Move within a quarter mile to check in.")
                    .foregroundStyle(isNearby ? TKColor.success : .secondary)
                    .multilineTextAlignment(.center)
            }

            Picker("Visit", selection: $selection) {
                Text("Pee").tag("Pee")
                Text("Poop").tag("Poop")
                Text("Hovered").tag("Hovered")
            }
            .pickerStyle(.segmented)

            RoyalCard {
                VStack(spacing: 11) {
                    Text("Rate this throne")
                        .font(.headline.weight(.black))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    RatingInput(title: "Cleanliness", value: $cleanliness)
                    RatingInput(title: "Supply", value: $supply)
                    RatingInput(title: "Experience", value: $experience)
                    RatingInput(title: "Quality", value: $quality)
                }
            }

            Button {
                let offer = session.recordVisit(
                    to: restroom,
                    kind: selection,
                    rating: VisitRating(
                        cleanliness: cleanliness,
                        privacy: quality,
                        supplies: supply,
                        experience: experience
                    )
                )
                recorded = true
                completion(offer)
                dismiss()
            } label: {
                Label(recorded ? "Checked in" : "Check in & log visit", systemImage: "mappin.and.ellipse")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(RoyalButtonStyle())
            .disabled(!isNearby || recorded)

            Text("Offers unlock only after a successful check-in.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(22)
        .royalScreen()
    }
}

struct EarnedOfferView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var session: SessionStore
    let offer: EarnedOffer
    @State private var saved = false
    @State private var selectedProduct = ""

    private var chosenProduct: String {
        selectedProduct.isEmpty ? (offer.productChoices.first ?? "") : selectedProduct
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: offer.symbol)
                    .font(.system(size: 42))
                    .foregroundStyle(TKColor.navy)
                    .frame(width: 86, height: 86)
                    .background(TKColor.goldGradient, in: Circle())

                VStack(spacing: 6) {
                    Text("A royal offer appears!")
                        .font(.caption.weight(.black))
                        .foregroundStyle(TKColor.gold)
                    Text(offer.title)
                        .font(.title2.weight(.black))
                        .multilineTextAlignment(.center)
                    Text(offer.detail)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                if offer.productChoices.count > 1 {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Choose your product")
                            .font(.subheadline.weight(.black))
                        Picker("Product", selection: $selectedProduct) {
                            ForEach(offer.productChoices, id: \.self) { product in
                                Text(product).tag(product)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 14)
                        .background(TKColor.royalBlue.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                    }
                }

                if let code = offer.upc(for: chosenProduct) {
                    VStack(spacing: 5) {
                        Text("UNIQUE REDEEM CODE")
                            .font(.caption2.weight(.black))
                            .foregroundStyle(.secondary)
                        Text(code)
                            .font(.system(.title3, design: .monospaced).weight(.black))
                            .foregroundStyle(TKColor.deepBlue)
                            .padding(.horizontal, 15)
                            .padding(.vertical, 10)
                            .background(.white, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(TKColor.gold, lineWidth: 2))
                        QRCodeView(value: code)
                            .frame(width: 116, height: 116)
                        Text(offer.redemptionInstructions)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                        Text("Prototype safeguard: server-side single-use validation will be required before partner launch.")
                            .font(.caption2)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(TKColor.warning)
                    }
                }

                Label(offer.timeRemaining, systemImage: "timer")
                    .font(.headline)
                    .foregroundStyle(TKColor.warning)

                Button {
                    session.saveOffer(offer)
                    saved = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { dismiss() }
                } label: {
                    Label(saved ? "Saved to profile" : "Save royal offer", systemImage: saved ? "checkmark" : "ticket.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoyalButtonStyle())
                .disabled(saved)

                Button("Not now") { dismiss() }
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(24)
        }
        .royalScreen()
    }
}
