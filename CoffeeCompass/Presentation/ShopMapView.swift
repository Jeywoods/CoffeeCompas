import MapKit
import SwiftUI

struct ShopMapView: View {
    @Environment(ShopsStore.self) private var store
    @Environment(LocationService.self) private var location
    @State private var selectedShop: Shop?

    var body: some View {
        Map(initialPosition: .region(region)) {
            ForEach(store.shops) { shop in
                Annotation(
                    shop.name,
                    coordinate: CLLocationCoordinate2D(
                        latitude: shop.coordinate.latitude,
                        longitude: shop.coordinate.longitude
                    )
                ) {
                    Button {
                        selectedShop = shop
                    } label: {
                        Image(systemName: "cup.and.saucer.fill")
                            .padding(6)
                            .background(.brown, in: Circle())
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                }
            }
            UserAnnotation()
        }
        .mapControls { MapCompass() }
        .navigationTitle("Карта")
        .navigationBarTitleDisplayMode(.inline)
        .addShopToolbar()
        .sheet(item: $selectedShop) { shop in
            NavigationStack {
                ShopDetailView(shopID: shop.id)
                    .toolbar {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Закрыть") { selectedShop = nil }
                        }
                    }
            }
        }
    }

    private var region: MKCoordinateRegion {
        let center = location.currentCoordinate
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: center.latitude, longitude: center.longitude),
            span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        )
    }
}
