import Foundation
import BurrowModel

extension Look {
    public static let burrow = Look(
        scheme: "burrow",
        fields: Fields(nickname: "circle.nickname", favorite: "circle.favorite", formerAnimal: "circle.preset", formerColor: "circle.color"),
        presets: animals,
        backgrounds: [
            "#F7C8C8", "#F9D9B5", "#F6ECB0", "#CDEBC0", "#B9E4DD", "#BFDDF5",
            "#CBD3F7", "#E0CDF5", "#F3CCE6", "#E3DCD3", "#D2D8DD", "#FFFFFF"
        ],
        rings: ringColours.map(\.hex),
        madeUpName: {
            let animal = animals.randomElement()?.name ?? "Fox"
            return ("\(moods.randomElement() ?? "Quiet") \(animal)", animal)
        }
    )

    private static let animals = [
        Preset("Fox", "🦊"), Preset("Rabbit", "🐰"), Preset("Owl", "🦉"), Preset("Hedgehog", "🦔"),
        Preset("Otter", "🦦"), Preset("Badger", "🦡"), Preset("Squirrel", "🐿️"), Preset("Mouse", "🐭"),
        Preset("Bear", "🐻"), Preset("Cat", "🐱"), Preset("Dog", "🐶"), Preset("Panda", "🐼"),
        Preset("Koala", "🐨"), Preset("Frog", "🐸"), Preset("Penguin", "🐧"), Preset("Turtle", "🐢"),
        Preset("Bee", "🐝"), Preset("Butterfly", "🦋"), Preset("Snail", "🐌"), Preset("Whale", "🐳"),
        Preset("Octopus", "🐙"), Preset("Duck", "🦆"), Preset("Chick", "🐥"), Preset("Unicorn", "🦄")
    ]

    static let ringColours: [(name: LocalizedStringResource, hex: String)] = [
        ("Red", "#FF6B6B"), ("Orange", "#FFB347"), ("Yellow", "#FFD93D"), ("Green", "#6BCB77"),
        ("Blue", "#4D96FF"), ("Purple", "#9B5DE5"), ("Pink", "#F15BB5"), ("Cyan", "#00BBF9")
    ]

    private static let moods = ["Quiet", "Sunny", "Gentle", "Brave", "Sleepy", "Curious", "Merry", "Cozy", "Lucky", "Swift"]
}
