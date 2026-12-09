import SwiftUI
import BurrowKit
import BurrowModel

struct NewGroupView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var chosen: Set<String> = []
    @State private var creating = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("Group name", text: $name)
                }
                Section {
                    ForEach(circle.list.sortedFriends) { friend in
                        Button {
                            if chosen.contains(friend.id) { chosen.remove(friend.id) } else { chosen.insert(friend.id) }
                        } label: {
                            HStack {
                                AvatarView(person: friend, size: 32)
                                Text(friend.displayName).foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: chosen.contains(friend.id) ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(chosen.contains(friend.id) ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(chosen.contains(friend.id) ? .isSelected : [])
                    }
                } header: {
                    Text("Friends")
                } footer: {
                    if let error = circle.chatError { Text(error).foregroundStyle(.red) }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Group")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        creating = true
                        Task {
                            if let group = await circle.createGroup(name: name, people: Array(chosen)) {
                                dismiss()
                                router.showChat(group.conversation)
                            }
                            creating = false
                        }
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || chosen.isEmpty || creating)
                }
            }
        }
        .presentationSizing(.form)
    }
}

struct GroupDetailView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    var group: ChatGroup

    @State private var members: [ChatGroupMember] = []
    @State private var name = ""
    @State private var leaving = false
    @State private var adding = false

    private var current: ChatGroup { circle.group(group.id) ?? group }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 8) {
                    GroupAvatar(group: current, size: 80)
                    Text(current.name).font(.title2.bold())
                    Text("\(current.members) members").foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            if current.canManage {
                Section("Name") {
                    TextField("Group name", text: $name)
                        .onSubmit { Task { await circle.rename(current, to: name) } }
                }
            }
            Section("Members") {
                ForEach(members) { member in
                    MemberRow(member: member, group: current) { Task { await load() } }
                }
                if current.canAdd {
                    Button("Add Friends", systemImage: "person.badge.plus") { adding = true }
                }
            }
            if let error = circle.chatError {
                Section { Text(error).foregroundStyle(.red) }
            }
            Section {
                Button("Leave Group", role: .destructive) { leaving = true }
            }
        }
        .formStyle(.grouped)
        .navigationTitle(current.name)
        .task { name = current.name; await load() }
        .onChange(of: circle.groups) { Task { await load() } }
        .sheet(isPresented: $adding) {
            AddMembersView(group: current, present: Set(members.map(\.person))) { Task { await load() } }
        }
        .confirmationDialog("Leave \(current.name)?", isPresented: $leaving, titleVisibility: .visible) {
            Button("Leave Group", role: .destructive) {
                Task {
                    await circle.leave(current)
                    dismiss()
                }
            }
        }
    }

    private func load() async { members = await circle.members(of: current) }
}

private struct MemberRow: View {
    @EnvironmentObject private var circle: FriendsCircle
    var member: ChatGroupMember
    var group: ChatGroup
    var changed: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            AvatarView(person: circle.person(member.person), size: 32)
            VStack(alignment: .leading) {
                Text(name)
                Text(member.role.title).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if group.canManage && member.person != circle.me?.id {
                Menu("Role", systemImage: "ellipsis.circle") {
                    Picker("Role", selection: Binding(get: { member.role }, set: { role in
                        Task { await circle.setRole(role, of: member.person, in: group); changed() }
                    })) {
                        ForEach(ChatGroup.Role.all, id: \.self) { Text($0.title).tag($0) }
                    }
                    Button("Remove from Group", systemImage: "person.badge.minus", role: .destructive) {
                        Task { await circle.remove(member.person, from: group); changed() }
                    }
                }
                .labelStyle(.iconOnly)
                .menuStyle(.button)
                .buttonStyle(.borderless)
            }
        }
    }

    private var name: String {
        if member.person == circle.me?.id { return String(localized: "You") }
        if let person = circle.person(member.person) { return person.displayName }
        return (try? personFriendCode(id: member.person)) ?? member.person
    }
}

private struct AddMembersView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(\.dismiss) private var dismiss
    var group: ChatGroup
    var present: Set<String>
    var added: () -> Void
    @State private var role = ChatGroup.Role.member

    var body: some View {
        NavigationStack {
            Form {
                if group.canManage {
                    Picker("Add as", selection: $role) {
                        ForEach(ChatGroup.Role.all, id: \.self) { Text($0.title).tag($0) }
                    }
                }
                Section("Friends") {
                    let candidates = circle.list.sortedFriends.filter { !present.contains($0.id) }
                    if candidates.isEmpty { Text("Every friend is already in the group.").foregroundStyle(.secondary) }
                    ForEach(candidates) { friend in
                        Button {
                            Task {
                                await circle.add(friend.id, to: group, as: group.canManage ? role : min(role, .member))
                                added()
                                dismiss()
                            }
                        } label: {
                            HStack {
                                AvatarView(person: friend, size: 32)
                                Text(friend.displayName).foregroundStyle(.primary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Add Friends")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
        .presentationSizing(.form)
    }
}

extension ChatGroup.Role {
    static let all: [ChatGroup.Role] = [.reader, .member, .inviter, .admin]

    var title: LocalizedStringResource {
        switch self {
        case .reader: "Reader"
        case .member: "Member"
        case .inviter: "Inviter"
        case .admin: "Admin"
        }
    }
}
