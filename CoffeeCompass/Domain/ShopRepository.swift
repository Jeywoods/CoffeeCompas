import Foundation

/// Источник данных о кофейнях. Текущего пользователя репозиторий определяет сам.
protocol ShopRepository: Sendable {
    func fetchShops(near center: Coordinate, radiusMeters: Int) async throws -> [Shop]
    func fetchComments(shopID: UUID) async throws -> [Comment]
    func addShop(_ shop: Shop) async throws -> Shop
    func setRating(shopID: UUID, stars: Int) async throws -> RatingSummary
    func addComment(shopID: UUID, text: String) async throws -> Comment
}

enum RepositoryError: LocalizedError {
    case shopNotFound

    var errorDescription: String? {
        switch self {
        case .shopNotFound: return "Кофейня не найдена"
        }
    }
}
