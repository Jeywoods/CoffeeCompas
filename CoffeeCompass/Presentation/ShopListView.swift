import SwiftUI

struct ShopListView: View {
    @Environment(ShopsStore.self) private var store
    @Environment(LocationService.self) private var location

    var body: some View {
        List {
            if store.isLoading && store.shops.isEmpty {
                ProgressView("Загружаем кофейни…")
                    .frame(maxWidth: .infinity)
                    .listRowSeparator(.hidden)
            } else if store.shops.isEmpty {
                ContentUnavailableView(
                    "Кофеен рядом нет",
                    systemImage: "cup.and.saucer",
                    description: Text("Добавьте первую кофейню кнопкой +")
                )
                .listRowSeparator(.hidden)
            }

            ForEach(store.shops) { shop in
                NavigationLink {
                    ShopDetailView(shopID: shop.id)
                } label: {
                    ShopRow(shop: shop, distance: shop.distance(from: location.currentLocation))
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Кофейни")
        .addShopToolbar()
        .refreshable {
            await store.load(around: location.currentCoordinate)
        }
    }
}
