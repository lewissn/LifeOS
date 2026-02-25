import SwiftUI

struct AlarmView: View {
    @State private var alarmService = AlarmService()
    @State private var selectedHour = 7
    @State private var selectedMinute = 0
    @State private var isAlarmSet = false
    @State private var showError = false
    @State private var errorMessage = ""

    var body: some View {
        ZStack {
            LifeOS.Colors.background
                .ignoresSafeArea()

            VStack(spacing: LifeOS.Spacing.xxl) {
                Spacer()

                headerSection
                timePickerSection
                actionSection
                statusSection

                Spacer()
                Spacer()
            }
            .padding(.horizontal, LifeOS.Spacing.xl)
        }
        .task {
            do {
                try await alarmService.requestAuthorization()
                if let time = alarmService.scheduledAlarmTime {
                    selectedHour = time.hour ?? 7
                    selectedMinute = time.minute ?? 0
                    isAlarmSet = true
                }
            } catch {}
        }
    }

    // MARK: - Sections

    private var headerSection: some View {
        VStack(spacing: LifeOS.Spacing.sm) {
            Image(systemName: "sunrise")
                .font(.system(size: 20, weight: .ultraLight))
                .foregroundStyle(LifeOS.Colors.accent)

            Text("alarm")
                .font(LifeOS.Typography.micro)
                .foregroundStyle(LifeOS.Colors.textSecondary)
                .tracking(1.5)
        }
    }

    private var timePickerSection: some View {
        HStack(spacing: LifeOS.Spacing.md) {
            timeWheel(value: $selectedHour, range: 0...23, label: "h")
            Text(":")
                .font(LifeOS.Typography.largeTitle)
                .foregroundStyle(LifeOS.Colors.textSecondary.opacity(0.4))
            timeWheel(value: $selectedMinute, range: 0...59, label: "m")
        }
    }

    private func timeWheel(value: Binding<Int>, range: ClosedRange<Int>, label: String) -> some View {
        Picker(label, selection: value) {
            ForEach(range, id: \.self) { n in
                Text(String(format: "%02d", n))
                    .font(LifeOS.Typography.largeTitle)
                    .foregroundStyle(LifeOS.Colors.textPrimary)
                    .tag(n)
            }
        }
        .pickerStyle(.wheel)
        .frame(width: 80, height: 120)
        .clipped()
    }

    private var actionSection: some View {
        HStack(spacing: LifeOS.Spacing.lg) {
            if isAlarmSet {
                Button {
                    Task { await cancelAlarm() }
                } label: {
                    Text("cancel")
                        .font(LifeOS.Typography.caption)
                        .foregroundStyle(LifeOS.Colors.textSecondary)
                        .tracking(1)
                        .padding(.horizontal, LifeOS.Spacing.lg)
                        .padding(.vertical, LifeOS.Spacing.md)
                        .background(
                            Capsule().stroke(LifeOS.Colors.divider, lineWidth: 0.5)
                        )
                }
            }

            Button {
                Task { await setAlarm() }
            } label: {
                Text(isAlarmSet ? "update" : "set")
                    .font(LifeOS.Typography.caption)
                    .foregroundStyle(LifeOS.Colors.textPrimary)
                    .tracking(1)
                    .padding(.horizontal, LifeOS.Spacing.lg)
                    .padding(.vertical, LifeOS.Spacing.md)
                    .background(
                        Capsule().fill(LifeOS.Colors.accent.opacity(0.3))
                    )
            }
        }
    }

    private var statusSection: some View {
        Group {
            if isAlarmSet {
                Text(alarmLabel)
                    .font(LifeOS.Typography.micro)
                    .foregroundStyle(LifeOS.Colors.textSecondary)
                    .tracking(1)
                    .transition(.opacity)
            }

            if showError {
                Text(errorMessage)
                    .font(LifeOS.Typography.micro)
                    .foregroundStyle(LifeOS.Colors.moodLow)
                    .transition(.opacity)
            }
        }
        .animation(LifeOS.Motion.standard, value: isAlarmSet)
        .animation(LifeOS.Motion.standard, value: showError)
    }

    // MARK: - Logic

    private func setAlarm() async {
        do {
            try await alarmService.scheduleAlarm(hour: selectedHour, minute: selectedMinute)
            withAnimation(LifeOS.Motion.standard) { isAlarmSet = true }
        } catch {
            errorMessage = "Could not set alarm."
            withAnimation(LifeOS.Motion.standard) { showError = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation { showError = false }
            }
        }
    }

    private func cancelAlarm() async {
        do {
            try await alarmService.cancelCurrentAlarm()
            withAnimation(LifeOS.Motion.standard) { isAlarmSet = false }
        } catch {
            errorMessage = "Could not cancel alarm."
            withAnimation(LifeOS.Motion.standard) { showError = true }
        }
    }

    private var alarmLabel: String {
        String(format: "%02d:%02d", selectedHour, selectedMinute)
    }
}
