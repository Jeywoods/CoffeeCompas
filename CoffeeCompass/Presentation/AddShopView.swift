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

    var body: some View {
        NavigationStack {
            Form {
                Section("Основное") {
                    TextField("Название", text: $name)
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
            .alert("Адрес кофейни", isPresented: $showAddressInput) {
                TextField("Адрес", text: $address)
                Button("Готово") {}
                Button("Отмена", role: .cancel) {}
            }
            .sheet(isPresented: $showMapPicker) {
                MapPointPicker(initialCoordinate: pickedCoordinate ?? location.currentCoordinate) { coordinate in
                    selectOnMap(coordinate)
                }
            }
        }
    }

    private var canSave: Bool {
        !name.trimmed.isEmpty && !address.trimmed.isEmpty
    }

    private func selectOnMap(_ coordinate: Coordinate) {
        pickedCoordinate = coordinate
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
