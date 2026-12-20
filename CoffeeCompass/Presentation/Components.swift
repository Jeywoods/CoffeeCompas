import SwiftUI
import UIKit
import CoreLocation

// MARK: - Строка списка

struct ShopRow: View {
    let shop: Shop
    let distance: CLLocationDistance?

    var body: some View {
        HStack(spacing: 12) {
            ShopLogoView(data: shop.logoData, url: shop.logoURL, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(shop.name).font(.headline)
                Text(shop.address)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    RatingBadge(value: shop.averageRating, count: shop.ratingsCount)
                    if let distance {
                        Text("· \(Format.distance(distance))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

// MARK: - Логотип

struct ShopLogoView: View {
    let data: Data?
    var url: URL? = nil
    var size: CGFloat = 48

    var body: some View {
        ZStack {
            Color.brown.gradient
            if let data, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else if let url {
                AsyncImage(url: url) { phase in
                    if let image = phase.image {
                        image.resizable().scaledToFill()
                    } else {
                        placeholder
                    }
                }
            } else {
                placeholder
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }

    private var placeholder: some View {
        Image(systemName: "cup.and.saucer.fill")
            .foregroundStyle(.white)
            .font(.system(size: size * 0.4))
    }
}

// MARK: - Рейтинг

struct RatingBadge: View {
    let value: Double?
    let count: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill").foregroundStyle(.yellow)
            Text(value.map { String(format: "%.1f", $0) } ?? "—")
            if count > 0 {
                Text("(\(count))").foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
    }
}

struct RatingPicker: View {
    let current: Int?
    let onSelect: (Int) -> Void

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { star in
                Button {
                    onSelect(star)
                } label: {
                    Image(systemName: star <= (current ?? 0) ? "star.fill" : "star")
                        .font(.title2)
                        .foregroundStyle(.yellow)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Кнопка «+» с листом добавления

private struct AddShopToolbar: ViewModifier {
    @State private var isPresented = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isPresented = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $isPresented) { AddShopView() }
    }
}

extension View {
    func addShopToolbar() -> some View { modifier(AddShopToolbar()) }
}

// MARK: - Утилиты

enum Format {
    static func distance(_ meters: CLLocationDistance) -> String {
        meters < 1000
            ? "\(Int(meters.rounded())) м"
            : String(format: "%.1f км", meters / 1000)
    }
}

enum Contact {
    static func phoneURL(_ phone: String) -> URL? {
        let cleaned = phone.filter { $0.isNumber || $0 == "+" }
        return URL(string: "tel:\(cleaned)")
    }

    static func emailURL(_ email: String) -> URL? {
        URL(string: "mailto:\(email)")
    }

    static func websiteURL(_ site: String) -> URL? {
        let trimmed = site.trimmed
        return URL(string: trimmed.contains("://") ? trimmed : "https://\(trimmed)")
    }

    static func yandexMapsURL(_ c: Coordinate) -> URL? {
        URL(string: "https://yandex.com/maps/?pt=\(c.longitude),\(c.latitude)&z=17&l=map")
    }
}

enum ImageUtil {
    /// Уменьшает выбранное фото до небольшого логотипа.
    static func logoData(from data: Data, maxSide: CGFloat = 256) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let longest = max(image.size.width, image.size.height)
        let scale = min(1, maxSide / longest)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }.jpegData(compressionQuality: 0.8)
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    var nilIfEmpty: String? {
        let t = trimmed
        return t.isEmpty ? nil : t
    }
}
