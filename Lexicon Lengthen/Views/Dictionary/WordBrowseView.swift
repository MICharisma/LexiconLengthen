//
//  WordBrowseView.swift
//  Lexicon Lengthen
//
//  Created by Mike Schwab on 1/18/26.
//

import SwiftUI

struct WordBrowseView: View {
    let words: [Word]
    let addedDates: [Word.ID: Date]
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var audioManager: AudioManager

    @State private var sortOrder: WordSortOrder = .alphabetical
    @State private var randomSeed: UInt64 = UInt64.random(in: 1...UInt64.max)
    @State private var useUppercase = false
    @State private var currentWordID: String?

    init(words: [Word], addedDates: [Word.ID: Date] = [:]) {
        self.words = words
        self.addedDates = addedDates
    }

    private var activeOrder: [Word] {
        sortOrder.sorted(words, addedDates: addedDates, randomSeed: randomSeed)
    }

    private var currentIndex: Int {
        activeOrder.firstIndex { $0.learningID == currentWordID } ?? 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                let ordered = activeOrder
                if !ordered.isEmpty {
                    let word = ordered[min(currentIndex, ordered.count - 1)]
                    VStack(spacing: 24) {
                        Text("\(min(currentIndex, ordered.count - 1) + 1) of \(ordered.count)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        VStack(spacing: 16) {
                            Text(useUppercase ? word.spellingText.uppercased() : word.spellingText.lowercased())
                                .font(.system(.largeTitle, design: .rounded, weight: .bold))
                                .multilineTextAlignment(.center)
                            HStack(spacing: 8) {
                                Text(word.partOfSpeech)
                                if sortOrder.isLengthSort {
                                    let count = WordSortOrder.effectiveLength(of: word)
                                    Text("· \(count) \(count == 1 ? "letter" : "letters")")
                                        .monospacedDigit()
                                }
                            }
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            PronunciationButtons(text: word.spellingText, ipa: word.pronunciations.first?.ipaTranscription)
                                .buttonStyle(.bordered)
                                .controlSize(.large)
                            NavigationLink("Word Details") {
                                WordDetailView(word: word)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(24)
                        .background(.indigo.opacity(0.08), in: .rect(cornerRadius: 24))

                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 16) { controls }
                            VStack(spacing: 12) { controls }
                        }
                        .controlSize(.large)
                        .disabled(ordered.count < 2)

                        HStack(spacing: 12) {
                            Menu {
                                Picker("Sort By", selection: $sortOrder) {
                                    ForEach(WordSortOrder.allCases) { option in
                                        Label(option.title, systemImage: option.systemImage)
                                            .tag(option)
                                    }
                                }
                            } label: {
                                Label(sortOrder.title, systemImage: sortOrder.systemImage)
                            }
                            .buttonStyle(.bordered)
                            .onChange(of: sortOrder) { _, newOrder in
                                if newOrder == .random {
                                    randomSeed = UInt64.random(in: 1...UInt64.max)
                                }
                                currentWordID = word.learningID
                            }

                            if sortOrder == .random {
                                Button("Shuffle", systemImage: "shuffle") {
                                    randomSeed = UInt64.random(in: 1...UInt64.max)
                                    currentWordID = activeOrder.first?.learningID
                                }
                                .buttonStyle(.bordered)
                            }

                            Button(useUppercase ? "Lowercase" : "Uppercase") {
                                useUppercase.toggle()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                    .tint(.indigo)
                    .frame(maxWidth: 540)
                    .padding()
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Browse Words")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onDisappear { audioManager.stopPlayback() }
        }
    }

    @ViewBuilder
    private var controls: some View {
        Button("Previous", systemImage: "chevron.left") { move(by: -1) }
            .buttonStyle(.bordered)
        Button("Next", systemImage: "chevron.right") { move(by: 1) }
            .buttonStyle(.borderedProminent)
    }

    private func move(by step: Int) {
        audioManager.stopPlayback()
        let ordered = activeOrder
        guard !ordered.isEmpty else { return }
        let index = (currentIndex + step + ordered.count) % ordered.count
        currentWordID = ordered[index].learningID
    }
}
