import Foundation
import CoreLocation

struct Coordinate: Hashable, Sendable {
    var latitude: Double
    var longitude: Double

    var clLocation: CLLocation { CLLocation(latitude: latitude, longitude: longitude) }
}

struct Comment: Identifiable, Hashable, Sendable {
    let id: UUID
    let author: String
    let text: String
    let date: Date

    init(id: UUID = UUID(), author: String, text: String, date: Date = Date()) {
        self.id = id
        self.author = author
        self.text = text
        self.date = date
    }
}

/// Сводка по рейтингу места: среднее и число оценок.
struct RatingSummary: Sendable {
    let average: Double?
    let count: Int
}

struct Shop: Identifiable, Hashable, Sendable {
    let id: UUID
    var name: String
    var coordinate: Coordinate
    var address: String
    var phone: String?
    var email: String?
    var website: String?
    /// Фото, выбранное в форме (пока не загружено на сервер).
    var logoData: Data?
    /// Адрес логотипа на сервере.
    var logoURL: URL?
    var averageRating: Double?
    var ratingsCount: Int
    /// Оценка текущего пользователя.
    var myRating: Int?
    /// Комментарии подгружаются отдельно, при открытии карточки.
    var comments: [Comment]

    init(
        id: UUID = UUID(),
        name: String,
        coordinate: Coordinate,
        address: String,
        phone: String? = nil,
        email: String? = nil,
        website: String? = nil,
        logoData: Data? = nil,
        logoURL: URL? = nil,
        averageRating: Double? = nil,
        ratingsCount: Int = 0,
        myRating: Int? = nil,
        comments: [Comment] = []
    ) {
        self.id = id
        self.name = name
        self.coordinate = coordinate
        self.address = address
        self.phone = phone
        self.email = email
        self.website = website
        self.logoData = logoData
        self.logoURL = logoURL
        self.averageRating = averageRating
        self.ratingsCount = ratingsCount
        self.myRating = myRating
        self.comments = comments
    }

    func distance(from location: CLLocation?) -> CLLocationDistance? {
        location.map { coordinate.clLocation.distance(from: $0) }
    }
}
