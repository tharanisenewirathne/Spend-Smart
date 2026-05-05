import SwiftUI
import MapKit
import CoreLocation

struct LocationPickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedLatitude: Double?
    @Binding var selectedLongitude: Double?
    @Binding var selectedName: String?

    @State private var searchText  = ""
    @State private var searchResults: [MKMapItem] = []
    @State private var cameraPosition: MapCameraPosition = .automatic
    @State private var pinCoordinate: CLLocationCoordinate2D?
    @State private var isSearching = false

    var body: some View {
        NavigationStack {
            ZStack {
                mapView
                VStack {
                    searchBar
                    if !searchResults.isEmpty { resultsList }
                    Spacer()
                    if pinCoordinate != nil { confirmButton }
                }
            }
            .navigationTitle("Pick Location")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(DesignSystem.Colors.accent)
                }
                ToolbarItem(placement: .primaryAction) {
                    Button { locateMe() } label: {
                        Image(systemName: "location.fill")
                            .foregroundStyle(DesignSystem.Colors.accent)
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
        .task { locateMe() }
    }

    private var mapView: some View {
        Map(position: $cameraPosition) {
            if let coord = pinCoordinate {
                Marker(selectedName ?? "Selected", coordinate: coord)
                    .tint(DesignSystem.Colors.accent)
            }
        }
        .mapStyle(.standard(elevation: .realistic))
        .ignoresSafeArea(edges: .bottom)
        .onTapGesture { /* MapKit gesture handled via overlay */ }
    }

    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DesignSystem.Colors.textSecondary)
            TextField("Search location…", text: $searchText)
                .foregroundStyle(DesignSystem.Colors.textPrimary)
                .submitLabel(.search)
                .onSubmit { performSearch() }
            if isSearching { ProgressView().scaleEffect(0.8) }
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.top, DesignSystem.Spacing.sm)
    }

    private var resultsList: some View {
        VStack(spacing: 0) {
            ForEach(searchResults, id: \.self) { item in
                Button {
                    let coord = item.location.coordinate
                    pinCoordinate = coord
                    selectedName  = item.name
                    cameraPosition = .region(MKCoordinateRegion(
                        center: coord,
                        span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                    ))
                    searchResults = []
                    searchText = selectedName ?? ""
                } label: {
                    HStack {
                        Image(systemName: "mappin.circle.fill")
                            .foregroundStyle(DesignSystem.Colors.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name ?? "Unknown")
                                .font(DesignSystem.Typography.cardTitle())
                                .foregroundStyle(DesignSystem.Colors.textPrimary)
                            Text(item.pointOfInterestCategory?.rawValue ?? "")
                                .font(DesignSystem.Typography.caption())
                                .foregroundStyle(DesignSystem.Colors.textSecondary)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .padding(DesignSystem.Spacing.sm)
                }
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: DesignSystem.Radius.medium))
        .padding(.horizontal, DesignSystem.Spacing.md)
    }

    private var confirmButton: some View {
        SSButton("Confirm Location") {
            if let coord = pinCoordinate {
                selectedLatitude  = coord.latitude
                selectedLongitude = coord.longitude
            }
            dismiss()
        }
        .padding(.horizontal, DesignSystem.Spacing.md)
        .padding(.bottom, 32)
    }

    private func locateMe() {
        LocationService.shared.requestPermission()
        Task { await fetchCurrentLocation() }
    }

    private func fetchCurrentLocation() async {
        guard let loc = try? await LocationService.shared.currentLocation() else { return }
        let coord = loc.coordinate
        pinCoordinate = coord
        cameraPosition = .region(MKCoordinateRegion(
            center: coord,
            span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        ))
        await reverseGeocode(location: loc)
    }

    private func reverseGeocode(location: CLLocation) async {
        let searchReq = MKLocalSearch.Request()
        searchReq.naturalLanguageQuery = ""
        searchReq.region = MKCoordinateRegion(
            center: location.coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.001, longitudeDelta: 0.001)
        )
        if let result = try? await MKLocalSearch(request: searchReq).start(),
           let name = result.mapItems.first?.name {
            selectedName = name
        } else {
            let lat = String(format: "%.4f", location.coordinate.latitude)
            let lng = String(format: "%.4f", location.coordinate.longitude)
            selectedName = "\(lat), \(lng)"
        }
    }

    private func performSearch() {
        guard !searchText.isEmpty else { return }
        isSearching = true
        let center = pinCoordinate ?? CLLocationCoordinate2D(latitude: 0, longitude: 0)
        Task {
            searchResults = (try? await LocationService.shared.search(query: searchText, near: center)) ?? []
            isSearching = false
        }
    }
}
