import SwiftUI
import YandexMapsMobile

@main
struct CoffeeCompassApp: App {
    @State private var store = ShopsStore(repository: RepositoryFactory.make())
    @State private var location = LocationService()

    init() {
        YMKMapKit.setApiKey(Config.yandexAPIKey)
        YMKMapKit.sharedInstance().onStart()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .environment(location)
        }
    }
}
