import SwiftUI
import SwiftData

struct DictionaryTab: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var width
    @Query(sort: \Spelling.textLowercase) private var spellings: [Spelling]
    @Query private var lexiconEntries: [UserLexiconEntry]

    @AppStorage("dictionarySortOrder") private var sortOrderRaw = WordSortOrder.alphabetical.rawValue
    @State private var randomSeed: UInt64 = UInt64.random(in: 1...UInt64.max)
    @State private var searchText = ""
    @State private var selectedWord: Word?
    @State private var showingAddWord = false
    @State private var showingTopics = false
    @State private var showingLibrary = false
    @State private var showingPreferences = false
    @State private var starterError: String?

    private var sortOrder: WordSortOrder {
        WordSortOrder(rawValue: sortOrderRaw) ?? .alphabetical
    }

    private var sortOrderBinding: Binding<WordSortOrder> {
        Binding(
            get: { sortOrder },
            set: { newValue in
                if newValue == .random {
                    randomSeed = UInt64.random(in: 1...UInt64.max)
                }
                sortOrderRaw = newValue.rawValue
            }
        )
    }

    private var words: [Word] {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        let members = LexiconWordService.lexiconWordIDs(from: lexiconEntries)
        let matching = spellings
            .filter { term.isEmpty || $0.text.localizedCaseInsensitiveContains(term) }
            .flatMap { $0.words.filter { members.contains($0.id) } }
        let addedDates = sortOrder == .newest ? WordSortOrder.addedDates(from: lexiconEntries) : [:]
        return sortOrder.sorted(matching, addedDates: addedDates, randomSeed: randomSeed)
    }

    var body: some View {
        Group {
            if width == .regular && !lexiconEntries.contains(where: { $0.word != nil }) {
                NavigationStack {
                    ScrollView {
                        welcome
                            .frame(maxWidth: 540)
                            .padding()
                            .frame(maxWidth: .infinity)
                    }
                    .scrollBounceBehavior(.basedOnSize)
                    .navigationTitle("Dictionary")
                    .toolbar { actions }
                }
            } else {
                dictionary
            }
        }
        .sheet(isPresented: $showingAddWord) {
            AddWordSheet(existingSpellings: spellings) { newWord in
                searchText = ""
                selectedWord = newWord
            }
        }
        .sheet(isPresented: $showingTopics) { TopicsView() }
        .sheet(isPresented: $showingLibrary) { DeviceWordLibraryView() }
        .sheet(isPresented: $showingPreferences) { DictionaryPreferencesView() }
        .onChange(of: lexiconEntries) {
            if let selectedWord, !LexiconWordService.isInLexicon(selectedWord, entries: lexiconEntries) {
                self.selectedWord = nil
            }
        }
    }

    @ToolbarContentBuilder private var actions: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            WordSortMenu(sortOrder: sortOrderBinding, randomSeed: $randomSeed)
            Button("Library", systemImage: "books.vertical") { showingLibrary = true }
            Button("Topics", systemImage: "tag") { showingTopics = true }
            Button("Preferences", systemImage: "gearshape") { showingPreferences = true }
        }
        ToolbarSpacer(.fixed, placement: .topBarTrailing)
        ToolbarItem(placement: .topBarTrailing) {
            Button("Add Word", systemImage: "plus") { showingAddWord = true }
                .buttonStyle(.glassProminent)
        }
    }

    private var dictionary: some View {
        NavigationSplitView {
            let results = words
            List(selection: $selectedWord) {
                if results.isEmpty && searchText.isEmpty {
                    welcome
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                } else {
                    Section {
                        ForEach(results) { word in
                            NavigationLink(value: word) {
                                VStack(alignment: .leading, spacing: 5) {
                                    ViewThatFits(in: .horizontal) {
                                        HStack(alignment: .firstTextBaseline) { title(for: word) }
                                        VStack(alignment: .leading) { title(for: word) }
                                    }
                                    if let meaning = word.primaryDefinition {
                                        Text(meaning.definitionText)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                }
                                .padding(.vertical, 6)
                            }
                            .accessibilityIdentifier("word-" + word.spellingText)
                        }
                    } header: {
                        if sortOrder != .alphabetical && !results.isEmpty {
                            HStack {
                                Label("Sorted by \(sortOrder.title)", systemImage: sortOrder.systemImage)
                                    .font(.caption.weight(.semibold))
                                    .textCase(nil)
                                Spacer()
                                if sortOrder == .random {
                                    Button("Shuffle", systemImage: "shuffle") {
                                        withAnimation(.snappy) {
                                            randomSeed = UInt64.random(in: 1...UInt64.max)
                                        }
                                    }
                                    .font(.caption.weight(.semibold))
                                    .textCase(nil)
                                }
                            }
                        }
                    }
                }
            }
            .overlay {
                if results.isEmpty && !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                }
            }
            .navigationTitle("Dictionary")
            .searchable(text: $searchText, prompt: "Search words")
            .toolbar { actions }
        } detail: {
            if let word = selectedWord, word.modelContext != nil {
                WordDetailView(word: word).id(word.id)
            } else {
                ContentUnavailableView("Select a Word", systemImage: "book",
                    description: Text("Explore its sounds, meaning and spelling."))
            }
        }
    }

    @ViewBuilder private func title(for word: Word) -> some View {
        Text(word.spellingText)
            .font(.system(.title3, design: .rounded, weight: .bold))
        Text(word.partOfSpeech)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.tint)
        if sortOrder.isLengthSort {
            let count = WordSortOrder.effectiveLength(of: word)
            Text("\(count) \(count == 1 ? "letter" : "letters")")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private var welcome: some View {
        VStack(spacing: 20) {
            HStack(alignment: .bottom, spacing: 4) {
                Image(systemName: "leaf.fill").foregroundStyle(.teal).rotationEffect(.degrees(-18))
                Image(systemName: "bird.fill").foregroundStyle(.indigo.gradient).font(.largeTitle)
                Image(systemName: "music.note").foregroundStyle(.teal).offset(y: -19)
            }
            .font(.title2)
            .padding(.top, 16)
            .imageScale(.large)
            .accessibilityHidden(true)
            VStack(spacing: 8) {
                Text("The bird sings.")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                Text("Start with 12 nature words. Hear each sound, practice spelling and build your first sentence.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            Button {
                do {
                    try StarterWords.add(to: modelContext)
                } catch {
                    starterError = error.localizedDescription
                }
            } label: {
                Text("Try Starter Words")
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.30, green: 0.29, blue: 0.76))
            .controlSize(.large)
            if let starterError { Text(starterError).foregroundStyle(.red) }
            Button("Add My Own Word", systemImage: "plus") { showingAddWord = true }
                .buttonStyle(.borderless)
            if !spellings.isEmpty {
                Button("Open Library", systemImage: "books.vertical") { showingLibrary = true }
                    .buttonStyle(.borderless)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [.teal.opacity(0.14), .indigo.opacity(0.06)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: .rect(cornerRadius: 28))
    }
}
