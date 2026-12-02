import SwiftUI
import AppKit

@main
struct CountdownBarApp: App {
    init() {
        let defaults = UserDefaults.standard
        let calendar = Calendar.current
        if defaults.object(forKey: "countdownStart") == nil {
            defaults.set(calendar.startOfDay(for: .now).timeIntervalSince1970, forKey: "countdownStart")
        }
        if defaults.object(forKey: "countdownTarget") == nil {
            let target = calendar.date(byAdding: .day, value: 30, to: calendar.startOfDay(for: .now)) ?? .now
            defaults.set(target.timeIntervalSince1970, forKey: "countdownTarget")
        }
    }

    var body: some Scene {
        MenuBarExtra {
            CountdownPanel()
        } label: {
            TimelineView(.periodic(from: .now, by: 60)) { _ in
                HStack(spacing: 5) {
                    Image(systemName: "hourglass")
                    Text(MenuStatus.title)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

private enum MenuStatus {
    static var title: String {
        let target = Date(timeIntervalSince1970: UserDefaults.standard.double(forKey: "countdownTarget"))
        let days = max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: Calendar.current.startOfDay(for: target)).day ?? 0)
        let format = UserDefaults.standard.string(forKey: "displayFormat") ?? "Weeks + days"
        return formatRemaining(days, format: format)
    }
}

private func formatRemaining(_ days: Int, format: String) -> String {
    switch format {
    case "Days": return "\(days)d"
    case "Weeks": return "\(days / 7)w"
    case "Weeks + days":
        let weeks = days / 7
        let remainder = days % 7
        return weeks > 0 ? "\(weeks)w \(remainder)d" : "\(days)d"
    case "Months + days":
        let months = days / 30
        let remainder = days % 30
        return months > 0 ? "\(months)mo \(remainder)d" : "\(days)d"
    default: return "\(days)d"
    }
}

private struct CountdownPanel: View {
    @AppStorage("countdownStart") private var startTimestamp = Date.now.timeIntervalSince1970
    @AppStorage("countdownTarget") private var targetTimestamp = Date.now.addingTimeInterval(30 * 86400).timeIntervalSince1970
    @AppStorage("displayFormat") private var displayFormat = "Weeks + days"
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("showSettings") private var showSettings = false

    private var startDate: Date { Date(timeIntervalSince1970: startTimestamp) }
    private var targetDate: Date { Date(timeIntervalSince1970: targetTimestamp) }
    private var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: Calendar.current.startOfDay(for: targetDate)).day ?? 0)
    }
    private var elapsedFraction: Double {
        let targetEnd = Calendar.current.startOfDay(for: targetDate).addingTimeInterval(86400)
        let span = targetEnd.timeIntervalSince(startDate)
        guard span > 0 else { return Date.now >= targetEnd ? 1 : 0 }
        return min(1, max(0, Date.now.timeIntervalSince(startDate) / span))
    }
    private var finished: Bool { Date.now >= Calendar.current.startOfDay(for: targetDate).addingTimeInterval(86400) }
    private var appearanceScheme: ColorScheme? {
        switch appearance {
        case "Light": return .light
        case "Dark", "Midnight": return .dark
        default: return nil
        }
    }
    private var accent: Color { appearance == "Midnight" ? Color(red: 0.42, green: 0.68, blue: 1) : Color.accentColor }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            header
            VStack(alignment: .leading, spacing: 8) {
                Text(finished ? "Countdown complete" : (daysRemaining == 0 ? "Today is the day" : formatRemaining(daysRemaining, format: displayFormat)))
                    .font(.system(size: 27, weight: .regular, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(targetDate.formatted(date: .long, time: .omitted))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 8) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.primary.opacity(0.10))
                        Capsule().fill(accent).frame(width: proxy.size.width * elapsedFraction)
                    }
                }
                .frame(height: 6)
                HStack {
                    Text("\(Int((elapsedFraction * 100).rounded()))% passed")
                    Spacer()
                    Text("\(100 - Int((elapsedFraction * 100).rounded()))% left")
                }
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.secondary)
            }

            if showSettings { settings }

            Divider()
            HStack {
                Button(showSettings ? "Done" : "Settings") { showSettings.toggle() }
                    .buttonStyle(.plain)
                    .foregroundStyle(accent)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 12))
        }
        .padding(18)
        .frame(width: 310)
        .background(appearance == "Midnight" ? Color(red: 0.075, green: 0.09, blue: 0.14) : Color.clear)
        .preferredColorScheme(appearanceScheme)
    }

    private var header: some View {
        HStack {
            Text("COUNTDOWN")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .tracking(1.3)
                .foregroundStyle(.secondary)
            Spacer()
            Image(systemName: "hourglass")
                .font(.system(size: 13))
                .foregroundStyle(accent)
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 11) {
            DatePicker("Start date", selection: Binding(
                get: { startDate },
                set: { startTimestamp = Calendar.current.startOfDay(for: $0).timeIntervalSince1970 }
            ), displayedComponents: .date)
            DatePicker("Target date", selection: Binding(
                get: { targetDate },
                set: { targetTimestamp = Calendar.current.startOfDay(for: $0).timeIntervalSince1970 }
            ), displayedComponents: .date)
            Picker("Format", selection: $displayFormat) {
                Text("Weeks + days").tag("Weeks + days")
                Text("Days").tag("Days")
                Text("Weeks").tag("Weeks")
                Text("Months + days").tag("Months + days")
            }
            Picker("Style", selection: $appearance) {
                Text("System").tag("System")
                Text("Light").tag("Light")
                Text("Dark").tag("Dark")
                Text("Midnight").tag("Midnight")
            }
        }
        .font(.system(size: 12))
        .datePickerStyle(.compact)
        .controlSize(.small)
    }
}
