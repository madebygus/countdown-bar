import SwiftUI
import AppKit

@main
struct CountdownBarApp: App {
    @NSApplicationDelegateAdaptor(CountdownAppDelegate.self) private var appDelegate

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
        if defaults.string(forKey: "appearance") == "Midnight" {
            defaults.set("System", forKey: "appearance")
            if defaults.object(forKey: "midnightTheme") == nil {
                defaults.set(true, forKey: "midnightTheme")
            }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            CountdownPanel(openMainWindow: { appDelegate.showMainWindow() })
        } label: {
            CountdownMenuLabel()
        }
        .menuBarExtraStyle(.window)
    }
}

private final class CountdownAppDelegate: NSObject, NSApplicationDelegate {
    private var mainWindow: NSWindow?
    private var dayRefreshTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Keep the app available as a menu bar extra without creating a Dock icon.
        NSApplication.shared.setActivationPolicy(.accessory)
        scheduleDailyMenuRefresh()
        DispatchQueue.main.async { [weak self] in
            self?.showMainWindow()
        }
    }

    func showMainWindow() {
        if mainWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 860, height: 590),
                styleMask: [.titled, .closable, .miniaturizable, .resizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Countdown"
            window.minSize = NSSize(width: 760, height: 520)
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: CountdownWindow())
            window.center()
            mainWindow = window
        }

        NSApplication.shared.activate(ignoringOtherApps: true)
        mainWindow?.makeKeyAndOrderFront(nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        refreshCountdownViews()
        scheduleDailyMenuRefresh()
    }

    private func refreshCountdownViews() {
        UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: "dayRefreshToken")
    }

    private func scheduleDailyMenuRefresh() {
        dayRefreshTimer?.invalidate()
        let calendar = Calendar.current
        let now = Date.now
        let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now.addingTimeInterval(86400)
        dayRefreshTimer = Timer.scheduledTimer(withTimeInterval: max(1, nextDay.timeIntervalSince(now)), repeats: false) { [weak self] _ in
            self?.refreshCountdownViews()
            self?.scheduleDailyMenuRefresh()
        }
    }
}

private struct CountdownMenuLabel: View {
    @AppStorage("countdownTarget") private var targetTimestamp = Date.now.addingTimeInterval(30 * 86400).timeIntervalSince1970
    @AppStorage("displayFormat") private var displayFormat = "Weeks + days"
    @AppStorage("dayRefreshToken") private var dayRefreshToken = 0.0

    private var title: String {
        _ = dayRefreshToken
        let target = Date(timeIntervalSince1970: targetTimestamp)
        let days = max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: Calendar.current.startOfDay(for: target)).day ?? 0)
        return formatRemaining(days, format: displayFormat)
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "hourglass")
            Text(title).monospacedDigit()
        }
        .id(dayRefreshToken)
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

private struct CountdownDayCounts {
    let passed: Int
    let left: Int

    init(start: Date, target: Date, now: Date) {
        let calendar = Calendar.current
        let startOfStart = calendar.startOfDay(for: start)
        let targetEnd = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: target)) ?? target
        let totalDays = max(1, calendar.dateComponents([.day], from: startOfStart, to: targetEnd).day ?? 1)
        let elapsedDays = calendar.dateComponents([.day], from: startOfStart, to: calendar.startOfDay(for: now)).day ?? 0
        passed = min(totalDays, max(0, elapsedDays))
        left = totalDays - passed
    }
}

private struct ProgressColorPair {
    let passed: Color
    let left: Color
}

private enum CountdownProgressPalette: String, CaseIterable, Identifiable {
    case ocean = "Ocean"
    case forest = "Forest"
    case sunset = "Sunset"
    case violet = "Violet"

    var id: String { rawValue }

    var colors: ProgressColorPair {
        switch self {
        case .ocean:
            ProgressColorPair(
                passed: Color(red: 0.16, green: 0.46, blue: 0.88),
                left: Color(red: 0.70, green: 0.82, blue: 0.97)
            )
        case .forest:
            ProgressColorPair(
                passed: Color(red: 0.14, green: 0.55, blue: 0.34),
                left: Color(red: 0.70, green: 0.88, blue: 0.76)
            )
        case .sunset:
            ProgressColorPair(
                passed: Color(red: 0.86, green: 0.36, blue: 0.16),
                left: Color(red: 0.98, green: 0.78, blue: 0.64)
            )
        case .violet:
            ProgressColorPair(
                passed: Color(red: 0.49, green: 0.32, blue: 0.78),
                left: Color(red: 0.81, green: 0.75, blue: 0.94)
            )
        }
    }

    var darkColors: ProgressColorPair {
        switch self {
        case .ocean:
            ProgressColorPair(
                passed: Color(red: 0.43, green: 0.72, blue: 1.00),
                left: Color(red: 0.66, green: 0.81, blue: 0.98)
            )
        case .forest:
            ProgressColorPair(
                passed: Color(red: 0.42, green: 0.77, blue: 0.51),
                left: Color(red: 0.63, green: 0.82, blue: 0.68)
            )
        case .sunset:
            ProgressColorPair(
                passed: Color(red: 0.99, green: 0.64, blue: 0.42),
                left: Color(red: 0.98, green: 0.76, blue: 0.60)
            )
        case .violet:
            ProgressColorPair(
                passed: Color(red: 0.79, green: 0.66, blue: 1.00),
                left: Color(red: 0.87, green: 0.79, blue: 1.00)
            )
        }
    }
}

private enum CountdownProgressColors {
    static func colors(for palette: String, colorScheme: ColorScheme) -> ProgressColorPair {
        let selectedPalette = CountdownProgressPalette(rawValue: palette) ?? .ocean
        return colorScheme == .dark ? selectedPalette.darkColors : selectedPalette.colors
    }
}

private struct CountdownProgressBar: View {
    let value: Double
    let tint: Color
    var showsSplit: Bool = false
    var passedTint: Color = .blue
    var leftTint: Color = Color.blue.opacity(0.22)

    private var passedPercent: Int { Int((value * 100).rounded()) }

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(showsSplit ? leftTint : Color.secondary.opacity(0.22))
                Capsule()
                    .fill(showsSplit ? passedTint : tint)
                    .frame(width: value > 0 ? max(4, proxy.size.width * value) : 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 8)
        .accessibilityElement()
        .accessibilityLabel("Countdown progress")
        .accessibilityValue(showsSplit ? "\(passedPercent) percent passed, \(100 - passedPercent) percent left" : "\(passedPercent) percent passed")
    }
}

private struct CountdownPanel: View {
    @Environment(\.colorScheme) private var colorScheme
    let openMainWindow: () -> Void
    @AppStorage("countdownStart") private var startTimestamp = Date.now.timeIntervalSince1970
    @AppStorage("countdownTarget") private var targetTimestamp = Date.now.addingTimeInterval(30 * 86400).timeIntervalSince1970
    @AppStorage("displayFormat") private var displayFormat = "Weeks + days"
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("midnightTheme") private var midnightTheme = false
    @AppStorage("showSettings") private var showSettings = false
    @AppStorage("showDaysPassed") private var showDaysPassed = true
    @AppStorage("progressPalette") private var progressPalette = "Ocean"
    @AppStorage("dayRefreshToken") private var dayRefreshToken = 0.0

    private var progressColors: ProgressColorPair { CountdownProgressColors.colors(for: progressPalette, colorScheme: effectiveColorScheme) }
    private var effectiveColorScheme: ColorScheme {
        switch appearance {
        case "Light": .light
        case "Dark": .dark
        default: colorScheme
        }
    }
    private var refreshedNow: Date {
        _ = dayRefreshToken
        return .now
    }
    private var startDate: Date { Date(timeIntervalSince1970: startTimestamp) }
    private var targetDate: Date { Date(timeIntervalSince1970: targetTimestamp) }
    private var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: refreshedNow), to: Calendar.current.startOfDay(for: targetDate)).day ?? 0)
    }
    private var dayCounts: CountdownDayCounts {
        CountdownDayCounts(start: startDate, target: targetDate, now: refreshedNow)
    }
    private var elapsedFraction: Double {
        let targetEnd = Calendar.current.startOfDay(for: targetDate).addingTimeInterval(86400)
        let span = targetEnd.timeIntervalSince(startDate)
        guard span > 0 else { return refreshedNow >= targetEnd ? 1 : 0 }
        return min(1, max(0, refreshedNow.timeIntervalSince(startDate) / span))
    }
    private var finished: Bool { refreshedNow >= Calendar.current.startOfDay(for: targetDate).addingTimeInterval(86400) }
    private var appearanceScheme: ColorScheme? {
        switch appearance {
        case "Light": return .light
        case "Dark": return .dark
        default: return nil
        }
    }
    private var accent: Color { midnightTheme ? Color(red: 0.42, green: 0.68, blue: 1) : Color.accentColor }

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
                CountdownProgressBar(value: elapsedFraction, tint: accent, showsSplit: showDaysPassed, passedTint: progressColors.passed, leftTint: progressColors.left)
                HStack {
                    Text("\(Int((elapsedFraction * 100).rounded()))% passed")
                    Spacer()
                    Text("\(100 - Int((elapsedFraction * 100).rounded()))% left")
                }
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.secondary)
                if showDaysPassed {
                    HStack {
                        Text("\(dayCounts.passed) days passed")
                        Spacer()
                        Text("\(dayCounts.left) days left")
                    }
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.secondary)
                }
            }

            if showSettings { settings }

            Divider()
            HStack {
                Button(showSettings ? "Done" : "Settings") { showSettings.toggle() }
                    .buttonStyle(.plain)
                    .foregroundStyle(accent)
                Spacer()
                Button("Open Countdown") {
                    showSettings = false
                    openMainWindow()
                }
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
        .background(midnightTheme ? midnightBackground(for: effectiveColorScheme) : Color.clear)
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
            Picker("Appearance", selection: $appearance) {
                Text("System").tag("System")
                Text("Light").tag("Light")
                Text("Dark").tag("Dark")
            }
            Toggle("Midnight theme", isOn: $midnightTheme)
        }
        .font(.system(size: 12))
        .datePickerStyle(.compact)
        .controlSize(.small)
    }
}

private enum CountdownPage: String, CaseIterable, Hashable, Identifiable {
    case overview
    case setup
    case settings
    case about

    var id: String { rawValue }

    var title: String {
        switch self {
        case .overview: "Overview"
        case .setup: "Set up"
        case .settings: "Settings"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "chart.bar.xaxis"
        case .setup: "calendar.badge.plus"
        case .settings: "slider.horizontal.3"
        case .about: "hourglass"
        }
    }
}

private struct CountdownWindow: View {
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("hasCompletedSetup") private var hasCompletedSetup = false
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("midnightTheme") private var midnightTheme = false
    @AppStorage("currentPage") private var selectedPage = "setup"

    private var currentPage: CountdownPage {
        let savedPage = CountdownPage(rawValue: selectedPage)
        if !hasCompletedSetup && savedPage == .overview { return .setup }
        return savedPage ?? (hasCompletedSetup ? .overview : .setup)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                Label("Countdown", systemImage: "hourglass")
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 14)
                Text("COUNTDOWN")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.top, 12)
                pageButton(.overview)
                Text("PERSONALIZE")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.top, 14)
                pageButton(.setup)
                pageButton(.settings)
                Text("MORE")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.top, 14)
                pageButton(.about)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(minWidth: 205, maxWidth: 205, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.primary.opacity(0.035))

            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(width: 1)

            VStack(alignment: .leading, spacing: 0) {
                Text(currentPage.title)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 30)
                    .padding(.top, 20)
                pageContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(midnightTheme ? midnightBackground(for: appearanceColorScheme(for: appearance) ?? colorScheme) : Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 760, minHeight: 520)
        .preferredColorScheme(appearanceColorScheme(for: appearance))
    }

    @ViewBuilder
    private var pageContent: some View {
        switch currentPage {
        case .overview:
            OverviewScreen(onNavigate: navigate)
        case .setup:
            SetupScreen(onNavigate: navigate)
        case .settings:
            SettingsScreen(onNavigate: navigate)
        case .about:
            AboutScreen()
        }
    }

    private func pageButton(_ page: CountdownPage) -> some View {
        Button {
            navigate(to: page)
        } label: {
            Label(page.title, systemImage: page.symbol)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(currentPage == page ? Color.accentColor.opacity(0.12) : Color.clear, in: RoundedRectangle(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .foregroundStyle(currentPage == page ? Color.accentColor : Color.primary)
    }

    private func navigate(to page: CountdownPage) {
        selectedPage = page.rawValue
    }
}

private struct SetupScreen: View {
    let onNavigate: (CountdownPage) -> Void
    @AppStorage("countdownStart") private var startTimestamp = Date.now.timeIntervalSince1970
    @AppStorage("countdownTarget") private var targetTimestamp = Date.now.addingTimeInterval(30 * 86400).timeIntervalSince1970
    @AppStorage("displayFormat") private var displayFormat = "Weeks + days"
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("midnightTheme") private var midnightTheme = false
    @AppStorage("hasCompletedSetup") private var hasCompletedSetup = false
    @AppStorage("dayRefreshToken") private var dayRefreshToken = 0.0

    private var refreshedNow: Date {
        _ = dayRefreshToken
        return .now
    }
    private var startDate: Date { Date(timeIntervalSince1970: startTimestamp) }
    private var targetDate: Date { Date(timeIntervalSince1970: targetTimestamp) }
    private var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: refreshedNow), to: Calendar.current.startOfDay(for: targetDate)).day ?? 0)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 10) {
                    Image(systemName: "hourglass")
                        .font(.system(size: 21))
                        .foregroundStyle(Color.accentColor)
                        .padding(12)
                        .background(Color.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 14))
                    Text("Set up your countdown")
                        .font(.system(size: 28, weight: .regular, design: .rounded))
                    Text("Choose the dates and display style. Your countdown will stay in the menu bar.")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 18) {
                    datePicker("Start date", timestamp: $startTimestamp)
                    datePicker("Target date", timestamp: $targetTimestamp)
                    Divider()
                    Picker("Format", selection: $displayFormat) {
                        Text("Weeks + days").tag("Weeks + days")
                        Text("Days").tag("Days")
                        Text("Weeks").tag("Weeks")
                        Text("Months + days").tag("Months + days")
                    }
                    Picker("Appearance", selection: $appearance) {
                        Text("System").tag("System")
                        Text("Light").tag("Light")
                        Text("Dark").tag("Dark")
                    }
                    Toggle("Midnight theme", isOn: $midnightTheme)
                }
                .padding(20)
                .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 16))
                .frame(maxWidth: 500, alignment: .leading)

                HStack(spacing: 12) {
                    Button("Start countdown") {
                        hasCompletedSetup = true
                        onNavigate(.overview)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    Text("\(formatRemaining(daysRemaining, format: displayFormat)) until \(targetDate.formatted(date: .abbreviated, time: .omitted))")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(38)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func datePicker(_ title: String, timestamp: Binding<Double>) -> some View {
        DatePicker(title, selection: Binding(
            get: { Date(timeIntervalSince1970: timestamp.wrappedValue) },
            set: { timestamp.wrappedValue = Calendar.current.startOfDay(for: $0).timeIntervalSince1970 }
        ), displayedComponents: .date)
        .datePickerStyle(.compact)
    }
}

private struct SettingsScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    let onNavigate: (CountdownPage) -> Void
    @AppStorage("countdownStart") private var startTimestamp = Date.now.timeIntervalSince1970
    @AppStorage("countdownTarget") private var targetTimestamp = Date.now.addingTimeInterval(30 * 86400).timeIntervalSince1970
    @AppStorage("displayFormat") private var displayFormat = "Weeks + days"
    @AppStorage("appearance") private var appearance = "System"
    @AppStorage("midnightTheme") private var midnightTheme = false
    @AppStorage("showDaysPassed") private var showDaysPassed = true
    @AppStorage("progressPalette") private var progressPalette = "Ocean"

    var body: some View {
        Form {
            Section {
                datePicker("Start date", timestamp: $startTimestamp)
                datePicker("Target date", timestamp: $targetTimestamp)
            } header: {
                Label("Countdown dates", systemImage: "calendar")
            } footer: {
                Text("Progress starts at 0% on the start date and reaches 100% at the end of the target date.")
            }

            Section {
                Picker("Remaining time", selection: $displayFormat) {
                    Text("Weeks + days").tag("Weeks + days")
                    Text("Days").tag("Days")
                    Text("Weeks").tag("Weeks")
                    Text("Months + days").tag("Months + days")
                }
                Picker("Appearance", selection: $appearance) {
                    Text("System").tag("System")
                    Text("Light").tag("Light")
                    Text("Dark").tag("Dark")
                }
                Toggle("Midnight theme", isOn: $midnightTheme)
            } header: {
                Label("Display", systemImage: "slider.horizontal.3")
            }

            Section {
                Toggle("Show days passed and left", isOn: $showDaysPassed)
            } header: {
                Label("Progress details", systemImage: "chart.bar")
            }

            Section {
                Picker("Color palette", selection: $progressPalette) {
                    ForEach(CountdownProgressPalette.allCases) { palette in
                        let preview = CountdownProgressColors.colors(for: palette.rawValue, colorScheme: colorScheme)
                        HStack(spacing: 6) {
                            Circle().fill(preview.passed).frame(width: 8, height: 8)
                            Circle().fill(preview.left).frame(width: 8, height: 8)
                            Text(palette.rawValue)
                        }
                        .tag(palette.rawValue)
                    }
                }
                let colors = CountdownProgressColors.colors(for: progressPalette, colorScheme: colorScheme)
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "circle.fill").foregroundStyle(colors.passed)
                        Text("Passed")
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        Image(systemName: "circle.fill").foregroundStyle(colors.left)
                        Text("Left")
                    }
                }
                .font(.system(size: 12))
            } header: {
                Label("Progress bar colors", systemImage: "paintpalette")
            } footer: {
                Text("Choose a matching pair for the passed and remaining portions.")
            }

            Section {
                Button("Done") { onNavigate(.overview) }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .formStyle(.grouped)
        .padding(24)
        .frame(maxWidth: 620, alignment: .leading)
        .navigationTitle("Settings")
    }

    private func datePicker(_ title: String, timestamp: Binding<Double>) -> some View {
        DatePicker(title, selection: Binding(
            get: { Date(timeIntervalSince1970: timestamp.wrappedValue) },
            set: { timestamp.wrappedValue = Calendar.current.startOfDay(for: $0).timeIntervalSince1970 }
        ), displayedComponents: .date)
    }
}

private struct OverviewScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    let onNavigate: (CountdownPage) -> Void
    @AppStorage("countdownStart") private var startTimestamp = Date.now.timeIntervalSince1970
    @AppStorage("countdownTarget") private var targetTimestamp = Date.now.addingTimeInterval(30 * 86400).timeIntervalSince1970
    @AppStorage("displayFormat") private var displayFormat = "Weeks + days"
    @AppStorage("showDaysPassed") private var showDaysPassed = true
    @AppStorage("progressPalette") private var progressPalette = "Ocean"
    @AppStorage("dayRefreshToken") private var dayRefreshToken = 0.0

    private var progressColors: ProgressColorPair { CountdownProgressColors.colors(for: progressPalette, colorScheme: colorScheme) }
    private var refreshedNow: Date {
        _ = dayRefreshToken
        return .now
    }
    private var startDate: Date { Date(timeIntervalSince1970: startTimestamp) }
    private var targetDate: Date { Date(timeIntervalSince1970: targetTimestamp) }
    private var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: refreshedNow), to: Calendar.current.startOfDay(for: targetDate)).day ?? 0)
    }
    private var dayCounts: CountdownDayCounts {
        CountdownDayCounts(start: startDate, target: targetDate, now: refreshedNow)
    }
    private var progress: Double {
        let targetEnd = Calendar.current.startOfDay(for: targetDate).addingTimeInterval(86400)
        let span = targetEnd.timeIntervalSince(startDate)
        guard span > 0 else { return refreshedNow >= targetEnd ? 1 : 0 }
        return min(1, max(0, refreshedNow.timeIntervalSince(startDate) / span))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("YOUR COUNTDOWN")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .tracking(1.4)
                        .foregroundStyle(.secondary)
                    Text(targetDate.formatted(date: .long, time: .omitted))
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Settings") { onNavigate(.settings) }
                    .buttonStyle(.bordered)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(daysRemaining == 0 ? "Today is the day" : formatRemaining(daysRemaining, format: displayFormat))
                    .font(.system(size: 48, weight: .regular, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Text("remaining")
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 26)

            VStack(spacing: 10) {
                CountdownProgressBar(value: progress, tint: .accentColor, showsSplit: showDaysPassed, passedTint: progressColors.passed, leftTint: progressColors.left)
                HStack {
                    Text("\(Int((progress * 100).rounded()))% passed")
                    Spacer()
                    Text("\(100 - Int((progress * 100).rounded()))% left")
                }
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(.secondary)
                if showDaysPassed {
                    HStack {
                        Text("\(dayCounts.passed) days passed")
                        Spacer()
                        Text("\(dayCounts.left) days left")
                    }
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 0) {
                dateSummary("START", date: startDate)
                Spacer()
                Image(systemName: "arrow.right")
                    .foregroundStyle(.tertiary)
                Spacer()
                dateSummary("TARGET", date: targetDate)
            }
            .padding(18)
            .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 14))

            Spacer(minLength: 0)
            HStack {
                Label("Visible in your menu bar", systemImage: "menubar.dock.rectangle")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Edit dates") { onNavigate(.settings) }
                    .buttonStyle(.plain)
                    .foregroundStyle(Color.accentColor)
            }
        }
        .padding(34)
        .frame(maxWidth: 700, maxHeight: .infinity, alignment: .leading)
        .navigationTitle("Overview")
    }

    private func dateSummary(_ title: String, date: Date) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 9, weight: .medium, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(.secondary)
            Text(date.formatted(date: .abbreviated, time: .omitted))
                .font(.system(size: 13, design: .rounded))
        }
    }
}

private struct AboutScreen: View {
    private var versionDescription: String {
        guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              !version.isEmpty else { return "macOS 13+" }
        return "Version \(version) · macOS 13+"
    }

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "hourglass")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(Color.accentColor)
            Text("Countdown")
                .font(.system(size: 25, weight: .regular, design: .rounded))
            Text("A small, quiet countdown for your Mac menu bar.")
                .foregroundStyle(.secondary)
            Text(versionDescription)
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("About")
    }
}

private func midnightBackground(for scheme: ColorScheme) -> Color {
    scheme == .dark
        ? Color(red: 0.075, green: 0.09, blue: 0.14)
        : Color(red: 0.94, green: 0.96, blue: 1)
}

private func appearanceColorScheme(for appearance: String) -> ColorScheme? {
    switch appearance {
    case "Light": .light
    case "Dark": .dark
    default: nil
    }
}
