import SwiftUI
import MapKit

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var selectedRestroom: Restroom?
    @State private var showingFastLog = false
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        TabView(selection: $selectedTab) {
            MapHomeView(
                selectedRestroom: $selectedRestroom,
                showingFastLog: $showingFastLog,
                locationManager: locationManager
            )
            .tabItem { Label("Map", systemImage: "map.fill") }
            .tag(0)

            ActivityView()
                .tabItem { Label("Activity", systemImage: "bolt.fill") }
                .tag(1)

            LeaderboardView()
                .tabItem { Label("Leaders", systemImage: "trophy.fill") }
                .tag(2)

            OffersView()
                .tabItem { Label("Offers", systemImage: "ticket.fill") }
                .tag(3)

            ProfileView()
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
                .tag(4)
        }
        .tint(TKColor.deepBlue)
        .sheet(item: $selectedRestroom) { restroom in
            RestroomDetailView(
                restroom: restroom,
                userLocation: locationManager.location
            ) {
                selectedRestroom = nil
                showingFastLog = true
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingFastLog) {
            FastLogView()
                .presentationDetents([.height(470)])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct MapHomeView: View {
    @Binding var selectedRestroom: Restroom?
    @Binding var showingFastLog: Bool
    @ObservedObject var locationManager: LocationManager
    @State private var showingFilters = false
    @State private var showingList = false
    @State private var hasCenteredOnUser = false
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 32.9662, longitude: -96.8897),
            span: MKCoordinateSpan(latitudeDelta: 0.055, longitudeDelta: 0.055)
        )
    )

    var body: some View {
        ZStack(alignment: .top) {
            Map(position: $cameraPosition) {
                UserAnnotation()
                ForEach(PrototypeData.restrooms) { restroom in
                    Annotation(restroom.name, coordinate: restroom.coordinate) {
                        Button {
                            selectedRestroom = restroom
                        } label: {
                            MapPin(restroom: restroom)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            "\(restroom.name), \(restroom.score) crown score, " +
                            restroom.distanceDescription(from: locationManager.location)
                        )
                    }
                }
            }
            .mapStyle(.standard(elevation: .realistic, emphasis: .muted))
            .mapControls {
                MapCompass()
                MapScaleView()
            }
            .ignoresSafeArea(edges: .top)

            VStack(spacing: 12) {
                BrandHeader()

                HStack(spacing: 10) {
                    Label("Search thrones nearby", systemImage: "magnifyingglass")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 15)
                        .frame(height: 48)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))

                    Button {
                        showingFilters.toggle()
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease")
                            .font(.headline)
                            .frame(width: 48, height: 48)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                    .popover(isPresented: $showingFilters) {
                        FilterPreview()
                        .presentationCompactAdaptation(.popover)
                    }
                }
                .padding(.horizontal, 16)

                if locationManager.authorizationStatus == .denied ||
                    locationManager.authorizationStatus == .restricted {
                    LocationStatusBanner()
                        .padding(.horizontal, 16)
                }
            }

            VStack {
                Spacer()

                HStack(spacing: 10) {
                    Button {
                        locationManager.refreshLocation()
                        centerOnUser()
                    } label: {
                        Image(systemName: "location.fill")
                            .font(.headline)
                            .foregroundStyle(TKColor.royalBlue)
                            .frame(width: 46, height: 46)
                            .background(.white, in: Circle())
                            .shadow(color: TKColor.navy.opacity(0.15), radius: 10, y: 4)
                    }
                    .accessibilityLabel("Center map on my location")

                    Button {
                        showingList = true
                    } label: {
                        Label("List", systemImage: "list.bullet")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(TKColor.navy)
                            .padding(.horizontal, 15)
                            .frame(height: 46)
                            .background(.white, in: Capsule())
                            .shadow(color: TKColor.navy.opacity(0.15), radius: 10, y: 4)
                    }

                    Spacer()

                    Button {
                        selectedRestroom = PrototypeData.nearestRestroom(
                            to: locationManager.location
                        )
                    } label: {
                        Label("Nearest Throne", systemImage: "figure.walk")
                    }
                    .buttonStyle(RoyalButtonStyle())
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .fontDesign(.rounded)
        .sheet(isPresented: $showingList) {
            NearbyListView(
                selectedRestroom: $selectedRestroom,
                userLocation: locationManager.location
            )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .task {
            locationManager.requestLocationAccess()
        }
        .onReceive(locationManager.$location) { location in
            guard location != nil, !hasCenteredOnUser else { return }
            centerOnUser()
        }
    }

    private func centerOnUser() {
        guard let coordinate = locationManager.location?.coordinate else { return }
        hasCenteredOnUser = true
        withAnimation(.easeInOut(duration: 0.45)) {
            cameraPosition = .region(
                MKCoordinateRegion(
                    center: coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
                )
            )
        }
    }
}

private struct BrandHeader: View {
    var body: some View {
        HStack(spacing: 10) {
            OfficialBrandMark(size: 48)
            VStack(alignment: .leading, spacing: -2) {
                Text("THRONEKING")
                    .font(.system(size: 20, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text("A throne is nearby.")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.72))
            }
            Spacer()
            ZStack(alignment: .topTrailing) {
                Circle()
                    .fill(.white.opacity(0.14))
                    .frame(width: 42, height: 42)
                    .overlay {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(.white)
                    }
                Circle()
                    .fill(TKColor.warning)
                    .frame(width: 10, height: 10)
                    .overlay(Circle().stroke(.white, lineWidth: 2))
            }
        }
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .background(TKColor.royalGradient)
    }
}

private struct MapPin: View {
    let restroom: Restroom

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .fill(restroom.featured ? TKColor.goldGradient : TKColor.royalGradient)
                    .frame(width: 48, height: 48)
                    .overlay(Circle().stroke(.white, lineWidth: 3))
                    .shadow(color: TKColor.navy.opacity(0.25), radius: 8, y: 5)
                Image(systemName: restroom.access == .code ? "lock.fill" : "crown.fill")
                    .font(.system(size: 20, weight: .black))
                    .foregroundStyle(restroom.featured ? TKColor.navy : .white)
            }
            Text(restroom.score.formatted(.number.precision(.fractionLength(1))))
                .font(.caption2.weight(.black))
                .foregroundStyle(TKColor.navy)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.white, in: Capsule())
                .shadow(color: .black.opacity(0.08), radius: 3, y: 2)
        }
    }
}

private struct LocationStatusBanner: View {
    var body: some View {
        Label(
            "Location is off. Showing the Carrollton demo area.",
            systemImage: "location.slash.fill"
        )
        .font(.caption.weight(.bold))
        .foregroundStyle(TKColor.navy)
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct FilterPreview: View {
    @State private var openNow = true
    @State private var publicOnly = false
    @State private var accessible = false
    @State private var highlyRated = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Royal filters")
                .font(.headline)
            Toggle("Open now", isOn: $openNow)
            Toggle("No purchase", isOn: $publicOnly)
            Toggle("Accessible", isOn: $accessible)
            Toggle("4.5+ crowns", isOn: $highlyRated)
        }
        .tint(TKColor.royalBlue)
        .padding(20)
        .frame(width: 270)
        .fontDesign(.rounded)
    }
}

private struct NearbyListView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedRestroom: Restroom?
    let userLocation: CLLocation?

    var body: some View {
        NavigationStack {
            List(sortedRestrooms) { restroom in
                Button {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                        selectedRestroom = restroom
                    }
                } label: {
                    HStack(spacing: 13) {
                        CrownMark(size: 42)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(restroom.name)
                                .font(.headline)
                                .foregroundStyle(TKColor.navy)
                            Text(
                                "\(restroom.distanceDescription(from: userLocation)) • " +
                                "\(restroom.walkMinutes(from: userLocation)) min walk • " +
                                restroom.access.rawValue
                            )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        CrownRating(score: restroom.score, compact: true)
                    }
                    .padding(.vertical, 5)
                }
            }
            .navigationTitle("Nearby Thrones")
        }
    }

    private var sortedRestrooms: [Restroom] {
        PrototypeData.restrooms.sorted {
            ($0.distanceInMiles(from: userLocation) ?? .greatestFiniteMagnitude) <
            ($1.distanceInMiles(from: userLocation) ?? .greatestFiniteMagnitude)
        }
    }
}

private struct RestroomDetailView: View {
    let restroom: Restroom
    let userLocation: CLLocation?
    let logAction: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top, spacing: 14) {
                    CrownMark(size: 58)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(restroom.name)
                            .font(.title2.weight(.black))
                        Text(
                            "\(restroom.category) • " +
                            restroom.distanceDescription(from: userLocation)
                        )
                            .foregroundStyle(.secondary)
                        Text(restroom.address)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    CrownRating(score: restroom.score)
                }

                Label(restroom.verified, systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(TKColor.success)

                Text(restroom.details)
                    .font(.body)

                HStack(spacing: 8) {
                    InfoPill(icon: "figure.roll", text: restroom.accessible ? "Accessible" : "Not confirmed")
                    InfoPill(icon: restroom.access == .publicAccess ? "door.left.hand.open" : "lock.fill", text: restroom.access.rawValue)
                }

                RoyalCard {
                    VStack(spacing: 13) {
                        ScoreRow(title: "Cleanliness", score: restroom.cleanliness)
                        ScoreRow(title: "Privacy", score: restroom.privacy)
                        ScoreRow(title: "Supplies", score: restroom.supplies)
                    }
                }

                HStack(spacing: 10) {
                    Button(action: logAction) {
                        Label("Log visit", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(RoyalButtonStyle())

                    Button { } label: {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .frame(width: 54, height: 54)
                            .background(TKColor.royalGradient, in: RoundedRectangle(cornerRadius: 18))
                    }
                }
            }
            .padding(20)
        }
        .royalScreen()
    }
}

private struct InfoPill: View {
    let icon: String
    let text: String

    var body: some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.bold))
            .padding(.horizontal, 11)
            .padding(.vertical, 8)
            .background(TKColor.royalBlue.opacity(0.09), in: Capsule())
    }
}

private struct ScoreRow: View {
    let title: String
    let score: Int

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer()
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { value in
                    Image(systemName: "crown.fill")
                        .font(.caption)
                        .foregroundStyle(value <= score ? TKColor.gold : Color.gray.opacity(0.2))
                }
            }
        }
    }
}

private struct FastLogView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection = "Poop"
    @State private var saved = false
    private let options = [
        ("Pee", "drop.fill"),
        ("Poop", "cloud.fill"),
        ("Both", "sparkles"),
        ("Inspect", "eye.fill")
    ]

    var body: some View {
        VStack(spacing: 22) {
            CrownMark(size: 62)
            VStack(spacing: 4) {
                Text(saved ? "Your reign continues." : "Document that sh*t.")
                    .font(.title2.weight(.black))
                Text(saved ? "+10 royal points earned" : "What kind of royal audience was it?")
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 9) {
                ForEach(options, id: \.0) { option in
                    Button {
                        selection = option.0
                    } label: {
                        VStack(spacing: 8) {
                            Image(systemName: option.1)
                                .font(.title2)
                            Text(option.0)
                                .font(.caption.weight(.bold))
                        }
                        .foregroundStyle(selection == option.0 ? .white : TKColor.navy)
                        .frame(maxWidth: .infinity)
                        .frame(height: 82)
                        .background(
                            selection == option.0 ? TKColor.deepBlue : Color.white,
                            in: RoundedRectangle(cornerRadius: 18)
                        )
                        .overlay {
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(TKColor.deepBlue.opacity(0.12))
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                withAnimation(.spring(response: 0.35)) {
                    saved = true
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    dismiss()
                }
            } label: {
                Label(saved ? "Recorded" : "Record visit", systemImage: saved ? "checkmark" : "crown.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(RoyalButtonStyle())
            .disabled(saved)

            Text("No judgment. Just stats.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(22)
        .royalScreen()
    }
}

private struct ActivityView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    RoyalCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("7 DAY REIGN")
                                    .font(.caption.weight(.black))
                                    .foregroundStyle(TKColor.gold)
                                Text("Keep the streak alive")
                                    .font(.title3.weight(.black))
                            }
                            Spacer()
                            Text("🔥")
                                .font(.system(size: 42))
                        }
                    }

                    ForEach(PrototypeData.activities) { item in
                        RoyalCard {
                            HStack(spacing: 14) {
                                Image(systemName: item.icon)
                                    .font(.title2)
                                    .foregroundStyle(TKColor.royalBlue)
                                    .frame(width: 48, height: 48)
                                    .background(TKColor.royalBlue.opacity(0.09), in: Circle())
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(item.title)
                                        .font(.headline)
                                    Text(item.detail)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(item.points)
                                    .font(.headline.weight(.black))
                                    .foregroundStyle(TKColor.gold)
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Royal Activity")
            .royalScreen()
        }
    }
}

private struct LeaderboardView: View {
    private let leaders = [
        ("1", "PorcelainPrince", "2,840", "crown.fill"),
        ("2", "ChrisTheConqueror", "2,675", "person.crop.circle.fill"),
        ("3", "SirFlushALot", "2,210", "crown"),
        ("4", "ThroneRanger", "1,985", "crown"),
        ("5", "RoyalRelief", "1,740", "crown")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    Picker("Range", selection: .constant("City")) {
                        Text("Friends").tag("Friends")
                        Text("City").tag("City")
                        Text("USA").tag("USA")
                    }
                    .pickerStyle(.segmented)
                    .padding(.bottom, 6)

                    HStack {
                        VStack(alignment: .leading) {
                            Text("CARROLLTON • THIS WEEK")
                                .font(.caption.weight(.black))
                                .foregroundStyle(.white.opacity(0.72))
                            Text("The Royal Court")
                                .font(.title2.weight(.black))
                                .foregroundStyle(.white)
                        }
                        Spacer()
                        CrownMark(size: 54)
                    }
                    .padding(20)
                    .background(TKColor.royalGradient, in: RoundedRectangle(cornerRadius: 24))

                    ForEach(leaders, id: \.0) { leader in
                        HStack(spacing: 13) {
                            Text(leader.0)
                                .font(.headline.weight(.black))
                                .frame(width: 26)
                                .foregroundStyle(leader.0 == "1" ? TKColor.gold : TKColor.navy)
                            Image(systemName: leader.3)
                                .foregroundStyle(leader.0 == "2" ? TKColor.royalBlue : TKColor.gold)
                                .frame(width: 36, height: 36)
                                .background(TKColor.warmWhite, in: Circle())
                            Text(leader.1)
                                .font(.headline)
                            Spacer()
                            Text(leader.2)
                                .font(.subheadline.weight(.black))
                        }
                        .padding(15)
                        .background(leader.0 == "2" ? TKColor.royalBlue.opacity(0.08) : Color.white, in: RoundedRectangle(cornerRadius: 18))
                    }
                }
                .padding(16)
            }
            .navigationTitle("Leaderboard")
            .royalScreen()
        }
    }
}

private struct OffersView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    ForEach(PrototypeData.offers) { offer in
                        RoyalCard {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    Image(systemName: offer.symbol)
                                        .font(.title)
                                        .foregroundStyle(TKColor.royalBlue)
                                        .frame(width: 52, height: 52)
                                        .background(TKColor.royalBlue.opacity(0.09), in: Circle())
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(offer.merchant.uppercased())
                                            .font(.caption.weight(.black))
                                            .foregroundStyle(.secondary)
                                        Text(offer.title)
                                            .font(.title3.weight(.black))
                                    }
                                    Spacer()
                                }
                                HStack {
                                    Label(offer.expires, systemImage: "clock.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(TKColor.warning)
                                    Spacer()
                                    Button("Save offer") { }
                                        .buttonStyle(RoyalButtonStyle(compact: true))
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Royal Offers")
            .royalScreen()
        }
    }
}

private struct ProfileView: View {
    private let stats = [
        ("28", "Visits"),
        ("17", "Thrones"),
        ("7", "Day streak"),
        ("2,675", "Points")
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 9) {
                        ZStack(alignment: .bottomTrailing) {
                            Circle()
                                .fill(TKColor.royalGradient)
                                .frame(width: 92, height: 92)
                                .overlay {
                                    Text("CV")
                                        .font(.title.weight(.black))
                                        .foregroundStyle(.white)
                                }
                            CrownMark(size: 34)
                        }
                        Text("ChrisTheConqueror")
                            .font(.title2.weight(.black))
                        Text("PORCELAIN KNIGHT • LEVEL 4")
                            .font(.caption.weight(.black))
                            .foregroundStyle(TKColor.gold)
                    }

                    RoyalCard {
                        HStack {
                            ForEach(stats, id: \.1) { stat in
                                VStack(spacing: 4) {
                                    Text(stat.0)
                                        .font(.headline.weight(.black))
                                    Text(stat.1)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("BADGE CABINET")
                            .font(.caption.weight(.black))
                            .foregroundStyle(.secondary)
                        HStack {
                            Badge(symbol: "crown.fill", title: "First Flush")
                            Badge(symbol: "map.fill", title: "Explorer")
                            Badge(symbol: "flame.fill", title: "Hot Streak")
                            Badge(symbol: "star.fill", title: "Helpful")
                        }
                    }

                    RoyalCard {
                        VStack(spacing: 14) {
                            ProfileRow(icon: "lock.shield.fill", title: "Privacy & sharing")
                            Divider()
                            ProfileRow(icon: "gearshape.fill", title: "Royal settings")
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Your Reign")
            .royalScreen()
        }
    }
}

private struct Badge: View {
    let symbol: String
    let title: String

    var body: some View {
        VStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(TKColor.navy)
                .frame(width: 54, height: 54)
                .background(TKColor.goldGradient, in: Circle())
            Text(title)
                .font(.caption2.weight(.bold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ProfileRow: View {
    let icon: String
    let title: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundStyle(TKColor.royalBlue)
                .frame(width: 24)
            Text(title)
                .font(.subheadline.weight(.semibold))
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    ContentView()
}
