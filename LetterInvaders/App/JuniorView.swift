import SwiftUI

struct JuniorView: View {
    @StateObject private var model = JuniorModel()
    @StateObject private var input = JuniorInputController()
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var completedAnimation: UUID?
    @State private var showingParents = false
    let closeAcademy: () -> Void
    @Environment(\.externalKeyboardConnected) private var externalKeyboardConnected
    @State private var showTouchKeys = false
    @State private var paint: JuniorPaint = .rainbow
    private var usesTouchKeys: Bool { !externalKeyboardConnected || showTouchKeys }
    @State private var replacingWith: JuniorSubject?

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 22) {
                    topBar
                    if model.inMission, let session = model.session {
                        if session.isFinished && (reduceMotion || completedAnimation == session.id) { result }
                        else {
                            missionScene(session, height: geometry.size.height)
                            question(session)
                        }
                    } else { home }
                    if let notice = model.notice {
                        VStack(spacing: 8) {
                            Text(notice).font(.footnote).foregroundStyle(JuniorPalette.cream)
                            Button("Try saving again") { model.save() }.buttonStyle(.bordered)
                        }.padding().background(JuniorPalette.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
                .padding(24).frame(maxWidth: 1100).frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.never)
        }
        .background(JuniorPalette.navy.ignoresSafeArea())
        .foregroundStyle(.white)
        .tint(JuniorPalette.mint)
        .sheet(isPresented: $showingParents) { JuniorParentView(model: model) }
        .task(id: model.inMission && model.session?.isFinished == true ? model.session?.id : nil) {
            guard model.inMission, let session = model.session, session.isFinished else { return }
            try? await Task.sleep(for: .milliseconds(700))
            guard !Task.isCancelled else { return }
            completedAnimation = session.id
        }
        .onChange(of: externalKeyboardConnected) { _, _ in showTouchKeys = false }
        .confirmationDialog("Start a new mission?", isPresented: Binding(get: { replacingWith != nil }, set: { if !$0 { replacingWith = nil } }), titleVisibility: .visible) {
            if let subject = replacingWith {
                Button("Start \(subject.title)") { startMission(subject); replacingWith = nil }
            }
        } message: { Text("Your unfinished mission will be replaced. Completed missions are kept.") }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { model.stopSpeaking(); model.save() }
        }
        .onDisappear { model.stopSpeaking(); model.save() }
    }

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("LETTER INVADERS").font(.system(size: 10, weight: .heavy, design: .rounded)).tracking(2).foregroundStyle(JuniorPalette.mint)
                Text("Junior Academy").font(.system(.title2, design: .rounded, weight: .bold))
            }
            Spacer()
            if model.inMission {
                if externalKeyboardConnected {
                    Button { showTouchKeys.toggle() } label: {
                        Image(systemName: "keyboard").frame(minWidth: 44, minHeight: 44)
                    }.accessibilityLabel(showTouchKeys ? "Hide touch keyboard" : "Show touch keyboard")
                }
                Button { model.home() } label: { Label("Finish later", systemImage: "house") }
                    .buttonStyle(.bordered).accessibilityIdentifier("juniorHome")
            } else {
                Button { model.stopSpeaking(); showingParents = true } label: { Label("Grown-ups", systemImage: "gearshape.fill").font(.subheadline.bold()).frame(minHeight: 48) }
                    .accessibilityLabel("Grown-ups: word list and progress").accessibilityIdentifier("juniorParents")
            }
        }
    }
    private var home: some View {
        VStack(alignment: .leading, spacing: 22) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Choose your world").font(.system(size: 36, weight: .heavy, design: .rounded))
                Text("Six moving targets. Take as long as you need.")
                    .font(.body).foregroundStyle(JuniorPalette.muted)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150))], spacing: 12) {
                ForEach(JuniorTheme.allCases) { theme in
                    Button { model.chooseTheme(theme) } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Image(systemName: theme.symbol).font(.title).foregroundStyle(JuniorPalette.cream)
                                Spacer()
                                if theme == model.theme { Image(systemName: "checkmark.circle.fill").foregroundStyle(JuniorPalette.mint) }
                            }
                            Text(theme.title).font(.system(.headline, design: .rounded))
                        }.padding(18).frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
                            .background(theme == model.theme ? JuniorPalette.mint.opacity(0.12) : JuniorPalette.card, in: RoundedRectangle(cornerRadius: 18))
                            .overlay(RoundedRectangle(cornerRadius: 18).stroke(theme == model.theme ? JuniorPalette.mint : .clear, lineWidth: 2))
                    }.buttonStyle(.plain).hoverEffect(.lift)
                        .accessibilityAddTraits(theme == model.theme ? .isSelected : [])
                        .accessibilityIdentifier("theme_\(theme.rawValue)")
                }
            }
            JuniorScene(theme: model.theme, completed: 6, showMascot: true).frame(height: 170).accessibilityLabel("\(model.theme.title) preview")
            Text(model.theme.invitation).font(.system(.headline, design: .rounded)).foregroundStyle(JuniorPalette.cream)
            if let session = model.session, !session.isFinished {
                Button { model.resume() } label: {
                    Label("Continue \(session.subject.title) · \(session.answers.count)/6", systemImage: "play.circle.fill")
                        .frame(maxWidth: .infinity).padding(18)
                }.buttonStyle(JuniorActionStyle(primary: true)).accessibilityIdentifier("juniorContinue")
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 14) { subjectCard(.spelling); subjectCard(.maths) }
                VStack(spacing: 14) { subjectCard(.spelling); subjectCard(.maths) }
            }
            HStack {
                Label("\(model.progress.completedLessons) missions finished", systemImage: "star.fill")
                    .font(.footnote).foregroundStyle(JuniorPalette.cream)
                Spacer()
                Button("Typing arcade") { model.stopSpeaking(); closeAcademy() }
                    .font(.footnote).buttonStyle(.bordered).accessibilityIdentifier("originalArcade")
            }
        }
    }
    private func startMission(_ subject: JuniorSubject) {
        paint = .rainbow
        model.start(subject)
    }

    private func subjectCard(_ subject: JuniorSubject) -> some View {
        Button {
            if let session = model.session, !session.isFinished { replacingWith = subject }
            else { startMission(subject) }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: subject == .spelling ? "speaker.wave.2.fill" : "plus.forwardslash.minus")
                    .font(.title).foregroundStyle(JuniorPalette.mint)
                VStack(alignment: .leading, spacing: 5) {
                    Text(subject.title).font(.system(.title3, design: .rounded, weight: .bold))
                    Text(subject == .spelling ? (model.progress.customWords.isEmpty ? "Listen, spell and explore" : "Your school spelling words") : "Add and subtract · to \(model.progress.mathsLevel.rawValue)")
                        .font(.subheadline).foregroundStyle(JuniorPalette.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
            }.padding(22).frame(minWidth: 260, maxWidth: .infinity, minHeight: 100, alignment: .leading)
        }.buttonStyle(JuniorActionStyle(primary: false)).accessibilityIdentifier("start_\(subject.rawValue)")
    }
    private func missionScene(_ session: JuniorSession, height: CGFloat) -> some View {
        let questionNumber = session.answers.count + (session.solved ? 0 : 1)
        return VStack(spacing: 10) {
            HStack {
                Label(session.subject.title, systemImage: model.theme.symbol)
                    .font(.system(.headline, design: .monospaced)).foregroundStyle(JuniorPalette.mint)
                Spacer()
                Text("\(session.answers.count) / 6").monospacedDigit().foregroundStyle(JuniorPalette.mint)
            }
            if let task = session.current {
                JuniorCombatField(theme: model.theme, task: task, cleared: session.answers.count, solved: session.solved)
                    .id("\(session.id)-\(questionNumber)-\(model.theme.rawValue)")
                    .frame(height: min(340, max(195, height * (usesTouchKeys ? 0.31 : 0.44))))
            }
            HStack {
                Text(model.theme.title).font(.subheadline.weight(.semibold))
                Spacer()
                Button { model.speakPrompt() } label: { Label("Listen again", systemImage: "speaker.wave.2.fill").padding(.vertical, 3) }
                    .buttonStyle(.bordered).accessibilityIdentifier("juniorListen")
            }
        }
    }
    private func question(_ session: JuniorSession) -> some View {
        VStack(spacing: 12) {
            if let task = session.current {
                JuniorAnswerField(text: Binding(get: { model.session?.text ?? "" }, set: { model.edit($0) }),
                                  subject: session.subject,
                                  active: scenePhase == .active && !showingParents,
                                  editable: !session.solved,
                                  onSubmit: {
                                      guard model.session?.isFinished == false else { return }
                                      if model.session?.solved == true { model.next() }
                                      else { model.submit() }
                                  }, controller: input)
                    .frame(height: 65).padding(.horizontal, 12)
                    .background(JuniorPalette.navy, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(session.solved ? JuniorPalette.mint : .white.opacity(0.25), lineWidth: 2))
                if !model.feedback.isEmpty {
                    Text(model.feedback).font(.system(.body, design: .rounded, weight: .semibold))
                        .foregroundStyle(session.solved ? JuniorPalette.mint : JuniorPalette.cream)
                        .multilineTextAlignment(.center).accessibilityIdentifier("juniorFeedback")
                }
                if let hint = session.hint, !session.solved {
                    VStack(spacing: 12) {
                        Text(hint).font(.body).multilineTextAlignment(.center)
                        if session.subject == .maths && session.hintLevel == 1 { mathCounters(task) }
                    }.padding(16).frame(maxWidth: .infinity)
                        .background(JuniorPalette.cream.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
                }
                if session.solved && !session.isFinished {
                    Button { model.next() } label: { Label("Next question", systemImage: "arrow.right").frame(maxWidth: .infinity).padding(18) }
                        .buttonStyle(JuniorActionStyle(primary: true))
                        .accessibilityIdentifier("juniorNext")
                } else if !session.solved {
                    if usesTouchKeys { keyboard(session.subject) }
                    HStack(spacing: 12) {
                        Button { model.hint() } label: {
                            Label(session.hintLevel == 0 ? "A clue, please" : "Show me", systemImage: "lightbulb")
                                .frame(maxWidth: .infinity, minHeight: 48)
                        }.buttonStyle(.bordered).disabled(session.hintLevel >= 2).accessibilityIdentifier("juniorHint")
                        Button { model.submit() } label: { Label("Fire", systemImage: "scope").frame(maxWidth: .infinity, minHeight: 48) }
                            .buttonStyle(JuniorActionStyle(primary: true)).disabled(!session.canSubmit).accessibilityIdentifier("juniorSubmit")
                    }
                    Text(usesTouchKeys ? "Type or tap · Backspace edits · Enter fires" : "Keyboard connected · Backspace edits · Enter fires")
                        .font(.caption).foregroundStyle(JuniorPalette.muted)
                }
            }
        }.padding(20).frame(maxWidth: 650).frame(maxWidth: .infinity)
            .background(JuniorPalette.card, in: RoundedRectangle(cornerRadius: 24))
    }
    private func keyboard(_ subject: JuniorSubject) -> some View {
        let rows: [[String]]
        if subject == .spelling {
            rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm⌫"].map { $0.map { String($0) } }
        } else {
            rows = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["⌫", "0", "Clear"]]
        }
        return VStack(spacing: 7) {
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 5) {
                    ForEach(rows[row], id: \.self) { key in
                        Button {
                            if key == "⌫" { input.delete() }
                            else if key == "Clear" { model.edit("") }
                            else { input.insert(key) }
                        } label: {
                            Text(key).font(.system(size: key.count > 1 ? 15 : 22, weight: .semibold, design: .rounded))
                                .frame(maxWidth: .infinity, minHeight: 48)
                                .background(.white.opacity(0.09), in: RoundedRectangle(cornerRadius: 9))
                        }.buttonStyle(.plain).hoverEffect(.highlight)
                            .accessibilityLabel(key == "⌫" ? "Backspace" : key)
                            .accessibilityIdentifier("juniorKey_\(key)")
                    }
                }
            }
        }
    }
    @ViewBuilder private func mathCounters(_ task: JuniorTask) -> some View {
        switch task {
        case let .addition(a, b):
            counters(total: a + b, marked: a, subtract: false)
        case let .subtraction(a, b):
            counters(total: a, marked: a - b, subtract: true)
        case .spelling: EmptyView()
        }
    }
    private func counters(total: Int, marked: Int, subtract: Bool) -> some View {
        let symbol: String = {
            switch model.theme {
            case .solar: return "sparkle"
            case .paper: return "paperplane.fill"
            case .lights: return "lightbulb.fill"
            }
        }()
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(0..<total, id: \.self) { index in
                ZStack {
                    Image(systemName: symbol)
                        .foregroundStyle(index < marked ? JuniorPalette.mint : JuniorPalette.cream.opacity(subtract ? 0.25 : 1))
                        .frame(width: 26, height: 26)
                    if subtract && index >= marked { Image(systemName: "xmark").font(.caption.bold()).foregroundStyle(.white) }
                }
            }
        }.frame(maxWidth: 210).accessibilityElement(children: .ignore)
            .accessibilityLabel(subtract ? "\(total) counters, \(total - marked) crossed out." : "\(marked) green objects and \(total - marked) yellow objects.")
    }
    private var buildTitle: String {
        switch model.theme {
        case .solar: return "Your planet beacons are online. Pick their colour!"
        case .paper: return "Your paper fleet is ready. Pick its colour!"
        case .lights: return "Your circuit is complete. Pick the light colour!"
        }
    }

    private var result: some View {
        VStack(spacing: 22) {
            Text("Mission complete!").font(.system(size: 38, weight: .heavy, design: .rounded)).multilineTextAlignment(.center)
            Text(buildTitle).font(.title3).foregroundStyle(JuniorPalette.muted)
            JuniorScene(theme: model.theme, completed: 6, paint: paint.color).frame(height: 230)
            HStack(spacing: 10) {
                ForEach(JuniorPaint.allCases) { choice in
                    Button { paint = choice } label: {
                        Label(choice.rawValue, systemImage: paint == choice ? "checkmark.circle.fill" : "circle.fill")
                            .font(.subheadline.bold()).padding(.vertical, 5)
                    }.buttonStyle(.bordered).tint(choice.color ?? JuniorPalette.mint)
                        .accessibilityAddTraits(paint == choice ? .isSelected : [])
                }
            }.accessibilityElement(children: .contain).accessibilityLabel("Colour your finished build")
            Label("\(model.progress.completedLessons) missions finished", systemImage: "star.fill").foregroundStyle(JuniorPalette.cream)
            Text("Take a break, or choose your next adventure.").font(.body).multilineTextAlignment(.center)
            Button { model.home() } label: { Text("Choose an adventure").frame(maxWidth: .infinity).padding(18) }
                .buttonStyle(JuniorActionStyle(primary: true)).keyboardShortcut(.return, modifiers: [])
                .accessibilityIdentifier("juniorDone")
        }.frame(maxWidth: 650).frame(maxWidth: .infinity)
    }
}

private enum JuniorPaint: String, CaseIterable, Identifiable {
    case rainbow = "Rainbow", mint = "Mint", gold = "Gold"
    var id: String { rawValue }
    var color: Color? {
        switch self { case .rainbow: return nil; case .mint: return JuniorPalette.mint; case .gold: return JuniorPalette.cream }
    }
}

struct JuniorActionStyle: ButtonStyle {
    var primary: Bool
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(primary ? JuniorPalette.navy : .white)
            .background(primary ? JuniorPalette.mint : JuniorPalette.card, in: RoundedRectangle(cornerRadius: 16))
            .opacity(enabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .hoverEffect(.highlight)
    }
}
