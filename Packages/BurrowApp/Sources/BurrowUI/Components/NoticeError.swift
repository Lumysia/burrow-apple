import Foundation
import BurrowModel

struct NoticeError: LocalizedError {
    var notice: Notice

    init(_ notice: Notice) { self.notice = notice }

    var errorDescription: String? {
        switch notice {
        case .unreachable: String(localized: "Nobody could be reached right now. Try again in a moment.")
        case .notAnInvite: String(localized: "That is not an invite link.")
        case .ownInvite: String(localized: "That is your own code.")
        case .codeNotFound: String(localized: "Nobody has that friend code.")
        case .notACode: String(localized: "A friend code has 16 letters and digits.")
        case .alreadyFriends: String(localized: "You are already friends.")
        default: notice.reason ?? String(localized: "Something went wrong.")
        }
    }
}
