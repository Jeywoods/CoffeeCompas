import Foundation
import Observation

/// Единый источник данных для списка, карты и карточки заведения.
@Observable
@MainActor
final class ShopsStore {
    private static let searchRadiusMeters = 10_000

    @ObservationIgnored private let repository: ShopRepository

    private(set) var shops: [Shop] = []
    private(set) var isLoading = false
    var errorMessage: String?

    init(repository: ShopRepository) {
        self.repository = repository
    }

    func shop(id: UUID) -> Shop? {
        shops.first { $0.id == id }
    }

    func load(around center: Coordinate) async {
        isLoading = true
        defer { isLoading = false }
        do {
            shops = try await repository.fetchShops(near: center, radiusMeters: Self.searchRadiusMeters)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadComments(shopID: UUID) async {
        do {
            let comments = try await repository.fetchComments(shopID: shopID)
            update(shopID) { $0.comments = comments }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func add(_ shop: Shop) async -> Bool {
        do {
            let saved = try await repository.addShop(shop)
            shops.append(saved)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func rate(shopID: UUID, stars: Int) async {
        do {
            let summary = try await repository.setRating(shopID: shopID, stars: stars)
            update(shopID) {
                $0.averageRating = summary.average
                $0.ratingsCount = summary.count
                $0.myRating = stars
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func addComment(shopID: UUID, text: String) async {
        do {
            let comment = try await repository.addComment(shopID: shopID, text: text)
            update(shopID) { $0.comments.insert(comment, at: 0) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func update(_ id: UUID, _ change: (inout Shop) -> Void) {
        guard let index = shops.firstIndex(where: { $0.id == id }) else { return }
        change(&shops[index])
    }
}
