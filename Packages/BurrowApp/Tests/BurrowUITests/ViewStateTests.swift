import Foundation
import Testing
import BurrowModel
@testable import BurrowUI

@MainActor
struct ViewStateTests {
    @Test func aDraftHoldsAtMostSixteenFiles() throws {
        var draft = Draft()
        let files = try (0..<20).map { try Staging.write(Data([UInt8($0)]), name: "f\($0).bin") }
        draft.add(files)
        #expect(draft.files.count == Draft.filesPerMessage)
        #expect(!FileManager.default.fileExists(atPath: files[19].path), "files that did not fit are not left behind")
        Staging.remove(draft.files)
        #expect(!FileManager.default.fileExists(atPath: files[0].path))
    }

    @Test func editingAMessageStartsFromItsText() {
        var draft = Draft(text: "half written")
        let message = ChatMessage(id: "m", seq: 1, author: "me", mine: true, sent: Date(), text: "sent text")
        draft.edit(message)
        #expect(draft.text == "sent text")
        #expect(draft.editing == message)
        #expect(!draft.isEmpty)
        #expect(Draft(text: " \n ").isEmpty)
    }

    @Test func replyingKeepsTheDraftAndStopsEditing() {
        let mine = ChatMessage(id: "a", seq: 1, author: "me", mine: true, sent: Date(), text: "mine")
        let theirs = ChatMessage(id: "b", seq: 2, author: "ana", mine: false, sent: Date(), text: "theirs")
        var draft = Draft()
        draft.edit(mine)
        draft.text = "an answer"
        draft.reply(to: theirs)
        #expect(draft.editing == nil)
        #expect(draft.replying == theirs)
        #expect(draft.text == "an answer")
    }

    @Test func linksOpenTheRightSheet() {
        let router = Router()
        router.open(URL(string: "burrow://friend/abc/def/ghi")!)
        #expect(router.sheet == .invite("burrow://friend/abc/def/ghi"))
        router.open(URL(string: "burrow://link/code/addr")!)
        #expect(router.sheet == .addDevice("burrow://link/code/addr"))
        router.sheet = nil
        router.open(URL(string: "https://example.org")!)
        #expect(router.sheet == nil)
    }

    @Test func showingAChatSwitchesToIt() {
        let router = Router()
        router.tab = .me
        router.showChat("group-1")
        #expect(router.tab == .chats)
        #expect(router.conversation == "group-1")
    }

    @Test func searchFindsFriendsGroupsAndMessages() {
        var ana = Person(id: "ana", username: "Ana")
        ana.nickname = "Annie"
        let circle = FriendsCircle(look: .burrow, showing: Person(id: "me", username: "Me"), list: FriendList(friends: [ana]))
        let hello = ChatMessage(id: "1", seq: 1, author: "ana", mine: false, sent: Date(), text: "Picnic on Sunday?")
        circle.showSample(chats: ["ana": [hello]], conversations: [],
                          groups: [ChatGroup(id: "g", conversation: "group-g", name: "Picnic crew", role: .member, members: 3)])
        let results = SearchResults("picnic", in: circle)
        #expect(results.groups.map(\.id) == ["g"])
        #expect(results.messages.map(\.message.id) == ["1"])
        #expect(SearchResults("annie", in: circle).people.map(\.id) == ["ana"])
        #expect(SearchResults("ana", in: circle).people.map(\.id) == ["ana"], "the friend's own name finds them too")
        #expect(SearchResults("  ", in: circle).people.isEmpty)
    }

    @Test func theLookOffersEveryAnimalItNames() {
        let look = Look.burrow
        for _ in 0..<20 {
            let made = look.madeUpName()
            #expect(look.emoji(made.preset) != nil)
            #expect(made.name.hasSuffix(made.preset))
        }
        #expect(look.rings == Look.ringColours.map(\.hex))
        #expect(look.backgrounds.allSatisfy { Look.background($0) != nil })
    }

    @Test func everyNoticeSaysSomething() {
        for notice in [Notice.unreachable, .notAnInvite, .ownInvite, .codeNotFound, .notACode, .alreadyFriends, .failed("boom")] {
            #expect(!(NoticeError(notice).errorDescription ?? "").isEmpty)
        }
        #expect(NoticeError(.failed("boom")).errorDescription == "boom")
    }
}
