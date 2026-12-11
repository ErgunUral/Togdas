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
    @State private var region: MKCoordinateRegion

    init(location: VehicleLocation) {
        self.location = location
        _region = State(initialValue: MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: location.latitude, longitude: location.longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.004, longitudeDelta: 0.004)))
    }

    var body: some View {
        Map(coordinateRegion: $region, interactionModes: [.zoom, .pan],
            showsUserLocation: false, annotationItems: [Pin(location: location)]) { pin in
            MapMarker(coordinate: pin.coordinate, tint: .teal)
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
