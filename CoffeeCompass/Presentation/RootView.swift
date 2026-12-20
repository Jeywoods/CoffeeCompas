import SwiftUI

struct RootView: View {
    @Environment(ShopsStore.self) private var store
    @Environment(LocationService.self) private var location

    var body: some View {
        TabView {
            NavigationStack { ShopListView() }
                .tabItem { Label("Список", systemImage: "list.bullet") }
            NavigationStack { ShopMapView() }
                .tabItem { Label("Карта", systemImage: "map") }
        }
        .task {
            location.start()
            await store.load(around: location.currentCoordinate)
        }
        // Когда пришла реальная геопозиция, перезагружаем кофейни вокруг неё.
        .onChange(of: location.hasLocation) { _, hasLocation in
            if hasLocation {
                Task { await store.load(around: location.currentCoordinate) }
            }
        }
        .alert("Ошибка", isPresented: errorBinding) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    private var errorBinding: Binding<Bool> {
        Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )
    }
}
