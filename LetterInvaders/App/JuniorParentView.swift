import SwiftUI

struct JuniorParentView: View {
    @ObservedObject var model: JuniorModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var words = ""
    @State private var level: JuniorMathsLevel = .within10
    @State private var error: String?
    @State private var voiceID = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Narrator") {
                    if let voices = model.voiceOptions {
                        Picker("Voice", selection: $voiceID) {
                            Text("Automatic").tag("")
                            if !voiceID.isEmpty && !voices.contains(where: { $0.id == voiceID }) {
                                Text("Previous voice unavailable").tag(voiceID)
                            }
                            ForEach(voices) { voice in Text(voice.label).tag(voice.id) }
                        }.accessibilityIdentifier("juniorNarrator")
                        if voiceID.isEmpty, let recommended = voices.first {
                            Text("Using \(recommended.label)").font(.footnote).foregroundStyle(.secondary)
                        }
                    } else {
                        ProgressView("Looking for voices…")
                    }
                    Button { model.previewVoice(voiceID) } label: {
                        Label("Preview narrator", systemImage: "speaker.wave.2")
                    }.disabled(model.voiceOptions == nil).accessibilityIdentifier("previewNarrator")
                    Text("Automatic picks the highest quality English voice available. For more voices, open iPad Settings → Accessibility → Read & Speak → Voices. On older versions, look for Spoken Content.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("School spelling words") {
                    Text("Enter one word per line, or separate words with commas. Leave blank to use the starter pack. Up to 30 words, 2–12 English letters each.")
                        .font(.footnote).foregroundStyle(.secondary)
                    TextEditor(text: $words).frame(minHeight: 140)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityLabel("Weekly spelling words").accessibilityIdentifier("schoolWords")
                    Text("Preview unusual words with Listen again. Device pronunciation can vary. This first version supports English words without spaces or punctuation.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section("Maths practice") {
                    Picker("Number range", selection: $level) {
                        ForEach(JuniorMathsLevel.allCases) { level in Text(level.title).tag(level) }
                    }.pickerStyle(.segmented)
                    Text("Both ranges practise addition and subtraction. Start where your child feels comfortable. Changes apply to the next mission.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                if let error { Section { Text(error).foregroundStyle(.orange) } }
                Section("Practice progress") {
                    LabeledContent("Missions finished", value: "\(model.progress.completedLessons)")
                    Text("Independent means a correct first submission without a clue. A retry or clue is recorded as supported practice. These counts are not a school assessment or a mastery score.")
                        .font(.footnote).foregroundStyle(.secondary)
                    ForEach(model.progress.recent) { summary in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(summary.subject.title).font(.headline)
                            Text("\(summary.independent) independent · \(summary.supported) with support").font(.subheadline)
                        }
                    }
                }
                let review = model.progress.records.values.filter(\.needsPractice).sorted { $0.label < $1.label }
                if !review.isEmpty {
                    Section("Worth another try") {
                        Text(review.prefix(12).map(\.label).joined(separator: " · "))
                        Text("Upcoming missions revisit up to two items that needed help, when they are still in the selected word list or maths range.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
                Section {
                    Text("Progress stays on this device. There are no accounts, ads, purchases or online leaderboards in Junior Academy. Missions are untimed, and every question can be completed with help.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Grown-ups").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        do {
                            try model.updateSettings(words: words, level: level, voiceID: voiceID)
                            if let notice = model.notice { error = notice } else { dismiss() }
                        } catch { self.error = error.localizedDescription }
                    }.accessibilityIdentifier("saveJuniorSettings")
                }
            }
            .onAppear {
                words = model.progress.customWords.joined(separator: "\n")
                level = model.progress.mathsLevel
                voiceID = model.savedVoiceID
                model.refreshVoices()
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { model.refreshVoices() }
                else { model.stopSpeaking() }
            }
            .onDisappear { model.stopSpeaking() }
        }
    }
}
