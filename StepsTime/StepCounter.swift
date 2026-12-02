import Foundation
import CoreMotion
import Observation

struct DaySteps: Identifiable, Equatable {
    let date: Date
    var steps: Int
    var id: Date { date }
}

/// Reads steps from the iPhone's motion coprocessor (no HealthKit needed).
@MainActor
@Observable
final class StepCounter {
    var todaySteps = 0
    var lastHourSteps: Int?
    var weekHistory: [DaySteps] = []
    var permissionDenied = false
    var lastRefresh = Date()
    let isAvailable = CMPedometer.isStepCountingAvailable()

    private let pedometer = CMPedometer()
    @ObservationIgnored private var liveDay: Date?

    func refreshAll() {
        lastRefresh = Date()
        guard isAvailable else { return }
        checkAuthorization()
        guard !permissionDenied else { return }

        let now = lastRefresh
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        if liveDay != today { startLiveUpdates(from: today) }

        pedometer.queryPedometerData(from: today, to: now) { [weak self] data, error in
            let steps = data?.numberOfSteps.intValue
            Task { @MainActor in
                guard let self else { return }
                if let steps { self.todaySteps = steps }
                if error != nil { self.checkAuthorization() }
            }
        }

        pedometer.queryPedometerData(from: now.addingTimeInterval(-3600), to: now) { [weak self] data, _ in
            let steps = data?.numberOfSteps.intValue
            Task { @MainActor in self?.lastHourSteps = steps }
        }

        for offset in 0..<7 {
            guard let day = cal.date(byAdding: .day, value: -offset, to: today),
                  let next = cal.date(byAdding: .day, value: 1, to: day) else { continue }
            pedometer.queryPedometerData(from: day, to: min(next, now)) { [weak self] data, _ in
                let steps = data?.numberOfSteps.intValue ?? 0
                Task { @MainActor in self?.store(day: day, steps: steps) }
            }
        }
    }

    private func store(day: Date, steps: Int) {
        if let i = weekHistory.firstIndex(where: { $0.date == day }) {
            weekHistory[i].steps = steps
        } else {
            weekHistory.append(DaySteps(date: day, steps: steps))
            weekHistory.sort { $0.date < $1.date }
        }
        if weekHistory.count > 7 {
            weekHistory.removeFirst(weekHistory.count - 7)
        }
    }

    private func startLiveUpdates(from day: Date) {
        pedometer.stopUpdates()
        liveDay = day
        todaySteps = 0
        pedometer.startUpdates(from: day) { [weak self] data, _ in
            guard let steps = data?.numberOfSteps.intValue else { return }
            Task { @MainActor in self?.todaySteps = steps }
        }
    }

    private func checkAuthorization() {
        let status = CMPedometer.authorizationStatus()
        permissionDenied = status == .denied || status == .restricted
    }
}
