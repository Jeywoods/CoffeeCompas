import Foundation
import Supabase

/// Анонимный вход: один раз создаёт пользователя и дальше использует сохранённую сессию.
/// Актор нужен, чтобы параллельные запросы при старте не создали двух пользователей.
actor SupabaseAuth {
    private let client: SupabaseClient
    private var pending: Task<UUID, Error>?

    init(client: SupabaseClient) {
        self.client = client
    }

    func userID() async throws -> UUID {
        if let pending { return try await pending.value }
        let client = self.client
        let task = Task<UUID, Error> {
            if let session = try? await client.auth.session {
                return session.user.id
            }
            return try await client.auth.signInAnonymously().user.id
        }
        pending = task
        do {
            return try await task.value
        } catch {
            pending = nil
            throw error
        }
    }
}

struct SupabaseShopRepository: ShopRepository {
    private let client: SupabaseClient
    private let auth: SupabaseAuth

    init() {
        let client = SupabaseClient(
            supabaseURL: SupabaseConfig.url,
            supabaseKey: SupabaseConfig.publishableKey
        )
        self.client = client
        self.auth = SupabaseAuth(client: client)
    }

    // MARK: - ShopRepository

    func fetchShops(near center: Coordinate, radiusMeters: Int) async throws -> [Shop] {
        let userID = try await auth.userID()

        let rows: [NearbyShopDTO] = try await client
            .rpc("nearby_shops", params: NearbyParams(
                p_lat: center.latitude,
                p_lon: center.longitude,
                p_radius_m: radiusMeters,
                p_limit: 100
            ))
            .execute()
            .value

        let mine: [MyRatingDTO] = try await client
            .from("ratings")
            .select("shop_id, stars")
            .eq("user_id", value: userID.uuidString)
            .execute()
            .value
        let myRatings = Dictionary(uniqueKeysWithValues: mine.map { ($0.shop_id, $0.stars) })

        return rows.map { $0.toShop(myRating: myRatings[$0.id]) }
    }

    func fetchComments(shopID: UUID) async throws -> [Comment] {
        _ = try await auth.userID()
        let rows: [CommentDTO] = try await client
            .from("comments")
            .select()
            .eq("shop_id", value: shopID.uuidString)
            .order("created_at", ascending: false)
            .execute()
            .value
        return rows.map { $0.toComment() }
    }

    func addShop(_ shop: Shop) async throws -> Shop {
        _ = try await auth.userID()
        let newID: UUID = try await client
            .rpc("add_shop", params: AddShopParams(
                p_name: shop.name,
                p_address: shop.address,
                p_lat: shop.coordinate.latitude,
                p_lon: shop.coordinate.longitude,
                p_phone: shop.phone,
                p_email: shop.email,
                p_website: shop.website
            ))
            .execute()
            .value

        // Логотип пока не загружается на сервер (это отдельный шаг со Storage).
        return Shop(
            id: newID,
            name: shop.name,
            coordinate: shop.coordinate,
            address: shop.address,
            phone: shop.phone,
            email: shop.email,
            website: shop.website,
            logoData: shop.logoData
        )
    }

    func setRating(shopID: UUID, stars: Int) async throws -> RatingSummary {
        let userID = try await auth.userID()

        try await client
            .from("ratings")
            .upsert(RatingUpsert(shop_id: shopID, user_id: userID, stars: stars),
                    onConflict: "shop_id,user_id")
            .execute()

        let rows: [StarsDTO] = try await client
            .from("ratings")
            .select("stars")
            .eq("shop_id", value: shopID.uuidString)
            .execute()
            .value
        let values = rows.map(\.stars)
        let average = values.isEmpty ? nil : Double(values.reduce(0, +)) / Double(values.count)
        return RatingSummary(average: average, count: values.count)
    }

    func addComment(shopID: UUID, text: String) async throws -> Comment {
        let userID = try await auth.userID()
        let row: CommentDTO = try await client
            .from("comments")
            .insert(NewComment(
                shop_id: shopID,
                author_name: "Гость \(userID.uuidString.prefix(4))",
                body: text
            ))
            .select()
            .single()
            .execute()
            .value
        return row.toComment()
    }
}

// MARK: - DTO (имена полей совпадают с колонками в базе)

private struct NearbyParams: Encodable, Sendable {
    let p_lat: Double
    let p_lon: Double
    let p_radius_m: Int
    let p_limit: Int
}

private struct AddShopParams: Encodable, Sendable {
    let p_name: String
    let p_address: String
    let p_lat: Double
    let p_lon: Double
    let p_phone: String?
    let p_email: String?
    let p_website: String?
}

private struct NearbyShopDTO: Decodable {
    let id: UUID
    let name: String
    let address: String
    let phone: String?
    let email: String?
    let website: String?
    let logo_url: String?
    let lat: Double
    let lon: Double
    let avg_rating: Double?
    let ratings_count: Int

    func toShop(myRating: Int?) -> Shop {
        Shop(
            id: id,
            name: name,
            coordinate: Coordinate(latitude: lat, longitude: lon),
            address: address,
            phone: phone,
            email: email,
            website: website,
            logoURL: logo_url.flatMap { URL(string: $0) },
            averageRating: avg_rating,
            ratingsCount: ratings_count,
            myRating: myRating
        )
    }
}

private struct MyRatingDTO: Decodable {
    let shop_id: UUID
    let stars: Int
}

private struct StarsDTO: Decodable {
    let stars: Int
}

private struct RatingUpsert: Encodable, Sendable {
    let shop_id: UUID
    let user_id: UUID
    let stars: Int
}

private struct NewComment: Encodable, Sendable {
    let shop_id: UUID
    let author_name: String
    let body: String
}

private struct CommentDTO: Decodable {
    let id: UUID
    let author_name: String
    let body: String
    let created_at: String

    func toComment() -> Comment {
        Comment(id: id, author: author_name, text: body, date: Self.parseDate(created_at))
    }

    /// Postgres отдаёт дату вида 2026-12-20T10:00:00.123456+00:00. Дробную часть отбрасываем.
    private static func parseDate(_ string: String) -> Date {
        let trimmed = string.replacingOccurrences(of: #"\.\d+"#, with: "", options: .regularExpression)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: trimmed) ?? Date()
    }
}
