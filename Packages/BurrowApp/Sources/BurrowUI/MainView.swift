import SwiftUI
import BurrowModel

struct MainView: View {
    @EnvironmentObject private var circle: FriendsCircle
    @Environment(Router.self) private var router
    @AppStorage(MomentsView.seenKey) private var momentsSeen: Double = 0

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.tab) {
            Tab("Chats", systemImage: "bubble.left.and.bubble.right", value: Router.Tab.chats) {
                ChatsView()
            }
            .badge(circle.unreadMessages)

            Tab("Friends", systemImage: "person.2", value: Router.Tab.friends) {
                FriendsView()
            }
            .badge(circle.list.requests.count)

            Tab("Moments", systemImage: "sparkles.rectangle.stack", value: Router.Tab.moments) {
                MomentsView()
            }
            .badge(circle.newMoments(since: momentsSeen))

            Tab("Me", systemImage: "person.crop.circle", value: Router.Tab.me) {
                MeView()
            }

            Tab(value: Router.Tab.search, role: .search) {
                SearchView()
            }
        }
        .tabViewStyle(.sidebarAdaptable)
        .sheet(item: $router.sheet) { sheet in
            switch sheet {
            case .addFriend: AddFriendView()
            case .invite(let link): InviteView(link: link)
            case .addDevice(let code): AddDeviceView(code: code)
            case .newGroup: NewGroupView()
            case .newMoment: NewMomentView()
            }
        }
        .alert(isPresented: noticeShown, error: circle.notice.map(NoticeError.init)) {}
    }

    private var noticeShown: Binding<Bool> {
        Binding(get: { circle.notice != nil && router.sheet == nil }, set: { if !$0 { circle.notice = nil } })
    }
}
