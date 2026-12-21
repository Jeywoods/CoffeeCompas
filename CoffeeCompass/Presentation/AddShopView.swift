import PhotosUI
import SwiftUI

struct AddShopView: View {
    @Environment(ShopsStore.self) private var store
    @Environment(LocationService.self) private var location
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var address = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var website = ""
    @State private var logoData: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    TextField("Название", text: $name)
                    TextField("Адрес", text: $address)
                    TextField("Телефон", text: $phone)
                        .keyboardType(.phonePad)
                    TextField("Email", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                    TextField("Сайт", text: $website)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                }

                Section("Логотип") {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        HStack(spacing: 12) {
                            ShopLogoView(data: logoData, size: 56)
                            Text(logoData == nil ? "Выбрать фото" : "Заменить фото")
                        }
                    }
                }
            }
            .navigationTitle("Новая кофейня")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(!canSave || isSaving)
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    guard let data = try? await item.loadTransferable(type: Data.self) else { return }
                    logoData = ImageUtil.logoData(from: data)
                }
            }
        }
    }

    private var canSave: Bool {
        !name.trimmed.isEmpty && !address.trimmed.isEmpty
    }

    private func save() {
        isSaving = true
        let shop = Shop(
            name: name.trimmed,
            coordinate: location.currentCoordinate,
            address: address.trimmed,
            phone: phone.nilIfEmpty,
            email: email.nilIfEmpty,
            website: website.nilIfEmpty,
            logoData: logoData
        )
        Task { @MainActor in
            let added = await store.add(shop)
            isSaving = false
            if added { dismiss() }
        }
    }
}
