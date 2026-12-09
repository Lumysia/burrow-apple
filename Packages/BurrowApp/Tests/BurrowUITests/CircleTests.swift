import Foundation
import Testing
import BurrowKit
import BurrowModel
@testable import BurrowUI

@MainActor
struct CircleTests {
    let ana = Person(id: "ana", username: "Ana")
    let bo = Person(id: "bo", username: "Bo")

    func circle() -> FriendsCircle {
        FriendsCircle(look: .burrow, showing: Person(id: "me", username: "Me"), list: FriendList(friends: [ana, bo]))
    }

    func message(from author: String, mine: Bool = false, text: String = "hello", mimes: [String] = []) -> InboxEntry {
        InboxEntry(seq: 1, id: Data([1]), kind: .direct, author: author, mine: mine, sent: 1_765_000_000_000, received: 1_765_000_000_000,
                   text: text, replyTo: nil,
                   attachments: mimes.map { Attachment(hash: Data([2]), key: Data([3]), size: 10, name: "f", mime: $0) },
                   delivered: true, edited: nil, retracted: false, held: false)
    }

    @Test func aMessageFromAFriendAlertsWithTheirName() {
        let alert = circle().alert(for: .message(person: "ana", entry: message(from: "ana"), muted: false))
        #expect(alert == CircleAlert(kind: .message, conversation: "ana", title: "Ana", body: "hello"))
    }

    @Test func ownMutedAndOnScreenMessagesStayQuiet() {
        let circle = circle()
        #expect(circle.alert(for: .message(person: "ana", entry: message(from: "me", mine: true), muted: false)) == nil)
        #expect(circle.alert(for: .message(person: "ana", entry: message(from: "ana"), muted: true)) == nil)
        circle.show("ana")
        #expect(circle.alert(for: .message(person: "ana", entry: message(from: "ana"), muted: false)) == nil)
        #expect(circle.alert(for: .message(person: "bo", entry: message(from: "bo"), muted: false)) != nil)
        circle.active = false
        #expect(circle.alert(for: .message(person: "ana", entry: message(from: "ana"), muted: false)) != nil, "a chat on screen in the background still alerts")
    }

    @Test func aConversationStaysVisibleWhileAnyWindowShowsIt() {
        let circle = circle()
        circle.show("ana")
        circle.show("ana")
        circle.hide("ana")
        #expect(circle.visible["ana"] == 1)
        circle.hide("ana")
        #expect(circle.visible["ana"] == nil)
    }

    @Test func attachmentsAreNamedByKindWhenThereIsNoText() {
        #expect(FriendsCircle.preview(text: "  hi ", attachments: ["image/png"]) == "hi")
        #expect(FriendsCircle.preview(text: "", attachments: ["image/png"]) == "Photo")
        #expect(FriendsCircle.preview(text: "", attachments: ["video/mp4"]) == "Video")
        #expect(FriendsCircle.preview(text: "", attachments: ["application/zip"]) == "File")
        #expect(FriendsCircle.preview(text: "", attachments: ["image/png", "image/png"]) == "2 files")
    }

    @Test func aFriendsNewMomentAlertsButOneOfMineDoesNot() {
        func moment(owner: String, mine: Bool) -> MomentInfo {
            MomentInfo(moment: Data([7]), owner: owner, mine: mine, sent: 1_765_000_000_000, text: "", attachments: [], group: nil,
                       comments: [], likes: [])
        }
        let alert = circle().alert(for: .moment(moment: moment(owner: "bo", mine: false)))
        #expect(alert?.kind == .moment)
        #expect(alert?.title == "Bo")
        #expect(alert?.body == "Shared a moment.")
        #expect(circle().alert(for: .moment(moment: moment(owner: "me", mine: true))) == nil)
    }

    @Test func aRequestAlertsWithoutOpeningAChat() {
        let alert = circle().alert(for: .request(person: "cy", name: "Cy"))
        #expect(alert?.kind == .request)
        #expect(alert?.conversation == nil)
    }
}
