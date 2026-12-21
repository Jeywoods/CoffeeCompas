import CoreLocation
import MapKit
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
    @State private var pickedCoordinate: Coordinate?
    @State private var showAddressInput = false
    @State private var showMapPicker = false
    @State private var touched: Set<Field> = []
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case name, address, phone, email, website
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Название", text: $name)
                            .focused($focusedField, equals: .name)
                        errorText(nameError, for: .name)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Menu {
                            Button {
                                showAddressInput = true
                            } label: {
                                Label("Ввести адрес", systemImage: "keyboard")
                            }
                            Button {
                                showMapPicker = true
                            } label: {
                                Label("Выбрать на карте", systemImage: "map")
                            }
                        } label: {
                            HStack {
                                Text("Адрес")
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(address.isEmpty ? "Не указан" : address)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                                Image(systemName: pickedCoordinate == nil ? "chevron.up.chevron.down" : "mappin.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                        }
                        errorText(addressError, for: .address)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Телефон", text: $phone)
                            .keyboardType(.phonePad)
                            .focused($focusedField, equals: .phone)
                        errorText(phoneError, for: .phone)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Email", text: $email)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .focused($focusedField, equals: .email)
                        errorText(emailError, for: .email)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("Сайт", text: $website)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .focused($focusedField, equals: .website)
                        errorText(websiteError, for: .website)
                    }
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
                        .disabled(!isFormValid || isSaving)
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    guard let data = try? await item.loadTransferable(type: Data.self) else { return }
                    logoData = ImageUtil.logoData(from: data)
                }
            }
            .onChange(of: focusedField) { oldValue, _ in
                if let oldValue {
                    _ = touched.insert(oldValue)
                }
            }
            .alert("Адрес кофейни", isPresented: $showAddressInput) {
                TextField("Адрес", text: $address)
                Button("Готово") { _ = touched.insert(.address) }
                Button("Отмена", role: .cancel) {}
            }
            .sheet(isPresented: $showMapPicker) {
                MapPointPicker(initialCoordinate: pickedCoordinate ?? location.currentCoordinate) { coordinate in
                    selectOnMap(coordinate)
                }
            }
        }
    }

    private var isFormValid: Bool {
        nameError == nil
            && addressError == nil
            && phoneError == nil
            && emailError == nil
            && websiteError == nil
    }

    private var nameError: String? {
        let value = name.trimmed
        if value.isEmpty { return "Введите название" }
        if value.count < 2 { return "Минимум 2 символа" }
        if value.count > 60 { return "Максимум 60 символов" }
        return nil
    }

    private var addressError: String? {
        let value = address.trimmed
        if value.isEmpty { return "Введите адрес" }
        if value.count < 3 { return "Слишком короткий адрес" }
        if value.count > 120 { return "Максимум 120 символов" }
        return nil
    }

    private var phoneError: String? {
        let value = phone.trimmed
        guard !value.isEmpty else { return nil }
        let allowed = CharacterSet(charactersIn: "+0123456789 ()-")
        guard value.unicodeScalars.allSatisfy({ allowed.contains($0) }) else {
            return "Только цифры и символы + ( ) -"
        }
        let digits = value.filter { $0.isNumber }.count
        guard (10...15).contains(digits) else { return "Нужно от 10 до 15 цифр" }
        return nil
    }

    private var emailError: String? {
        let value = email.trimmed
        guard !value.isEmpty else { return nil }
        let parts = value.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2,
              !parts[0].isEmpty,
              !value.contains(where: { $0.isWhitespace }) else {
            return "Неверный формат email"
        }
        let domain = parts[1]
        guard domain.contains("."),
              !domain.hasPrefix("."),
              !domain.hasSuffix("."),
              !domain.contains("..") else {
            return "Неверный формат email"
        }
        return nil
    }

    private var websiteError: String? {
        let value = website.trimmed
        guard !value.isEmpty else { return nil }
        guard !value.contains(where: { $0.isWhitespace }),
              let url = Contact.websiteURL(value),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              let host = url.host,
              host.contains("."),
              !host.hasPrefix("."),
              !host.hasSuffix(".") else {
            return "Введите адрес сайта, например example.com"
        }
        return nil
    }

    private var normalizedWebsite: String? {
        let value = website.trimmed
        guard !value.isEmpty else { return nil }
        return Contact.websiteURL(value)?.absoluteString
    }

    @ViewBuilder
    private func errorText(_ error: String?, for field: Field) -> some View {
        if touched.contains(field), let error {
            Text(error)
                .font(.caption)
                .foregroundStyle(.red)
        }
    }

    private func selectOnMap(_ coordinate: Coordinate) {
        pickedCoordinate = coordinate
        _ = touched.insert(.address)
        address = String(format: "%.5f, %.5f", coordinate.latitude, coordinate.longitude)
        Task { @MainActor in
            let placemarks = try? await CLGeocoder().reverseGeocodeLocation(coordinate.clLocation)
            guard let placemark = placemarks?.first else { return }
            let street = [placemark.thoroughfare, placemark.subThoroughfare]
                .compactMap { $0 }
                .joined(separator: " ")
            let resolved = [street, placemark.locality]
                .compactMap { $0 }
                .filter { !$0.isEmpty }
                .joined(separator: ", ")
            if !resolved.isEmpty {
                address = resolved
            }
        }
    }

    private func save() {
        isSaving = true
        let shop = Shop(
            name: name.trimmed,
            coordinate: pickedCoordinate ?? location.currentCoordinate,
            address: address.trimmed,
            phone: phone.nilIfEmpty,
            email: email.nilIfEmpty,
            website: normalizedWebsite,
            logoData: logoData
        )
        Task { @MainActor in
            let added = await store.add(shop)
            isSaving = false
            if added { dismiss() }
        }
    }
}

private struct MapPointPicker: View {
    @Environment(\.dismiss) private var dismiss
    let onPick: (Coordinate) -> Void

    @State private var selected: Coordinate
    @State private var position: MapCameraPosition

    init(initialCoordinate: Coordinate, onPick: @escaping (Coordinate) -> Void) {
        self.onPick = onPick
        _selected = State(initialValue: initialCoordinate)
        _position = State(initialValue: .region(MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: initialCoordinate.latitude,
                longitude: initialCoordinate.longitude
            ),
            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
        )))
    }

    var body: some View {
        NavigationStack {
            MapReader { proxy in
                Map(position: $position) {
                    Annotation("Выбранная точка", coordinate: selected.clLocation.coordinate) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.title)
                            .foregroundStyle(.red)
                    }
                }
                .onTapGesture { point in
                    guard let coordinate = proxy.convert(point, from: .local) else { return }
                    selected = Coordinate(latitude: coordinate.latitude, longitude: coordinate.longitude)
                }
            }
            .navigationTitle("Точка на карте")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        onPick(selected)
                        dismiss()
                    }
                }
            }
        }
    }
}
