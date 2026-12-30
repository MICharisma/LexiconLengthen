import SwiftUI

struct WordSortMenu: View {
    @Binding var sortOrder: WordSortOrder
    @Binding var randomSeed: UInt64

    var body: some View {
        Menu {
            Picker("Sort By", selection: $sortOrder) {
                ForEach(WordSortOrder.allCases) { option in
                    Label(option.title, systemImage: option.systemImage)
                        .tag(option)
                }
            }

            if sortOrder == .random {
                Divider()
                Button("Shuffle Again", systemImage: "shuffle") {
                    randomSeed = UInt64.random(in: 1...UInt64.max)
                }
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down")
                .symbolVariant(sortOrder == .alphabetical ? .none : .circle.fill)
        }
        .accessibilityLabel("Sort words: \(sortOrder.title)")
    }
}
