import Foundation
import SwiftData
import Testing
@testable import Lexicon_Lengthen

@MainActor
struct WordSortOrderTests {
    @Test func sortsAlphabeticallyCaseInsensitively() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        let zebra = insertWord("zebra", pos: "noun", in: context)
        let apple = insertWord("Apple", pos: "noun", in: context)
        let berry = insertWord("berry", pos: "noun", in: context)
        try context.save()

        let sorted = WordSortOrder.alphabetical.sorted([zebra, apple, berry])
        #expect(sorted.map(\.spellingText) == ["Apple", "berry", "zebra"])
    }

    @Test func sortsByNewestUsingLexiconAddedDateThenCreatedAt() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        let older = insertWord("acorn", pos: "noun", in: context)
        let middle = insertWord("birch", pos: "noun", in: context)
        let newest = insertWord("cedar", pos: "noun", in: context)
        try context.save()

        let base = Date(timeIntervalSince1970: 1_700_000_000)
        let entries = [
            UserLexiconEntry(wordID: older.learningID, word: older, addedAt: base),
            UserLexiconEntry(wordID: middle.learningID, word: middle, addedAt: base.addingTimeInterval(60)),
            UserLexiconEntry(wordID: newest.learningID, word: newest, addedAt: base.addingTimeInterval(120))
        ]
        for entry in entries { context.insert(entry) }
        try context.save()

        let addedDates = WordSortOrder.addedDates(from: entries)
        let sorted = WordSortOrder.newest.sorted([older, middle, newest], addedDates: addedDates)
        #expect(sorted.map(\.spellingText) == ["cedar", "birch", "acorn"])
    }

    @Test func sortsByWordLengthShortestAndLongestWithAlphabeticalTieBreaker() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        let longWord = insertWord("ephemeral", pos: "adjective", in: context)
        let shortB = insertWord("owl", pos: "noun", in: context)
        let shortA = insertWord("ant", pos: "noun", in: context)
        let medium = insertWord("river", pos: "noun", in: context)
        try context.save()

        let shortest = WordSortOrder.lengthShortest.sorted([longWord, shortB, shortA, medium])
        #expect(shortest.map(\.spellingText) == ["ant", "owl", "river", "ephemeral"])

        let longest = WordSortOrder.lengthLongest.sorted([longWord, shortB, shortA, medium])
        #expect(longest.map(\.spellingText) == ["ephemeral", "river", "ant", "owl"])
    }

    @Test func randomSortIsStableForSameSeedAndChangesAcrossSeeds() throws {
        let container = try makeContainer()
        let context = ModelContext(container)

        let spellings = ["alpha", "bravo", "charlie", "delta", "echo", "foxtrot", "golf", "hotel"]
        let words = spellings.map { insertWord($0, pos: "noun", in: context) }
        try context.save()

        let run1 = WordSortOrder.random.sorted(words, randomSeed: 42).map(\.spellingText)
        let run2 = WordSortOrder.random.sorted(words, randomSeed: 42).map(\.spellingText)
        #expect(run1 == run2)
        #expect(Set(run1) == Set(spellings))

        let differentOrders = (1...5).map { seed in
            WordSortOrder.random.sorted(words, randomSeed: UInt64(seed)).map(\.spellingText)
        }
        #expect(Set(differentOrders).count > 1)
    }

    private func insertWord(_ text: String, pos: String, in context: ModelContext) -> Word {
        let spelling = Spelling(text: text)
        context.insert(spelling)
        let word = Word(spelling: spelling, partOfSpeech: pos)
        context.insert(word)
        return word
    }

    private func makeContainer() throws -> ModelContainer {
        let schema = Lexicon_LengthenApp.schema
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}
