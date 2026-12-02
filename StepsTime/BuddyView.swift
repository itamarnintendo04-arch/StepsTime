import SwiftUI

/// "צעדי" – the little guy who cries the less we walk.
struct BuddyView: View {
    let mood: Mood
    let sadness: Double
    let poke: Int

    @State private var jump: CGFloat = 0

    private let skin = Color(red: 1.0, green: 0.83, blue: 0.68)
    private let hair = Color(red: 0.33, green: 0.2, blue: 0.12)
    private let pants = Color(red: 0.22, green: 0.3, blue: 0.52)
    private let shoes = Color(red: 0.15, green: 0.15, blue: 0.18)
    private let mouthColor = Color(red: 0.5, green: 0.08, blue: 0.14)
    private let tearColor = Color(red: 0.35, green: 0.75, blue: 1.0)

    var body: some View {
        TimelineView(.animation) { context in
            figure(t: context.date.timeIntervalSinceReferenceDate)
        }
        .frame(width: 260, height: 340)
        .offset(y: jump)
        .environment(\.layoutDirection, .leftToRight)
        .contentShape(Rectangle())
        .onChange(of: poke) {
            withAnimation(.spring(response: 0.15, dampingFraction: 0.6)) { jump = -28 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.45)) { jump = 0 }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(verbatim: "צעדי, \(mood.title)"))
    }

    // MARK: - Whole figure

    private func figure(t: Double) -> some View {
        let shake: Double
        switch mood {
        case .devastated: shake = sin(t * 32) * 2.5
        case .crying: shake = sin(t * 26) * 1.2
        default: shake = 0
        }

        let bob: Double
        switch mood {
        case .ecstatic: bob = -abs(sin(t * 5)) * 22
        case .hopeful: bob = sin(t * 4) * 3
        default: bob = sin(t * 1.6) * 1.5
        }

        let tilt: Double
        switch mood {
        case .devastated: tilt = sin(t * 3) * 4
        case .crying: tilt = 6
        case .sad: tilt = 4 + sin(t) * 2
        case .hopeful: tilt = sin(t * 2) * 5
        case .ecstatic: tilt = sin(t * 5) * 8
        }

        // Arm angles: 0° hangs down, positive = clockwise around the shoulder.
        let leftArm: Double
        let rightArm: Double
        switch mood {
        case .devastated: // wiping an eye with one hand
            leftArm = 192 + sin(t * 9) * 10
            rightArm = -12 + sin(t * 30) * 2
        case .crying:     // limp, shaking
            leftArm = 8 + sin(t * 26) * 2
            rightArm = -8 - sin(t * 26) * 2
        case .sad:        // pointing at the door
            leftArm = 10
            rightArm = -95 + sin(t * 3) * 6
        case .hopeful:    // "come on, let's go!" wave
            leftArm = 12
            rightArm = -155 + sin(t * 7) * 25
        case .ecstatic:   // both hands in the air
            leftArm = 160 + sin(t * 8) * 18
            rightArm = -160 - sin(t * 8) * 18
        }

        return ZStack {
            if mood != .ecstatic && sadness > 0.1 {
                // puddle of tears – grows the less we walk
                Ellipse()
                    .fill(tearColor.opacity(0.35))
                    .overlay(Ellipse().stroke(tearColor.opacity(0.6), lineWidth: 2))
                    .frame(width: 50 + sadness * 190, height: 12 + sadness * 14)
                    .position(x: 130, y: 326)
            } else {
                Ellipse()
                    .fill(Color.black.opacity(0.12))
                    .frame(width: 110, height: 14)
                    .position(x: 130, y: 328)
            }

            ZStack {
                Capsule().fill(pants).frame(width: 28, height: 66).position(x: 112, y: 290)
                Capsule().fill(pants).frame(width: 28, height: 66).position(x: 148, y: 290)
                Capsule().fill(shoes).frame(width: 42, height: 18).position(x: 106, y: 322)
                Capsule().fill(shoes).frame(width: 42, height: 18).position(x: 154, y: 322)

                RoundedRectangle(cornerRadius: 6).fill(skin).frame(width: 28, height: 22).position(x: 130, y: 164)
                RoundedRectangle(cornerRadius: 34, style: .continuous)
                    .fill(mood.shirt)
                    .frame(width: 106, height: 114)
                    .position(x: 130, y: 222)
                Text(verbatim: "👣").font(.system(size: 28)).position(x: 130, y: 228)

                head(t: t)
                    .rotationEffect(.degrees(tilt))
                    .position(x: 130, y: 92)

                arm(angle: leftArm).position(x: 84, y: 216)
                arm(angle: rightArm).position(x: 176, y: 216)
            }
            .offset(x: shake, y: bob)

            tears(t: t, dx: shake, dy: bob)
        }
        .frame(width: 260, height: 340)
    }

    private func arm(angle: Double) -> some View {
        VStack(spacing: -6) {
            Capsule().fill(mood.shirt).frame(width: 22, height: 62)
            Circle().fill(skin).frame(width: 24, height: 24)
        }
        .frame(width: 24, height: 80, alignment: .top)
        .rotationEffect(.degrees(angle), anchor: .top)
    }

    // MARK: - Head

    private func head(t: Double) -> some View {
        let blink = (mood == .sad || mood == .crying || mood == .hopeful) && fract(t / 3.7) < 0.035
        let browAngle: Double = mood == .ecstatic ? 0 : sadness * 28
        let browY: Double = mood == .ecstatic ? 50 : 55 - sadness * 3
        let blush: Double = (mood == .devastated || mood == .crying || mood == .ecstatic) ? 0.6 : 0.3

        return ZStack {
            Circle().fill(skin).frame(width: 26, height: 26).position(x: 14, y: 80)
            Circle().fill(skin).frame(width: 26, height: 26).position(x: 136, y: 80)
            Circle().fill(skin).frame(width: 124, height: 124).position(x: 75, y: 75)

            hairView

            Ellipse().fill(Color.red.opacity(blush * 0.5)).frame(width: 24, height: 13).position(x: 34, y: 100)
            Ellipse().fill(Color.red.opacity(blush * 0.5)).frame(width: 24, height: 13).position(x: 116, y: 100)

            eye(isLeft: true, blink: blink).position(x: 52, y: 76)
            eye(isLeft: false, blink: blink).position(x: 98, y: 76)

            Capsule().fill(hair).frame(width: 28, height: 7)
                .rotationEffect(.degrees(-browAngle))
                .position(x: 52, y: browY)
            Capsule().fill(hair).frame(width: 28, height: 7)
                .rotationEffect(.degrees(browAngle))
                .position(x: 98, y: browY)

            mouth(t: t).position(x: 75, y: 114)
        }
        .frame(width: 150, height: 150)
    }

    private var hairView: some View {
        ZStack {
            Circle().fill(hair).frame(width: 40, height: 40).position(x: 40, y: 30)
            Circle().fill(hair).frame(width: 46, height: 46).position(x: 62, y: 18)
            Circle().fill(hair).frame(width: 46, height: 46).position(x: 88, y: 18)
            Circle().fill(hair).frame(width: 40, height: 40).position(x: 110, y: 30)
            Capsule().fill(hair).frame(width: 10, height: 26).rotationEffect(.degrees(25)).position(x: 84, y: -2)
        }
    }

    @ViewBuilder
    private func eye(isLeft: Bool, blink: Bool) -> some View {
        let look: Double = -sadness * 6 // puppy eyes look up the sadder he gets
        switch mood {
        case .ecstatic:
            HappyEye()
                .stroke(Color.black, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 24, height: 12)
        case .devastated:
            SqueezedEye(pointsRight: isLeft)
                .stroke(Color.black, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                .frame(width: 18, height: 18)
        default:
            ZStack {
                Ellipse().fill(Color.white)
                Ellipse().stroke(Color.black.opacity(0.75), lineWidth: 2.5)
                Circle().fill(Color.black).frame(width: 17, height: 17).offset(y: look + 2)
                Circle().fill(Color.white).frame(width: 6, height: 6).offset(x: -3, y: look - 2)
                Circle().fill(Color.white).frame(width: 3, height: 3).offset(x: 3, y: look + 5)
                if sadness > 0.3 {
                    Ellipse().fill(tearColor.opacity(0.6)).frame(width: 22, height: 8).offset(y: 11)
                }
            }
            .frame(width: 28, height: 32)
            .scaleEffect(x: 1, y: blink ? 0.1 : 1)
        }
    }

    @ViewBuilder
    private func mouth(t: Double) -> some View {
        let wail: Double = 26 + sin(t * 14) * 6
        let tremble: Double = mood == .crying ? sin(t * 22) * 0.12 : 0
        let curve: Double = mood == .hopeful ? 0.9 : min(max(0.5 - sadness * 1.4 + tremble, -1), 1)
        switch mood {
        case .ecstatic:
            ZStack {
                OpenSmile().fill(mouthColor)
                Ellipse().fill(Color.pink).frame(width: 22, height: 9).offset(y: 6)
            }
            .frame(width: 52, height: 28)
        case .devastated:
            ZStack {
                Ellipse().fill(mouthColor)
                Ellipse().fill(Color.pink).frame(width: 20, height: 8).offset(y: wail / 2 - 6)
            }
            .frame(width: 36, height: wail)
        default:
            MouthCurve(curve: curve)
                .stroke(mouthColor, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 40, height: 16)
        }
    }

    // MARK: - Tears

    @ViewBuilder
    private func tears(t: Double, dx: Double, dy: Double) -> some View {
        if mood == .devastated {
            // two tear fountains shooting out sideways into the puddle
            ForEach(0..<14, id: \.self) { i in
                let side: Double = i < 7 ? -1 : 1
                let eyeX: Double = side < 0 ? 107 : 153
                let p = fract(t * 0.9 + Double(i % 7) / 7 + (side < 0 ? 0 : 0.07))
                let x: Double = eyeX + side * (8 + p * 88) + dx
                let y: Double = 102 - 50 * p + 270 * p * p + dy
                TearDrop()
                    .fill(tearColor)
                    .frame(width: 10, height: 14)
                    .position(x: x, y: y)
                    .opacity(p > 0.9 ? (1 - p) * 10 : 1)
            }
        } else if mood == .crying || mood == .sad {
            let perEye = mood == .crying ? 3 : 1
            let speed: Double = mood == .crying ? 0.8 : 0.4
            ForEach(0..<(perEye * 2), id: \.self) { i in
                let side: Double = i < perEye ? -1 : 1
                let eyeX: Double = side < 0 ? 107 : 153
                let p = fract(t * speed + Double(i % perEye) / Double(perEye) + (side < 0 ? 0 : 0.5))
                TearDrop()
                    .fill(tearColor)
                    .frame(width: 8, height: 12)
                    .position(x: eyeX + side * 10 + dx, y: 106 + p * 44 + dy)
                    .opacity(1 - p)
            }
        }
    }

    private func fract(_ x: Double) -> Double { x - floor(x) }
}

// MARK: - Shapes

struct MouthCurve: Shape {
    var curve: Double // -1 frown … 1 smile
    var animatableData: Double {
        get { curve }
        set { curve = newValue }
    }

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.midY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.midY),
                       control: CGPoint(x: r.midX, y: r.midY + curve * r.height))
        return p
    }
}

struct OpenSmile: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY), control: CGPoint(x: r.midX, y: r.minY + r.height * 2))
        p.closeSubpath()
        return p
    }
}

struct HappyEye: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.midX, y: r.minY - r.height))
        return p
    }
}

struct SqueezedEye: Shape {
    let pointsRight: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        if pointsRight {
            p.move(to: CGPoint(x: r.minX, y: r.minY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        } else {
            p.move(to: CGPoint(x: r.maxX, y: r.minY))
            p.addLine(to: CGPoint(x: r.minX, y: r.midY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        }
        return p
    }
}

struct TearDrop: Shape {
    func path(in r: CGRect) -> Path {
        let radius = r.width / 2
        let center = CGPoint(x: r.midX, y: r.maxY - radius)
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: center.y), control: CGPoint(x: r.maxX, y: r.midY - r.height * 0.1))
        p.addArc(center: center, radius: radius, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX, y: r.midY - r.height * 0.1))
        p.closeSubpath()
        return p
    }
}

struct ConfettiView: View {
    private let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple, .pink]

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ForEach(0..<30, id: \.self) { i in
                    let seed = Double(i) * 0.6180339
                    let fx = (seed * 7.31).truncatingRemainder(dividingBy: 1)
                    let speed = 0.1 + (seed * 3.7).truncatingRemainder(dividingBy: 1) * 0.15
                    let p = (t * speed + seed).truncatingRemainder(dividingBy: 1)
                    let spin: Double = t * 180 * (i.isMultiple(of: 2) ? 1 : -1) + seed * 360
                    RoundedRectangle(cornerRadius: 2)
                        .fill(colors[i % colors.count])
                        .frame(width: 8, height: 14)
                        .rotationEffect(.degrees(spin))
                        .position(x: fx * geo.size.width + sin(t * 2 + seed * 6) * 20,
                                  y: p * (geo.size.height + 40) - 20)
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
