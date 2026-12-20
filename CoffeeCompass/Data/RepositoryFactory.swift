import Foundation

enum RepositoryFactory {
    static func make() -> any ShopRepository {
        SupabaseConfig.isConfigured ? SupabaseShopRepository() : MockShopRepository()
    }
}
