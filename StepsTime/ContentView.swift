import SwiftUI
import UIKit

struct ContentView: View {
    @Environment(StepCounter.self) private var counter
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    @AppStorage("dailyGoal") private var goal = 8000
    @AppStorage("demoMode") private var demoMode = false
    @AppStorage("demoSteps") private var demoSteps = 1200.0

    @State private var messageSeed = Int.random(in: 0..<1000)
    @State private var poke = 0
    @State private var showSettings = false

    private var useDemo: Bool { demoMode || !counter.isAvailable }
    private var steps: Int { useDemo ? Int(demoSteps) : counter.todaySteps }

    var body: some View {
        let now = counter.lastRefresh
        let inactive = !useDemo && MoodEngine.isInactive(lastHourSteps: counter.lastHourSteps, steps: steps, goal: goal, now: now)
        let sadness = MoodEngine.sadness(steps: steps, goal: goal, inactive: inactive, now: now)
        let mood = MoodEngine.mood(sadness: sadness, steps: steps, goal: goal)
        let lines = Messages.lines(for: mood, inactive: inactive)
        let message = lines[messageSeed % lines.count]

        ZStack {
            LinearGradient(colors: mood.background, startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 1.2), value: mood)

            if mood == .ecstatic { ConfettiView() }

            ScrollView {
                VStack(spacing: 18) {
                    header
                    SpeechBubble(text: message)
                    BuddyView(mood: mood, sadness: sadness, poke: poke)
                        .onTapGesture {
                            poke += 1
                            messageSeed += 1
                        }
                        .sensoryFeedback(.impact(weight: .medium), trigger: poke)
                    moodBadge(mood: mood, sadness: sadness)
                    if counter.permissionDenied && !useDemo { permissionCard }
                    StepsCard(steps: steps, goal: goal,
                              expected: MoodEngine.expectedSteps(goal: goal, at: now))
                    if useDemo { demoCard }
                    MissionCard(steps: steps)
                    if !useDemo && !counter.weekHistory.isEmpty {
                        WeekCard(days: counter.weekHistory, goal: goal)
                    }
                }
                .padding()
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(stepsAvailable: counter.isAvailable)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
        }
        .onChange(of: mood) { messageSeed = Int.random(in: 0..<1000) }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { counter.refreshAll() }
        }
        .task {
            counter.refreshAll()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                counter.refreshAll()
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("צעדי").font(.system(.largeTitle, design: .rounded).weight(.heavy))
                Text("החבר הכי רגיש שלך").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.title2)
                    .foregroundStyle(.primary)
                    .padding(10)
                    .background(.regularMaterial, in: Circle())
            }
            .accessibilityLabel("הגדרות")
        }
    }

    private func moodBadge(mood: Mood, sadness: Double) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: mood.emoji)
            Text(verbatim: mood.title).bold()
            Text(verbatim: "·")
            Text(verbatim: "מד דמעות 💧 \(Int((sadness * 100).rounded()))%")
        }
        .font(.headline)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
    }

    private var permissionCard: some View {
        VStack(spacing: 10) {
            Text("🙈 צעדי לא רואה את הצעדים שלנו").font(.headline)
            Text("צריך לאשר גישה ל״תנועה וכושר״ בהגדרות של האייפון")
                .font(.subheadline)
                .multilineTextAlignment(.center)
            Button("פתיחת ההגדרות") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(.borderedProminent)
        }
        .card()
    }

    private var demoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("🧪 מצב הדגמה").font(.headline)
            Text(counter.isAvailable
                 ? "מזיזים את הסליידר כדי לראות את כל מצבי הרוח של צעדי"
                 : "אין כאן חיישן צעדים (סימולטור?), אז משחקים עם הסליידר")
                .font(.caption)
                .foregroundStyle(.secondary)
            Slider(value: $demoSteps, in: 0...Double(goal) * 1.2, step: 50)
        }
        .card()
    }
}

// MARK: - Cards

struct SpeechBubble: View {
    let text: String

    var body: some View {
        ZStack {
            Text(verbatim: text)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(.black)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity)
                .background(BubbleShape().fill(Color.white).shadow(color: .black.opacity(0.12), radius: 8, y: 4))
                .id(text)
                .transition(.scale(scale: 0.85).combined(with: .opacity))
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: text)
        .padding(.bottom, 10)
    }
}

struct BubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path(roundedRect: rect, cornerRadius: 22)
        p.move(to: CGPoint(x: rect.midX - 14, y: rect.maxY - 1))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY + 16))
        p.addLine(to: CGPoint(x: rect.midX + 14, y: rect.maxY - 1))
        p.closeSubpath()
        return p
    }
}

struct StepsCard: View {
    let steps: Int
    let goal: Int
    let expected: Int

    var body: some View {
        VStack(spacing: 10) {
            Text("צעדים היום").font(.headline).foregroundStyle(.secondary)
            Text(verbatim: steps.formatted())
                .font(.system(size: 60, weight: .black, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(.snappy, value: steps)
            Text(verbatim: "מתוך \(goal.formatted()) צעדים")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ProgressView(value: min(Double(steps) / Double(max(goal, 1)), 1))
                .tint(steps >= goal ? .green : .orange)
                .scaleEffect(x: 1, y: 2.5)
                .padding(.vertical, 6)
            Text(verbatim: paceText)
                .font(.subheadline.weight(.medium))
                .multilineTextAlignment(.center)
        }
        .card()
    }

    private var paceText: String {
        if steps >= goal { return "🏆 היעד הושג! ועוד \((steps - goal).formatted()) צעדי בונוס" }
        let behind = expected - steps
        if behind > 0 { return "חסרים לנו \(behind.formatted()) צעדים כדי לעמוד בקצב של השעה הזאת" }
        return "אנחנו מקדימים את הקצב ב-\((-behind).formatted()) צעדים 💪"
    }
}

struct MissionCard: View {
    let steps: Int

    @AppStorage("missionIndex") private var index = 0
    @AppStorage("missionActive") private var active = false
    @AppStorage("missionStart") private var startSteps = 0
    @AppStorage("missionDay") private var day = ""
    @AppStorage("missionsDone") private var done = 0

    private var mission: Mission { Missions.all[index % Missions.all.count] }
    private var progress: Int { max(steps - startSteps, 0) }
    private static var todayKey: String { Date().formatted(.iso8601.year().month().day()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("🎯 משימה מהמציאות").font(.headline)
                Spacer()
                Text(verbatim: "הושלמו: \(done)").font(.caption.bold()).foregroundStyle(.secondary)
            }
            HStack(alignment: .top, spacing: 12) {
                Text(verbatim: mission.emoji).font(.system(size: 44))
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: mission.title).font(.title3.bold())
                    Text(verbatim: mission.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: "בערך \(mission.steps.formatted()) צעדים")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                }
            }

            if active {
                ProgressView(value: Double(min(progress, mission.steps)), total: Double(mission.steps))
                    .tint(.green)
                Text(verbatim: "\(min(progress, mission.steps).formatted()) / \(mission.steps.formatted()) צעדים במשימה")
                    .font(.caption)
                if progress >= mission.steps {
                    Button {
                        done += 1
                        active = false
                        shuffle()
                    } label: {
                        Label("סיימנו! משימה הבאה 🎉", systemImage: "checkmark.seal.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                } else {
                    Button("ויתרנו... 😢") { active = false }
                        .buttonStyle(.bordered)
                }
            } else {
                HStack {
                    Button {
                        startSteps = steps
                        day = Self.todayKey
                        active = true
                    } label: {
                        Label("יוצאים!", systemImage: "figure.walk")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    Button("משהו אחר 🎲") { shuffle() }
                        .buttonStyle(.bordered)
                }
            }
        }
        .card()
        .onAppear {
            if active && day != Self.todayKey { active = false } // missions reset each day
        }
    }

    private func shuffle() {
        var next = Int.random(in: 0..<Missions.all.count)
        if next == index % Missions.all.count { next = (next + 1) % Missions.all.count }
        withAnimation(.snappy) { index = next }
    }
}

struct WeekCard: View {
    let days: [DaySteps]
    let goal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("📅 השבוע שלנו").font(.headline)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(days) { d in
                    VStack(spacing: 6) {
                        Text(verbatim: MoodEngine.face(steps: d.steps, goal: goal)).font(.title3)
                        RoundedRectangle(cornerRadius: 6)
                            .fill(d.steps >= goal ? Color.green : Color.orange.opacity(0.75))
                            .frame(height: max(6, min(Double(d.steps) / Double(max(goal, 1)), 1.3) * 90))
                        Text(d.date, format: .dateTime.weekday(.narrow))
                            .font(.caption.bold())
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 160, alignment: .bottom)
        }
        .card()
    }
}

struct SettingsView: View {
    let stepsAvailable: Bool

    @Environment(\.dismiss) private var dismiss
    @AppStorage("dailyGoal") private var goal = 8000
    @AppStorage("demoMode") private var demoMode = false
    @AppStorage("remindersOn") private var reminders = false

    var body: some View {
        NavigationStack {
            Form {
                Section("יעד יומי") {
                    Stepper(value: $goal, in: 2000...30000, step: 500) {
                        Text(verbatim: "\(goal.formatted()) צעדים")
                    }
                }
                Section {
                    Toggle("תזכורות בכייניות 🔔", isOn: $reminders)
                } footer: {
                    Text("צעדי ישלח הודעה בבוקר, אחה״צ ובערב כשהוא מתגעגע.")
                }
                Section {
                    Toggle("מצב הדגמה 🧪", isOn: $demoMode)
                        .disabled(!stepsAvailable)
                } footer: {
                    Text("סליידר במקום צעדים אמיתיים — כדי לראות את כל מצבי הרוח בלי לזוז. (צעדי לא ממליץ 😉)")
                }
            }
            .navigationTitle("הגדרות")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("סגירה") { dismiss() }
                }
            }
            .onChange(of: reminders) { _, on in
                if on { Reminders.enable() } else { Reminders.disable() }
            }
        }
    }
}

extension View {
    func card() -> some View {
        padding(18)
            .frame(maxWidth: .infinity)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

#Preview {
    ContentView()
        .environment(StepCounter())
        .environment(\.layoutDirection, .rightToLeft)
}
