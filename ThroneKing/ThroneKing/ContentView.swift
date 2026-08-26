import SwiftUI
import MapKit
import Combine

struct ContentView: View {
    @EnvironmentObject private var session: SessionStore
    @State private var selectedTab = 0
    @State private var selectedRestroom: Restroom?
    @State private var showingFastLog = false
    @State private var checkInRestroom: Restroom?
    @State private var earnedOffer: EarnedOffer?
    @StateObject private var locationManager = LocationManager()

    var body: some View {
        TabView(selection: $selectedTab) {
            MapHomeView(
                selectedRestroom: $selectedRestroom,
                showingFastLog: $showingFastLog,
                locationManager: locationManager,
                session: session
            )
            .tabItem { Label("Map", systemImage: "map.fill") }
            .tag(0)

            ActivityView()
                .tabItem { Label("Activity", systemImage: "bolt.fill") }
                .tag(1)

            LeaderboardView()
                .tabItem { Label("Leaders", systemImage: "trophy.fill") }
                .tag(2)

            OffersView(session: session)
                .tabItem { Label("Offers", systemImage: "ticket.fill") }
                .tag(3)

            ProfileView(session: session)
                .tabItem { Label("Profile", systemImage: "person.crop.circle.fill") }
                .tag(4)
        }
        .tint(TKColor.deepBlue)
        .sheet(item: $selectedRestroom) { restroom in
            RestroomDetailView(
                restroom: restroom,
                userLocation: locationManager.location
            ) {
                checkInRestroom = restroom
                selectedRestroom = nil
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingFastLog) {
            FastLogView(session: session, locationManager: locationManager)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $checkInRestroom) { restroom in
            CheckInView(
                session: session,
                restroom: restroom,
                userLocation: locationManager.location
            ) { offer in
                checkInRestroom = nil
                guard let offer else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    earnedOffer = offer
                }
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $earnedOffer) { offer in
            EarnedOfferView(session: session, offer: offer)
                .presentationDetents([.height(520)])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct MapHomeView: View {
    @Binding var selectedRestroom: Restroom?
    @Binding var showingFastLog: Bool
    @ObservedObject var locationManager: LocationManager
    @ObservedObject var session: SessionStore
    @State private var showingFilters = false
    @State private var showingList = false
    @State private var hasCenteredOnUser = false
    @StateObject private var nearbySearch = NearbyBrandSearch()
    @State private var currentRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 32.9662, longitude: -96.8897),
        span: MKCoordinateSpan(latitudeDelta: 0.055, longitudeDelta: 0.055)
    )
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
                ForEach(nearbySearch.restrooms) { restroom in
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
            .onMapCameraChange(frequency: .onEnd) { context in
                currentRegion = context.region
            }
            .ignoresSafeArea(edges: .top)
            .overlay(alignment: .trailing) {
                VStack(spacing: 0) {
                    Button { zoom(by: 0.55) } label: {
                        Image(systemName: "plus")
                            .frame(width: 46, height: 44)
                    }
                    Divider().frame(width: 30)
                    Button { zoom(by: 1.8) } label: {
                        Image(systemName: "minus")
                            .frame(width: 46, height: 44)
                    }
                }
                .font(.headline.weight(.black))
                .foregroundStyle(TKColor.royalBlue)
                .background(.white, in: RoundedRectangle(cornerRadius: 15))
                .shadow(color: TKColor.navy.opacity(0.18), radius: 10, y: 4)
                .padding(.trailing, 16)
                .offset(y: 54)
                .accessibilityElement(children: .contain)
            }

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

                VStack(spacing: 10) {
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
                    }

                    HStack(spacing: 10) {
                        Button {
                            locationManager.refreshLocation()
                            showingFastLog = true
                        } label: {
                            Label("I pooped here", systemImage: "mappin.and.ellipse")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RoyalButtonStyle())

                        Button {
                            selectedRestroom = nearbySearch.restrooms.min {
                                ($0.distanceInMiles(from: locationManager.location) ?? .greatestFiniteMagnitude) <
                                ($1.distanceInMiles(from: locationManager.location) ?? .greatestFiniteMagnitude)
                            }
                        } label: {
                            Label("Nearest", systemImage: "figure.walk")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RoyalButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .fontDesign(.rounded)
        .sheet(isPresented: $showingList) {
            NearbyListView(
                selectedRestroom: $selectedRestroom,
                userLocation: locationManager.location,
                restrooms: nearbySearch.restrooms
            )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .task {
            locationManager.requestLocationAccess()
            await nearbySearch.search(near: locationManager.location)
        }
        .onReceive(locationManager.$location) { location in
            Task { await nearbySearch.search(near: location) }
            guard location != nil, !hasCenteredOnUser else { return }
            centerOnUser()
        }
    }

    private func centerOnUser() {
        guard let coordinate = locationManager.location?.coordinate else { return }
        hasCenteredOnUser = true
        currentRegion = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
        )
        withAnimation(.easeInOut(duration: 0.45)) {
            cameraPosition = .region(currentRegion)
        }
    }

    private func zoom(by factor: Double) {
        let latitudeDelta = min(1.5, max(0.003, currentRegion.span.latitudeDelta * factor))
        let longitudeDelta = min(1.5, max(0.003, currentRegion.span.longitudeDelta * factor))
        currentRegion.span = MKCoordinateSpan(
            latitudeDelta: latitudeDelta,
            longitudeDelta: longitudeDelta
        )
        withAnimation(.easeInOut(duration: 0.25)) {
            cameraPosition = .region(currentRegion)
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
        BrandMarker(restroom: restroom)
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
    let restrooms: [Restroom]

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
        restrooms.sorted {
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

                    Button {
                        let coordinate = restroom.coordinate
                        let destination = MKMapItem(
                            placemark: MKPlacemark(coordinate: coordinate)
                        )
                        destination.name = restroom.name
                        destination.openInMaps(launchOptions: [
                            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
                        ])
                    } label: {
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
    @ObservedObject var session: SessionStore
    @ObservedObject var locationManager: LocationManager
    @State private var selection = "Poop"
    @State private var saved = false
    @State private var isResolving = false
    @State private var resolvedName = "My current location"
    @State private var resolvedAddress = "Waiting for your location…"
    @State private var cleanliness = 3
    @State private var privacy = 3
    @State private var supplies = 3
    @State private var experience = 3
    private let options = [
        ("Pee", "drop.fill"),
        ("Poop", "cloud.fill"),
        ("Both", "sparkles"),
        ("Inspect", "eye.fill")
    ]

    var body: some View {
        ScrollView {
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

            RoyalCard {
                VStack(alignment: .leading, spacing: 10) {
                    Label(resolvedName, systemImage: "location.fill")
                        .font(.headline)
                    Text(resolvedAddress)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    RatingInput(title: "Cleanliness", value: $cleanliness)
                    RatingInput(title: "Privacy", value: $privacy)
                    RatingInput(title: "Supplies", value: $supplies)
                    RatingInput(title: "Overall experience", value: $experience)
                }
            }

            Button {
                saveCurrentVisit()
            } label: {
                Label(saved ? "Recorded" : "Record visit", systemImage: saved ? "checkmark" : "crown.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(RoyalButtonStyle())
            .disabled(saved || isResolving || locationManager.location == nil)

            Text("No judgment. Just stats.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            }
            .padding(22)
        }
        .royalScreen()
        .task {
            locationManager.requestLocationAccess()
            locationManager.refreshLocation()
            await resolveCurrentLocation()
        }
        .onReceive(locationManager.$location.compactMap { $0 }.prefix(1)) { _ in
            Task { await resolveCurrentLocation() }
        }
    }

    private func resolveCurrentLocation() async {
        guard let location = locationManager.location else { return }
        isResolving = true
        defer { isResolving = false }
        guard let placemark = try? await CLGeocoder().reverseGeocodeLocation(location).first else {
            resolvedAddress = String(format: "%.5f, %.5f", location.coordinate.latitude, location.coordinate.longitude)
            return
        }
        let street = [placemark.subThoroughfare, placemark.thoroughfare].compactMap { $0 }.joined(separator: " ")
        let locality = [placemark.locality, placemark.administrativeArea, placemark.postalCode].compactMap { $0 }.joined(separator: ", ")
        resolvedName = placemark.name ?? (street.isEmpty ? "My current location" : street)
        resolvedAddress = [street, locality].filter { !$0.isEmpty }.joined(separator: ", ")
    }

    private func saveCurrentVisit() {
        guard let location = locationManager.location else { return }
        session.recordCurrentLocation(
            location: location,
            placeName: resolvedName,
            address: resolvedAddress,
            kind: selection,
            rating: VisitRating(
                cleanliness: cleanliness,
                privacy: privacy,
                supplies: supplies,
                experience: experience
            )
        )
        withAnimation(.spring(response: 0.35)) { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { dismiss() }
    }
}

struct RatingInput: View {
    let title: String
    @Binding var value: Int

    var body: some View {
        HStack {
            Text(title).font(.subheadline.weight(.semibold))
            Spacer()
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { score in
                    Button { value = score } label: {
                        Image(systemName: "crown.fill")
                            .foregroundStyle(score <= value ? TKColor.gold : Color.gray.opacity(0.22))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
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
    @ObservedObject var session: SessionStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if session.offers.isEmpty {
                        RoyalCard {
                            VStack(spacing: 14) {
                                Image(systemName: "lock.fill")
                                    .font(.largeTitle)
                                    .foregroundStyle(TKColor.gold)
                                Text("No royal offers yet")
                                    .font(.title3.weight(.black))
                                Text("Check in at a participating Buc-ee's or Starbucks. Offers never appear just because you opened a map pin.")
                                    .multilineTextAlignment(.center)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        ForEach(session.offers) { offer in
                            RoyalCard {
                                HStack(spacing: 14) {
                                    Image(systemName: offer.symbol)
                                        .font(.title2)
                                        .foregroundStyle(TKColor.royalBlue)
                                        .frame(width: 52, height: 52)
                                        .background(TKColor.royalBlue.opacity(0.09), in: Circle())
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(offer.merchant.uppercased())
                                            .font(.caption.weight(.black))
                                            .foregroundStyle(.secondary)
                                        Text(offer.title)
                                            .font(.headline)
                                        Label(offer.timeRemaining, systemImage: "timer")
                                            .font(.caption.weight(.bold))
                                            .foregroundStyle(TKColor.warning)
                                    }
                                    Spacer()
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
    @ObservedObject var session: SessionStore
    @State private var section = "Visits"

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
                                    Text(initials)
                                        .font(.title.weight(.black))
                                        .foregroundStyle(.white)
                                }
                            CrownMark(size: 34)
                        }
                        Text(session.username)
                            .font(.title2.weight(.black))
                        Text("PORCELAIN KNIGHT • LEVEL \(max(1, session.visits.count / 5 + 1))")
                            .font(.caption.weight(.black))
                            .foregroundStyle(TKColor.gold)
                    }

                    RoyalCard {
                        HStack {
                            profileStat("\(session.visits.count)", "Visits")
                            profileStat("\(Set(session.visits.map(\.placeName)).count)", "Thrones")
                            profileStat("\(session.badges.count)", "Badges")
                            profileStat("\(session.offers.count)", "Offers")
                        }
                    }

                    Picker("Profile section", selection: $section) {
                        Text("Visits").tag("Visits")
                        Text("Map").tag("Map")
                        Text("Badges").tag("Badges")
                        Text("Offers").tag("Offers")
                    }
                    .pickerStyle(.segmented)

                    if section == "Visits" {
                        if session.visits.isEmpty {
                            emptyCard("No visits yet", "Check in at a map location to begin your reign.", "mappin.slash")
                        } else {
                            ForEach(session.visits) { visit in
                                RoyalCard {
                                    HStack {
                                        Image(systemName: "mappin.circle.fill")
                                            .font(.title2)
                                            .foregroundStyle(TKColor.royalBlue)
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(visit.placeName).font(.headline)
                                            Text("\(visit.kind) • \(visit.date.formatted(date: .abbreviated, time: .shortened))")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            if let rating = visit.rating {
                                                Label(
                                                    rating.average.formatted(.number.precision(.fractionLength(1))) + " crowns",
                                                    systemImage: "crown.fill"
                                                )
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(TKColor.gold)
                                            }
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }
                    } else if section == "Map" {
                        RoyalCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Your USA throne map")
                                    .font(.headline.weight(.black))
                                Map(initialPosition: .region(usaRegion)) {
                                    ForEach(visitsWithCoordinates) { visit in
                                        if let coordinate = visit.coordinate {
                                            Annotation(visit.placeName, coordinate: coordinate) {
                                                Image(systemName: "crown.fill")
                                                    .foregroundStyle(TKColor.navy)
                                                    .padding(8)
                                                    .background(TKColor.gold, in: Circle())
                                            }
                                        }
                                    }
                                }
                                .mapStyle(.standard)
                                .frame(height: 380)
                                .clipShape(RoundedRectangle(cornerRadius: 18))
                                Text("\(visitsWithCoordinates.count) mapped visit\(visitsWithCoordinates.count == 1 ? "" : "s")")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    } else if section == "Badges" {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 92))], spacing: 16) {
                            ForEach(session.badges) { badge in
                                Badge(symbol: badge.symbol, title: badge.title)
                            }
                        }
                    } else {
                        if session.offers.isEmpty {
                            emptyCard("The offer vault is empty", "Saved check-in rewards will appear here.", "ticket")
                        } else {
                            ForEach(session.offers) { offer in
                                RoyalCard {
                                    HStack {
                                        Image(systemName: offer.symbol)
                                            .foregroundStyle(TKColor.gold)
                                        VStack(alignment: .leading) {
                                            Text(offer.title).font(.headline)
                                            Text(offer.merchant).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Your Reign")
            .royalScreen()
        }
    }

    private var initials: String {
        let parts = session.username.prefix(2)
        return String(parts).uppercased()
    }

    private var visitsWithCoordinates: [VisitRecord] {
        session.visits.filter { $0.coordinate != nil }
    }

    private var usaRegion: MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 39.5, longitude: -98.35),
            span: MKCoordinateSpan(latitudeDelta: 35, longitudeDelta: 70)
        )
    }

    private func profileStat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.headline.weight(.black))
            Text(label).font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func emptyCard(_ title: String, _ detail: String, _ symbol: String) -> some View {
        RoyalCard {
            VStack(spacing: 10) {
                Image(systemName: symbol).font(.title).foregroundStyle(TKColor.gold)
                Text(title).font(.headline)
                Text(detail).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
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
