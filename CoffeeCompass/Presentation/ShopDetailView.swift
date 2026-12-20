import SwiftUI

struct ShopDetailView: View {
    @Environment(ShopsStore.self) private var store
    let shopID: UUID

    @State private var newComment = ""

    var body: some View {
        if let shop = store.shop(id: shopID) {
            content(shop)
        } else {
            ContentUnavailableView("Кофейня не найдена", systemImage: "questionmark.circle")
        }
    }

    private func content(_ shop: Shop) -> some View {
        List {
            Section {
                HStack(spacing: 16) {
                    ShopLogoView(data: shop.logoData, url: shop.logoURL, size: 72)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(shop.name).font(.title2.bold())
                        Text(shop.address).foregroundStyle(.secondary)
                        RatingBadge(value: shop.averageRating, count: shop.ratingsCount)
                    }
                }
            }

            Section("Контакты") {
                if let phone = shop.phone, let url = Contact.phoneURL(phone) {
                    Link(destination: url) { Label(phone, systemImage: "phone") }
                }
                if let email = shop.email, let url = Contact.emailURL(email) {
                    Link(destination: url) { Label(email, systemImage: "envelope") }
                }
                if let site = shop.website, let url = Contact.websiteURL(site) {
                    Link(destination: url) { Label(site, systemImage: "globe") }
                }
                if let url = Contact.yandexMapsURL(shop.coordinate) {
                    Link(destination: url) { Label("Открыть на Яндекс.Картах", systemImage: "map") }
                }
            }

            Section("Ваша оценка") {
                RatingPicker(current: shop.myRating) { stars in
                    Task { await store.rate(shopID: shop.id, stars: stars) }
                }
            }

            Section("Комментарии (\(shop.comments.count))") {
                ForEach(shop.comments) { comment in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(comment.author).font(.subheadline.bold())
                            Spacer()
                            Text(comment.date.formatted(date: .abbreviated, time: .omitted))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Text(comment.text)
                    }
                }
                HStack {
                    TextField("Написать комментарий", text: $newComment, axis: .vertical)
                    Button {
                        send(to: shop)
                    } label: {
                        Image(systemName: "paperplane.fill")
                    }
                    .buttonStyle(.borderless)
                    .disabled(newComment.trimmed.isEmpty)
                }
            }
        }
        .navigationTitle(shop.name)
        .navigationBarTitleDisplayMode(.inline)
        .task { await store.loadComments(shopID: shopID) }
    }

    private func send(to shop: Shop) {
        let text = newComment.trimmed
        guard !text.isEmpty else { return }
        newComment = ""
        Task { await store.addComment(shopID: shop.id, text: text) }
    }
}
