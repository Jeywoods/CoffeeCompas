import SwiftUI

@main
struct CoffeeCompassApp: App {
    @State private var store = ShopsStore(repository: RepositoryFactory.make())
    @State private var location = LocationService()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(location)
        }
    }
}
