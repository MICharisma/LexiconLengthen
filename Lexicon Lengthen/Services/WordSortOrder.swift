import Foundation
import SwiftData

enum WordSortOrder: String, CaseIterable, Identifiable, Sendable {
    case alphabetical
    case newest
    case lengthShortest
    case lengthLongest
    case random

    var id: String { rawValue }

    var title: String {
        switch self {
        case .alphabetical: "Alphabetical"
        case .newest: "Newest"
        case .lengthShortest: "Shortest First"
        case .lengthLongest: "Longest First"
        case .random: "Random"
        }
    }

    var shortLabel: String {
        switch self {
        case .alphabetical: "A–Z"
        case .newest: "Newest"
        case .lengthShortest: "Shortest"
        case .lengthLongest: "Longest"
        case .random: "Random"
        }
    }

    var systemImage: String {
        switch self {
        case .alphabetical: "textformat.abc"
        case .newest: "clock"
        case .lengthShortest: "text.alignleft"
        case .lengthLongest: "text.justify"
        case .random: "shuffle"
        }
    }

    var isLengthSort: Bool {
        self == .lengthShortest || self == .lengthLongest
    }

    /// Maps each word's ID to its most recent lexicon `addedAt` date.
    static func addedDates(from entries: [UserLexiconEntry]) -> [Word.ID: Date] {
        var map: [Word.ID: Date] = [:]
        map.reserveCapacity(entries.count)
        for entry in entries {
            guard let wordID = entry.word?.id else { continue }
            if let existing = map[wordID] {
                if entry.addedAt > existing {
                    map[wordID] = entry.addedAt
                }
            } else {
                map[wordID] = entry.addedAt
            }
        }
        return map
    }

    /// Sorts words according to this sort order.
    /// - Parameters:
    ///   - words: The words to sort.
    ///   - addedDates: Optional lookup of lexicon `addedAt` timestamps (falls back to `word.createdAt`).
    ///   - randomSeed: Seed driving deterministic `.random` ordering so SwiftUI re-renders stay stable until reshuffled.
    func sorted(
        _ words: [Word],
        addedDates: [Word.ID: Date] = [:],
        randomSeed: UInt64 = 0
    ) -> [Word] {
        switch self {
        case .alphabetical:
            return words.sorted { Self.alphabeticalAscending($0, $1) }

        case .newest:
            return words.sorted { lhs, rhs in
                let lhsDate = addedDates[lhs.id] ?? lhs.createdAt
                let rhsDate = addedDates[rhs.id] ?? rhs.createdAt
                if lhsDate != rhsDate {
                    return lhsDate > rhsDate
                }
                return Self.alphabeticalAscending(lhs, rhs)
            }

        case .lengthShortest:
            return words.sorted { lhs, rhs in
                let lhsLength = Self.effectiveLength(of: lhs)
                let rhsLength = Self.effectiveLength(of: rhs)
                if lhsLength != rhsLength {
                    return lhsLength < rhsLength
                }
                return Self.alphabeticalAscending(lhs, rhs)
            }

        case .lengthLongest:
            return words.sorted { lhs, rhs in
                let lhsLength = Self.effectiveLength(of: lhs)
                let rhsLength = Self.effectiveLength(of: rhs)
                if lhsLength != rhsLength {
                    return lhsLength > rhsLength
                }
                return Self.alphabeticalAscending(lhs, rhs)
            }

        case .random:
            return words.sorted { lhs, rhs in
                let lhsKey = Self.randomSortKey(for: lhs, seed: randomSeed)
                let rhsKey = Self.randomSortKey(for: rhs, seed: randomSeed)
                if lhsKey != rhsKey {
                    return lhsKey < rhsKey
                }
                return Self.alphabeticalAscending(lhs, rhs)
            }
        }
    }

    static func effectiveLength(of word: Word) -> Int {
        let count = word.letterCount
        if count > 0 { return count }
        return word.spellingText.filter(\.isLetter).count
    }

    private static func alphabeticalAscending(_ lhs: Word, _ rhs: Word) -> Bool {
        let spellingOrder = lhs.spellingText.localizedCaseInsensitiveCompare(rhs.spellingText)
        if spellingOrder != .orderedSame {
            return spellingOrder == .orderedAscending
        }
        let posOrder = lhs.partOfSpeech.localizedCaseInsensitiveCompare(rhs.partOfSpeech)
        if posOrder != .orderedSame {
            return posOrder == .orderedAscending
        }
        return lhs.learningID < rhs.learningID
    }

    /// Deterministic SplitMix64 hash combining `seed` and the word's stable identity.
    private static func randomSortKey(for word: Word, seed: UInt64) -> UInt64 {
        let keyString = word.learningID.isEmpty ? "\(word.spellingText)|\(word.partOfSpeech)" : word.learningID
        var hash: UInt64 = 0xcbf29ce484222325 ^ seed
        for byte in keyString.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x100000001b3
        }
        // Final SplitMix64 avalanche for uniform distribution across nearby seeds.
        var z = hash &+ 0x9e3779b97f4a7c15
        z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9
        z = (z ^ (z >> 27)) &* 0x94d049bb133111eb
        return z ^ (z >> 31)
    }
}
