import SwiftUI
import BurrowModel

extension Color {
    init?(hex: String?) {
        guard let hex = Look.background(hex), let value = UInt32(hex.dropFirst(), radix: 16) else { return nil }
        self.init(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}

struct AvatarView: View {
    @EnvironmentObject private var circle: FriendsCircle
    var person: Person?
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: person?.color) ?? .secondary.opacity(0.2))
            content
        }
        .frame(width: size, height: size)
        .clipShape(.circle)
        .overlay(alignment: .bottomTrailing) {
            if let person, person.status != .offline, person.id != circle.me?.id {
                Circle()
                    .fill(.green)
                    .frame(width: size * 0.26, height: size * 0.26)
                    .overlay(Circle().stroke(.background, lineWidth: max(1.5, size * 0.04)))
                    .accessibilityHidden(true)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var content: some View {
        if let url = circle.picture(of: person?.avatar), let image = PlatformImage.load(url) {
            image.resizable().scaledToFill()
        } else if let person, let emoji = circle.look.emoji(of: person) {
            Text(emoji).font(.system(size: size * 0.55))
        } else {
            Text(person.map { String($0.displayName.prefix(1)).uppercased() } ?? "?")
                .font(.system(size: size * 0.45, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
        }
    }
}

struct GroupAvatar: View {
    var group: ChatGroup
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(Color(hex: Look.color(forKey: group.id)) ?? .accentColor)
            Image(systemName: "person.3.fill")
                .font(.system(size: size * 0.36))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
