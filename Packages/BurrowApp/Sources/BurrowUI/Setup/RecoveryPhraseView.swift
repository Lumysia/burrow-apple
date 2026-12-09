import SwiftUI

struct RecoveryPhraseView: View {
    var phrase: String
    var done: () -> Void
    @State private var saved = false

    private var words: [String] { phrase.split(whereSeparator: \.isWhitespace).map(String.init) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("These 24 words are the only way back to your identity if you lose every device. Write them on paper and keep them somewhere safe. Burrow shows them only now.")
                        .foregroundStyle(.secondary)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 10)], alignment: .leading, spacing: 10) {
                        ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                            HStack(spacing: 6) {
                                Text("\(index + 1)").monospacedDigit().foregroundStyle(.secondary)
                                Text(word).bold()
                            }
                            .padding(.vertical, 6)
                            .padding(.horizontal, 10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.fill.tertiary, in: .rect(cornerRadius: 10))
                        }
                    }
                    .textSelection(.enabled)
                    Toggle("I wrote the words down", isOn: $saved)
                }
                .padding(24)
            }
            .navigationTitle("Recovery Phrase")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", action: done).disabled(!saved)
                }
            }
        }
        .interactiveDismissDisabled()
        .presentationSizing(.form)
    }
}
