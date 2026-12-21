import SwiftUI

struct RootView: View {
    @Environment(ShopsStore.self) private var store
    @Environment(LocationService.self) private var location
    @Environment(AuthStore.self) private var auth

    var body: some View {
        switch auth.state {
        case .loading:
            ProgressView("Загрузка…")
        case .signedOut:
            AuthView()
        case .signedIn:
            tabs
        }
    }

    private var tabs: some View {
        TabView {
            NavigationStack { ShopListView() }
                .tabItem { Label("Список", systemImage: "list.bullet") }
            NavigationStack { ShopMapView() }
                .tabItem { Label("Карта", systemImage: "map") }
            NavigationStack { AccountView() }
                .tabItem { Label("Профиль", systemImage: "person.crop.circle") }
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
