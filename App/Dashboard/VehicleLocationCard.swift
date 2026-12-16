import MapKit
import SwiftUI

/// "Aracım nerede" kartı (#4). Yalnız sunucu koordinatı gösterilir; adres
/// çözümlemesi yok. Konum yoksa kart "bilgi yok" der, uydurma nokta çizmez.
struct VehicleLocationCard: View {
    let location: VehicleLocation?
    let vehicleName: String

    var body: some View {
        VStack(alignment: .leading, spacing: DSSpace.sm) {
            Label("Aracım nerede", systemImage: "mappin.and.ellipse")
                .font(ToggTheme.text(.lead, weight: .semibold))
                .foregroundStyle(DSColor.accent)
            if let location {
                LocationMap(location: location)
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: DSRadius.row, style: .continuous))
                    .accessibilityLabel("Araç konumu haritası")
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    Text(location.caption(now: context.date))
                        .font(ToggTheme.text(.caption))
                        .foregroundStyle(location.isStale(now: context.date) ? DSColor.warning : DSColor.muted)
                }
                Button {
                    openInMaps(location)
                } label: {
                    Label("Haritalar'da yürüyerek git", systemImage: "figure.walk")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(DSSecondaryButtonStyle())
            } else {
                Text("Konum bilgisi yok. Araç bulut verisi konum göndermediğinde burada nokta gösterilmez.")
                    .font(ToggTheme.text(.caption))
                    .foregroundStyle(DSColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DSSpace.md)
        .dsCard()
    }

    private func openInMaps(_ location: VehicleLocation) {
        let coordinate = CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
        let item = MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
        item.name = vehicleName
        item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking])
    }
}

/// iOS 16 uyumlu harita (yeni `Map` API'si iOS 17+).
private struct LocationMap: View {
    let location: VehicleLocation
    @State private var position: MapCameraPosition
    @State private var trail: [CLLocationCoordinate2D]

    init(location: VehicleLocation) {
        self.location = location
        let coordinate = CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
        _position = State(initialValue: .region(MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004))))
        _trail = State(initialValue: [coordinate])
    }

    var body: some View {
        Map(position: $position, interactionModes: [.zoom, .pan]) {
            if trail.count > 1 {
                MapPolyline(coordinates: trail)
                    .stroke(.teal.opacity(0.7), lineWidth: 4)
            }
            Marker("Araç", coordinate: CLLocationCoordinate2D(
                latitude: location.latitude,
                longitude: location.longitude
            ))
            .tint(.teal)
        }
        .onChange(of: location) { _, newLocation in
            let coordinate = CLLocationCoordinate2D(
                latitude: newLocation.latitude,
                longitude: newLocation.longitude
            )
            appendToTrail(coordinate)
            position = .region(MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)
            ))
        }
    }

    private func appendToTrail(_ coordinate: CLLocationCoordinate2D) {
        guard let last = trail.last else {
            trail = [coordinate]
            return
        }
        let previous = CLLocation(latitude: last.latitude, longitude: last.longitude)
        let current = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        guard current.distance(from: previous) >= 5 else { return }
        trail.append(coordinate)
        if trail.count > 100 {
            trail.removeFirst(trail.count - 100)
        }
    }

    private struct Pin: Identifiable {
        let location: VehicleLocation
        var id: String { "\(location.latitude),\(location.longitude)" }
        var coordinate: CLLocationCoordinate2D {
            CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude)
        }
    }
}
