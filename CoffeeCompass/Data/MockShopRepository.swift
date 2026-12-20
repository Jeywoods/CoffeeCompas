import Foundation

/// Временное хранилище в памяти (используется, пока Supabase не настроен).
actor MockShopRepository: ShopRepository {
    private var shops: [Shop] = []
    private var ratings: [UUID: [String: Int]] = [:]   // место → (пользователь → оценка)
    private var comments: [UUID: [Comment]] = [:]
    private var seeded = false
    private let userID = UserSession.id

    func fetchShops(near center: Coordinate, radiusMeters: Int) async throws -> [Shop] {
        if !seeded {
            let seed = Self.makeSeed(around: center)
            shops = seed.shops
            ratings = seed.ratings
            comments = seed.comments
            seeded = true
        }
        try await Task.sleep(for: .milliseconds(300))
        return shops.map(snapshot)
    }

    func fetchComments(shopID: UUID) async throws -> [Comment] {
        (comments[shopID] ?? []).sorted { $0.date > $1.date }
    }

    func addShop(_ shop: Shop) async throws -> Shop {
        shops.append(shop)
        return snapshot(shop)
    }

    func setRating(shopID: UUID, stars: Int) async throws -> RatingSummary {
        guard shops.contains(where: { $0.id == shopID }) else { throw RepositoryError.shopNotFound }
        ratings[shopID, default: [:]][userID] = stars
        return summary(for: shopID)
    }

    func addComment(shopID: UUID, text: String) async throws -> Comment {
        guard shops.contains(where: { $0.id == shopID }) else { throw RepositoryError.shopNotFound }
        let comment = Comment(author: UserSession.displayName, text: text)
        comments[shopID, default: []].append(comment)
        return comment
    }

    // MARK: - Вспомогательное

    private func summary(for shopID: UUID) -> RatingSummary {
        let values = Array((ratings[shopID] ?? [:]).values)
        let average = values.isEmpty ? nil : Double(values.reduce(0, +)) / Double(values.count)
        return RatingSummary(average: average, count: values.count)
    }

    private func snapshot(_ shop: Shop) -> Shop {
        var result = shop
        let s = summary(for: shop.id)
        result.averageRating = s.average
        result.ratingsCount = s.count
        result.myRating = ratings[shop.id]?[userID]
        result.comments = []
        return result
    }

    // MARK: - Тестовые данные

    private static func makeSeed(around c: Coordinate) -> (
        shops: [Shop], ratings: [UUID: [String: Int]], comments: [UUID: [Comment]]
    ) {
        var shops: [Shop] = []
        var ratings: [UUID: [String: Int]] = [:]
        var comments: [UUID: [Comment]] = [:]

        func add(
            _ name: String, _ dLat: Double, _ dLon: Double, _ address: String,
            phone: String? = nil, email: String? = nil, website: String? = nil,
            stars: [Int] = [], notes: [(String, String)] = []
        ) {
            let shop = Shop(
                name: name,
                coordinate: Coordinate(latitude: c.latitude + dLat, longitude: c.longitude + dLon),
                address: address,
                phone: phone,
                email: email,
                website: website
            )
            shops.append(shop)
            ratings[shop.id] = Dictionary(
                uniqueKeysWithValues: stars.enumerated().map { ("seed-\($0.offset)", $0.element) }
            )
            comments[shop.id] = notes.enumerated().map {
                Comment(
                    author: $0.element.0,
                    text: $0.element.1,
                    date: Date().addingTimeInterval(-Double($0.offset + 1) * 86_400 * 3)
                )
            }
        }

        add("Bean & Brew", 0.004, 0.003, "ул. Примерная, 1",
            phone: "+7 700 000 00 01", email: "hello@example.com", website: "https://example.com",
            stars: [5, 4, 5],
            notes: [("Айгерим", "Отличный флэт уайт!"), ("Максим", "Уютно, но по выходным людно.")])
        add("Кофе у дома", -0.003, 0.005, "пр. Центральный, 12",
            phone: "+7 700 000 00 02", stars: [4, 4])
        add("Black Cup", 0.008, -0.004, "ул. Садовая, 7",
            phone: "+7 700 000 00 03", website: "https://example.org",
            stars: [3, 5, 4, 4], notes: [("Дина", "Хорошие десерты.")])
        add("Roast Lab", -0.007, -0.006, "ул. Новая, 23",
            email: "info@example.com", stars: [5])
        add("Espresso Point", 0.002, -0.009, "ул. Речная, 5",
            phone: "+7 700 000 00 05", email: "espresso@example.com")
        add("Latte Corner", -0.011, 0.002, "пер. Тихий, 3",
            website: "https://example.com", stars: [4, 3])
        add("Зерно", 0.012, 0.008, "ул. Школьная, 18",
            phone: "+7 700 000 00 07", stars: [5, 5, 4],
            notes: [("Тимур", "Лучший капучино в районе.")])
        add("Morning Mug", -0.001, -0.002, "ул. Ленина, 2",
            phone: "+7 700 000 00 08", email: "mug@example.com", website: "https://example.net",
            stars: [4])

        return (shops, ratings, comments)
    }
}
