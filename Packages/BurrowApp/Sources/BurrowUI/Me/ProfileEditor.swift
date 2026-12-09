import SwiftUI
import PhotosUI
import BurrowModel

struct ProfileEditor: View {
    @EnvironmentObject private var circle: FriendsCircle
    @State private var name = ""
    @State private var photo: PhotosPickerItem?

    private var preset: String? {
        if case .preset(let name) = circle.me?.avatar { return name }
        return nil
    }

    private var hasPicture: Bool {
        if case .picture = circle.me?.avatar { return true }
        return false
    }

    var body: some View {
        Form {
            Section {
                AvatarView(person: circle.me, size: 120)
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
            }
            Section("Name") {
                TextField("Your name", text: $name)
                    .onSubmit(saveName)
            }
            Section("Picture") {
                let title: LocalizedStringKey = hasPicture ? "Change Picture" : "Choose a Picture"
                PhotosPicker(selection: $photo, matching: .images) {
                    Label(title, systemImage: "photo")
                }
                if hasPicture {
                    Button("Use an Animal Instead", systemImage: "pawprint", role: .destructive) {
                        Task { await circle.setAvatar(preset: preset ?? circle.look.preset(forKey: circle.me?.id ?? "")) }
                    }
                }
            }
            Section("Animal") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 52), spacing: 10)], spacing: 10) {
                    ForEach(circle.look.presets, id: \.name) { item in
                        Button {
                            Task { await circle.setAvatar(preset: item.name) }
                        } label: {
                            Text(item.emoji)
                                .font(.system(size: 30))
                                .frame(width: 52, height: 52)
                                .background(item.name == preset && !hasPicture ? AnyShapeStyle(.tint.opacity(0.25)) : AnyShapeStyle(.fill.quaternary),
                                            in: .circle)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text(LocalizedStringKey(item.name)))
                        .accessibilityAddTraits(item.name == preset ? .isSelected : [])
                    }
                }
                .padding(.vertical, 6)
            }
            Section("Colour") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 40), spacing: 10)], spacing: 10) {
                    ForEach(circle.look.backgrounds, id: \.self) { hex in
                        Button {
                            Task { await circle.setAvatarColor(hex) }
                        } label: {
                            Circle()
                                .fill(Color(hex: hex) ?? .gray)
                                .frame(width: 40, height: 40)
                                .overlay(Circle().strokeBorder(.primary.opacity(circle.ownColor == hex ? 0.8 : 0.15), lineWidth: circle.ownColor == hex ? 3 : 1))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Text("Colour \(hex)"))
                        .accessibilityAddTraits(circle.ownColor == hex ? .isSelected : [])
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Profile")
        .onAppear { name = circle.name }
        .onDisappear(perform: saveName)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            photo = nil
            Task {
                guard let data = try? await item.loadTransferable(type: Data.self), let square = AvatarSquare.jpeg(data) else { return }
                await circle.setPicture(square)
            }
        }
    }

    private func saveName() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != circle.name else { return }
        Task { await circle.setName(trimmed) }
    }
}
