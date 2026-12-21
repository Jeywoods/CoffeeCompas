import SwiftUI

@main
struct CoffeeCompassApp: App {
    @State private var store = ShopsStore(repository: RepositoryFactory.make())
    @State private var location = LocationService()
    @State private var auth = AuthStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(location)
                .environment(auth)
                .task { await auth.restore() }
        }
    }
}
