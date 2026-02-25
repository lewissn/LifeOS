import Foundation
import AlarmKit

@Observable
final class AlarmService {

    private(set) var isAuthorized = false
    private(set) var scheduledAlarmTime: DateComponents?
    private(set) var activeAlarmID: UUID?

    func requestAuthorization() async throws {
        let state = AlarmManager.shared.authorizationState
        switch state {
        case .notDetermined:
            let result = try await AlarmManager.shared.requestAuthorization()
            isAuthorized = result == .authorized
        case .authorized:
            isAuthorized = true
        case .denied:
            isAuthorized = false
        @unknown default:
            isAuthorized = false
        }
    }

    func scheduleAlarm(hour: Int, minute: Int) async throws {
        guard isAuthorized else {
            try await requestAuthorization()
            guard isAuthorized else { return }
        }

        if let existingID = activeAlarmID {
            try await cancelAlarm(id: existingID)
        }

        let alarmID = UUID()

        let alert = AlarmPresentation.Alert(
            title: "LifeOS",
            stopButton: AlarmButton(
                text: "Wake",
                textColor: .indigo,
                systemImageName: "sunrise"
            )
        )

        let presentation = AlarmPresentation(alert: alert)

        let attributes = AlarmAttributes<EmptyAlarmMetadata>(
            presentation: presentation,
            tintColor: .indigo
        )

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let schedule = AlarmSchedule.repeating(
            dateComponents: components,
            frequency: .daily
        )

        _ = try await AlarmManager.shared.schedule(
            id: alarmID,
            configuration: .alarm(
                schedule: schedule,
                attributes: attributes,
                sound: .default
            )
        )

        activeAlarmID = alarmID
        scheduledAlarmTime = components
    }

    func cancelAlarm(id: UUID) async throws {
        try await AlarmManager.shared.cancel(id: id)
        if activeAlarmID == id {
            activeAlarmID = nil
            scheduledAlarmTime = nil
        }
    }

    func cancelCurrentAlarm() async throws {
        guard let id = activeAlarmID else { return }
        try await cancelAlarm(id: id)
    }
}

nonisolated struct EmptyAlarmMetadata: AlarmMetadata {}
