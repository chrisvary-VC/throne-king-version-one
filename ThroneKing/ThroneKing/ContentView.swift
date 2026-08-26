import SwiftUI
import MapKit
import Combine
import UIKit
import CoreImage.CIFilterBuiltins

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
    @State private var selectedVisit: VisitRecord?
    @State private var hasCenteredOnUser = false
    @StateObject private var nearbySearch = NearbyBrandSearch()
    @State private var currentRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 32.9662, longitude: -96.8897),
        span: MKCoordinateSpan(latitudeDelta: 0.055, longitudeDelta: 0.055)
    )
    @State private var minimumRating = 4.0
    @State private var maximumDistance = 5.0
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
                ForEach(session.visits.filter { $0.coordinate != nil }) { visit in
                    if let coordinate = visit.coordinate {
                        Annotation("Your drop", coordinate: coordinate) {
                            Button { selectedVisit = visit } label: {
                                VStack(spacing: 2) {
                                    Image(systemName: "crown.fill")
                                        .font(.caption.weight(.black))
                                        .foregroundStyle(TKColor.navy)
                                        .frame(width: 30, height: 30)
                                        .background(TKColor.goldGradient, in: Circle())
                                        .overlay(Circle().stroke(.white, lineWidth: 2))
                                    Text("DROP")
                                        .font(.system(size: 8, weight: .black, design: .rounded))
                                        .foregroundStyle(TKColor.deepBlue)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 2)
                                        .background(.white, in: Capsule())
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                ForEach(filteredRestrooms) { restroom in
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
                        FilterPreview(
                            minimumRating: $minimumRating,
                            maximumDistance: $maximumDistance
                        )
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
                            selectedRestroom = filteredRestrooms.min {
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
                restrooms: filteredRestrooms
            )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $selectedVisit) { visit in
            DropDetailView(visit: visit)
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

    private var filteredRestrooms: [Restroom] {
        nearbySearch.restrooms.filter { restroom in
            guard restroom.score >= minimumRating else { return false }
            guard let distance = restroom.distanceInMiles(from: locationManager.location) else { return true }
            return distance <= maximumDistance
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
                Text("Royal relief, mapped.")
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
    @Binding var minimumRating: Double
    @Binding var maximumDistance: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Royal filters")
                .font(.headline)
            Picker("Minimum rating", selection: $minimumRating) {
                Text("Any rating").tag(0.0)
                Text("4.0+ crowns").tag(4.0)
                Text("4.5+ crowns").tag(4.5)
            }
            Picker("Distance", selection: $maximumDistance) {
                Text("Within 5 miles").tag(5.0)
                Text("Within 20 miles").tag(20.0)
            }
            Text("Showing \(minimumRating == 0 ? "all" : minimumRating.formatted(.number.precision(.fractionLength(1))) + "+") thrones within \(Int(maximumDistance)) miles.")
                .font(.caption)
                .foregroundStyle(.secondary)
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
    @State private var supplies = 3
    @State private var experience = 3
    @State private var quality = 3
    @State private var comments = ""
    @State private var recordedAt = Date.now
    @State private var pinnedLocation: CLLocation?
    @State private var customDropName = ""

    var body: some View {
        ScrollView {
            if saved {
                dropConfirmation
            } else {
                dropForm
            }
        }
        .royalScreen()
        .task {
            locationManager.requestLocationAccess()
            locationManager.refreshLocation()
            if let location = locationManager.location { pin(location) }
        }
        .onReceive(locationManager.$location.compactMap { $0 }) { location in
            guard pinnedLocation == nil else { return }
            pin(location)
        }
    }

    private var dropForm: some View {
        VStack(alignment: .leading, spacing: 22) {
            Button("✕ Cancel") { dismiss() }
                .font(.subheadline.weight(.bold))
                .foregroundStyle(TKColor.deepBlue)

            VStack(alignment: .leading, spacing: 4) {
                Text("Document that sh*t")
                    .font(.title.weight(.black))
                Text("Your legacy, one drop at a time.")
                    .foregroundStyle(.secondary)
            }

            RoyalCard {
                VStack(alignment: .leading, spacing: 12) {
                    Label(pinnedLocation == nil ? "Acquiring location…" : "Location pinned", systemImage: "mappin")
                        .font(.headline.weight(.black))
                        .foregroundStyle(TKColor.deepBlue)
                    Text(resolvedName)
                        .font(.subheadline.weight(.bold))
                    Text(resolvedAddress)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let location = pinnedLocation {
                        Text(String(format: "Lat %.5f, Lng %.5f • Accuracy ±%.0f ft", location.coordinate.latitude, location.coordinate.longitude, max(0, location.horizontalAccuracy * 3.28084)))
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Divider()
                    HStack {
                        Label(recordedAt.formatted(date: .abbreviated, time: .shortened), systemImage: "clock")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Refresh Pin") {
                            pinnedLocation = nil
                            resolvedName = "My current location"
                            resolvedAddress = "Refreshing your location…"
                            locationManager.refreshLocation()
                        }
                        .font(.caption.weight(.bold))
                    }
                }
            }

            VStack(alignment: .leading, spacing: 9) {
                Text("NAME THIS DROP")
                    .font(.caption.weight(.black))
                    .tracking(1)
                    .foregroundStyle(TKColor.deepBlue)
                TextField("Optional, e.g. United Lane Office", text: $customDropName)
                    .textInputAutocapitalization(.words)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(TKColor.gold.opacity(0.45)))
                Text("The GPS address stays attached even when you give the drop a custom name.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Picker("Visit type", selection: $selection) {
                Text("Pee").tag("Pee")
                Text("Poop").tag("Poop")
                Text("Hovered").tag("Hovered")
            }
            .pickerStyle(.segmented)

            ratingSection("BATHROOM QUALITY", value: $cleanliness, symbol: "star.fill")
            ratingSection("SUPPLY", value: $supplies, symbol: "shippingbox.fill")
            ratingSection("EXPERIENCE", value: $experience, symbol: "crown.fill")
            ratingSection("QUALITY", value: $quality, symbol: "sparkles")

            VStack(alignment: .leading, spacing: 9) {
                Text("COMMENTS")
                    .font(.caption.weight(.black))
                    .tracking(1)
                    .foregroundStyle(TKColor.deepBlue)
                TextField("Tell the tale. Ambiance? Toilet paper? Regrets?", text: $comments, axis: .vertical)
                    .lineLimit(4...7)
                    .padding(14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(TKColor.gold.opacity(0.45)))
            }

            Label {
                Text("Privacy by design. Words and map location only—ThroneKing never requests camera or photo access for a drop.")
            } icon: {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(TKColor.gold)
            }
            .font(.caption)
            .padding(14)
            .background(TKColor.gold.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))

            Button { saveCurrentVisit() } label: {
                Label("Drop It", systemImage: "crown.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(RoyalButtonStyle())
            .disabled(isResolving || pinnedLocation == nil)
        }
        .padding(22)
    }

    private var dropConfirmation: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                OfficialBrandMark(size: 62)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Drop documented! 💩")
                        .font(.title2.weight(.black))
                    Text("Your latest contribution is now on the map.")
                        .foregroundStyle(.secondary)
                }
            }

            RoyalCard {
                Text(shareMessage)
                    .font(.subheadline.weight(.semibold))
                    .textSelection(.enabled)
            }

            HStack(spacing: 12) {
                ShareLink(item: shareMessage) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoyalButtonStyle())

                Button {
                    UIPasteboard.general.string = shareMessage
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoyalButtonStyle())
            }

            SponsoredRewardCard(location: pinnedLocation)

            Button("Done") { dismiss() }
                .font(.headline.weight(.bold))
                .foregroundStyle(TKColor.deepBlue)
                .frame(maxWidth: .infinity)

            Label("Sharing includes only the text and map location shown above.", systemImage: "lock.fill")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(22)
    }

    private func ratingSection(_ title: String, value: Binding<Int>, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption.weight(.black))
                .tracking(1)
                .foregroundStyle(TKColor.deepBlue)
            HStack(spacing: 15) {
                ForEach(1...5, id: \.self) { score in
                    Button { value.wrappedValue = score } label: {
                        Image(systemName: symbol)
                            .font(.title2)
                            .foregroundStyle(score <= value.wrappedValue ? TKColor.gold : Color.gray.opacity(0.20))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var shareMessage: String {
        guard let coordinate = pinnedLocation?.coordinate else { return "I documented a ThroneKing drop. 👑" }
        let lat = String(format: "%.5f", coordinate.latitude)
        let lon = String(format: "%.5f", coordinate.longitude)
        return "Just documented a \(selection.lowercased()) at \(savedPlaceName). Cleanliness: \(cleanliness)/5 • Supply: \(supplies)/5 • Experience: \(experience)/5 • Quality: \(quality)/5 📍 https://maps.apple.com/?ll=\(lat),\(lon) — via ThroneKing"
    }

    private func pin(_ location: CLLocation) {
        guard location.horizontalAccuracy >= 0 else { return }
        pinnedLocation = location
        recordedAt = .now
        Task { await resolveLocation(location) }
    }

    private func resolveLocation(_ location: CLLocation) async {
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
        guard let location = pinnedLocation else { return }
        session.recordCurrentLocation(
            location: location,
            placeName: savedPlaceName,
            address: resolvedAddress,
            kind: selection,
            rating: VisitRating(
                cleanliness: cleanliness,
                privacy: quality,
                supplies: supplies,
                experience: experience
            ),
            poopQuality: quality,
            comments: comments.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : comments.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        withAnimation(.spring(response: 0.35)) { saved = true }
    }

    private var savedPlaceName: String {
        let cleaned = customDropName.trimmingCharacters(in: .whitespacesAndNewlines)
        return cleaned.isEmpty ? resolvedName : String(cleaned.prefix(60))
    }
}

private struct SponsoredRewardCard: View {
    let location: CLLocation?
    @State private var destination: MKMapItem?
    @State private var merchant = "Nearby partner"
    @State private var rewardCode = "TK-\(UUID().uuidString.prefix(8))"

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(merchant)
                        .font(.title3.weight(.black))
                    Text(destination == nil ? "Searching for a nearby reward…" : "A nearby throne-triggered offer")
                        .font(.caption)
                }
                Spacer()
                Text("SPONSORED")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.22), in: Capsule())
            }
            .foregroundStyle(.white)
            .padding(16)
            .background(TKColor.deepBlue)

            VStack(alignment: .leading, spacing: 13) {
                Text("$2 off an eligible drink")
                    .font(.title3.weight(.black))
                Text("Prototype reward. Final products and redemption rules require partner approval.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                HStack(spacing: 14) {
                    QRCodeView(value: rewardCode)
                        .frame(width: 92, height: 92)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("UNIQUE OFFER CODE")
                            .font(.caption2.weight(.black))
                            .foregroundStyle(TKColor.deepBlue)
                        Text(rewardCode)
                            .font(.system(.headline, design: .monospaced).weight(.black))
                        Text("Single-use enforcement will be activated through the partner backend.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    destination?.openInMaps(launchOptions: [
                        MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
                    ])
                } label: {
                    Label("Claim & get directions", systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoyalButtonStyle())
                .disabled(destination == nil)
            }
            .padding(16)
            .background(.white)
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(TKColor.gold.opacity(0.45)))
        .task { await findNearbyPartner() }
    }

    private func findNearbyPartner() async {
        guard let location else { return }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "Starbucks"
        request.resultTypes = .pointOfInterest
        request.region = MKCoordinateRegion(
            center: location.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.18, longitudeDelta: 0.18)
        )
        guard let item = try? await MKLocalSearch(request: request).start().mapItems.first else { return }
        destination = item
        merchant = item.name ?? "Starbucks"
    }
}

struct QRCodeView: View {
    let value: String

    var body: some View {
        if let image = makeImage() {
            Image(uiImage: image)
                .interpolation(.none)
                .resizable()
                .scaledToFit()
                .accessibilityLabel("Offer QR code \(value)")
        }
    }

    private func makeImage() -> UIImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(value.utf8)
        filter.correctionLevel = "M"
        guard let output = filter.outputImage else { return nil }
        let context = CIContext()
        guard let cgImage = context.createCGImage(output.transformed(by: CGAffineTransform(scaleX: 8, y: 8)), from: output.extent.applying(CGAffineTransform(scaleX: 8, y: 8))) else { return nil }
        return UIImage(cgImage: cgImage)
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

private struct DropDetailView: View {
    @Environment(\.dismiss) private var dismiss
    let visit: VisitRecord

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    RoyalCard {
                        VStack(alignment: .leading, spacing: 9) {
                            Label(visit.kind, systemImage: "crown.fill")
                                .font(.title2.weight(.black))
                                .foregroundStyle(TKColor.deepBlue)
                            Text(visit.placeName).font(.headline)
                            Text(visit.address).font(.subheadline).foregroundStyle(.secondary)
                            Label(visit.date.formatted(date: .long, time: .shortened), systemImage: "clock")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }

                    if let rating = visit.rating {
                        RoyalCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Your ratings").font(.headline.weight(.black))
                                ScoreRow(title: "Cleanliness", score: rating.cleanliness)
                                ScoreRow(title: "Supply", score: rating.supplies)
                                ScoreRow(title: "Experience", score: rating.experience)
                                if let quality = visit.poopQuality {
                                    ScoreRow(title: "Quality", score: quality)
                                }
                            }
                        }
                    }

                    if let comments = visit.comments, !comments.isEmpty {
                        RoyalCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Comments").font(.headline.weight(.black))
                                Text(comments)
                            }
                        }
                    }

                    if let coordinate = visit.coordinate {
                        Button {
                            let destination = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
                            destination.name = visit.placeName
                            destination.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
                        } label: {
                            Label("View location in Maps", systemImage: "map.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(RoyalButtonStyle())
                    }
                }
                .padding(20)
            }
            .navigationTitle("Your Drop")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .royalScreen()
        }
    }
}

private struct ProfileView: View {
    @ObservedObject var session: SessionStore
    @State private var section = "Visits"
    @State private var selectedVisit: VisitRecord?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 9) {
                        ZStack(alignment: .bottomTrailing) {
                            OfficialBrandMark(size: 96)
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
                                Button { selectedVisit = visit } label: {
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
                                .buttonStyle(.plain)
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
                                                Button { selectedVisit = visit } label: {
                                                    Image(systemName: "crown.fill")
                                                        .foregroundStyle(TKColor.navy)
                                                        .padding(8)
                                                        .background(TKColor.gold, in: Circle())
                                                }
                                                .buttonStyle(.plain)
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
            .sheet(item: $selectedVisit) { visit in
                DropDetailView(visit: visit)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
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
