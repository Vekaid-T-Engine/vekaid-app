import Foundation
import SwiftUI
import UserNotifications

/// Mutually exclusive device-wide reminders. No account data, push server or analytics.
enum NativeAcademyReminderMode: String, CaseIterable {
    case daily, inactivity
}

enum NativeAcademyReminder {
    static let modeKey = "vekaid.academy.reminder-mode.v1"
    static let inactivityInterval: TimeInterval = 3 * 24 * 60 * 60

    static func mode(_ defaults: UserDefaults = .standard) -> NativeAcademyReminderMode? {
        defaults.string(forKey: modeKey).flatMap(NativeAcademyReminderMode.init(rawValue:))
    }

    static func trigger(mode: NativeAcademyReminderMode, hour: Int, minute: Int) -> UNNotificationTrigger? {
        switch mode {
        case .daily:
            guard let parts = components(hour: hour, minute: minute) else { return nil }
            return UNCalendarNotificationTrigger(dateMatching: parts, repeats: true)
        case .inactivity:
            return UNTimeIntervalNotificationTrigger(timeInterval: inactivityInterval, repeats: false)
        }
    }

    static let identifier = "vekaid.academy.daily-review.v1"

    static func components(hour: Int, minute: Int) -> DateComponents? {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        return DateComponents(hour: hour, minute: minute)
    }

    static func permitted(_ status: UNAuthorizationStatus) -> Bool {
        status == .authorized || status == .provisional || status == .ephemeral
    }
}

/// Keep settings actions and foreground rearming in one ordered queue. Never request
/// authorization from the lifecycle hook. The existing identifier replaces, not adds, a reminder.
@MainActor
enum NativeReminderScheduler {
    private static var tail: Task<Bool, Never>?

    private static func ordered(_ operation: @escaping @MainActor () async -> Bool) async -> Bool {
        let previous = tail
        let next = Task { @MainActor in
            _ = await previous?.value
            return await operation()
        }
        tail = next
        return await next.value
    }

    private static func schedule(mode: NativeAcademyReminderMode, hour: Int, minute: Int, locale: String) async -> Bool {
        guard let trigger = NativeAcademyReminder.trigger(mode: mode, hour: hour, minute: minute) else { return false }
        let content = UNMutableNotificationContent()
        content.title = "VEKAID · Academy"
        content.body = NativeLaunchCopy.text(mode == .daily ? .reminderBody : .inactivityBody, locale)
        content.sound = .default
        let center = UNUserNotificationCenter.current()
        do {
            try await center.add(UNNotificationRequest(identifier: NativeAcademyReminder.identifier, content: content, trigger: trigger))
            return true
        } catch { return false }
    }

    static func save(mode: NativeAcademyReminderMode, hour: Int, minute: Int, locale: String) async -> Bool {
        await ordered {
            let center = UNUserNotificationCenter.current()
            let status = await center.notificationSettings().authorizationStatus
            if status == .notDetermined {
                guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true else { return false }
            } else if !NativeAcademyReminder.permitted(status) { return false }
            guard await Self.schedule(mode: mode, hour: hour, minute: minute, locale: locale) else { return false }
            UserDefaults.standard.set(mode.rawValue, forKey: NativeAcademyReminder.modeKey)
            return true
        }
    }

    static func cancel() async {
        _ = await ordered {
            UserDefaults.standard.removeObject(forKey: NativeAcademyReminder.modeKey)
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: [NativeAcademyReminder.identifier])
            center.removeDeliveredNotifications(withIdentifiers: [NativeAcademyReminder.identifier])
            return true
        }
    }

    static func opened(locale: String) async {
        guard NativeAcademyReminder.mode() == .inactivity else { return }
        _ = await ordered {
            guard NativeAcademyReminder.mode() == .inactivity else { return false }
            let center = UNUserNotificationCenter.current()
            guard NativeAcademyReminder.permitted(await center.notificationSettings().authorizationStatus) else { return false }
            return await Self.schedule(mode: .inactivity, hour: 0, minute: 0, locale: locale)
        }
    }
}

/// The message is composed locally and shared only by an explicit user action.
enum NativeFeedbackDraft {
    static func make(category: String, message: String, version: String?, title: String = "") -> String? {
        let cleaned = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let subject = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty, cleaned.count <= 2000, subject.count <= 120 else { return nil }
        return (["VEKAID · \(category)"] + (subject.isEmpty ? [] : [subject]) +
                (version.map { ["VEKAID \($0)"] } ?? []) + ["", cleaned]).joined(separator: "\n")
    }
}

/// External public routes only; never put the user's draft or identity in a URL.
enum NativeFeedbackCommunity {
    static let issues = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/issues")!
    static let newIssue = URL(string: "https://github.com/Vekaid-T-Engine/vekaid-app/issues/new")!
}

// French and English for the new features; English fallback for other existing locales.
enum NativeLaunchCopy {
    enum Key: Int, CaseIterable {
        case reminders, reminderDetail, time, enable, disable, active, inactive, denied, failed, scheduled, reminderBody
        case feedback, bug, suggestion, other, message, share, includeVersion, feedbackDetail, tooLong
        case feedbackTitle, titleTooLong, community, publicDetail, browseIdeas, publicPost, publicPrivacy
        case reminderMode, daily, inactivity, inactivityDetail, inactivityBody, waiting, nextReminder
    }
    static func text(_ key: Key, _ locale: String) -> String {
        (locale == "fr" ? fr : en)[key.rawValue]
    }
    private static let fr = [
        "Rappels Academy", "Choisis un seul type de rappel sur cet appareil. Rien n’est envoyé à un serveur.", "Heure du rappel", "Enregistrer le rappel", "Désactiver le rappel", "Rappel programmé", "Aucun rappel programmé", "Les notifications sont désactivées dans les réglages iOS.", "Impossible d’enregistrer le rappel. Réessaie.", "Rappel enregistré", "Prends quelques minutes pour poursuivre tes révisions, à ton rythme.",
        "Donner un avis ou proposer une amélioration", "Signaler un problème", "Proposer une fonctionnalité", "Autre retour", "Ton message", "Partager le message", "Inclure la version de l’application", "Le message reste ici avant le partage. Choisis toi-même le destinataire dans le menu iOS ; évite d’inclure des données confidentielles. Rien n’est envoyé automatiquement.", "Maximum 2 000 caractères.",
        "Titre (facultatif)", "Titre : maximum 120 caractères.", "Retours publics et idées", "Consulte les idées existantes, soutiens-les avec une réaction ou suis leur résolution sur GitHub.", "Voir les idées et problèmes", "Proposer publiquement sur GitHub", "Les publications GitHub sont publiques et nécessitent un compte pour participer. Ne partage aucune donnée personnelle ou confidentielle. Ton brouillon n’est pas transmis automatiquement.",
        "Type de rappel", "Chaque jour", "Après 3 jours d’absence", "Un seul rappel, 72 heures après la dernière activation de VEKAID. Il est reprogrammé à ton retour, sans suivi à distance.", "Envie de reprendre tes révisions ? Retrouve Academy à ton rythme.", "Rappel d’absence choisi · aucun rappel en attente", "Prochain rappel"
    ]
    private static let en = [
        "Academy reminders", "Choose one reminder type on this device. Nothing is sent to a server.", "Reminder time", "Save reminder", "Turn off reminder", "Reminder scheduled", "No reminder scheduled", "Notifications are disabled in iOS Settings.", "Could not save your reminder. Try again.", "Reminder saved", "Take a few minutes to continue your review at your own pace.",
        "Give feedback or suggest an improvement", "Report a problem", "Suggest a feature", "Other feedback", "Your message", "Share message", "Include app version", "Your message stays here until you share it. Choose the recipient yourself in the iOS share menu; avoid confidential information. Nothing is sent automatically.", "Maximum 2,000 characters.",
        "Title (optional)", "Title: maximum 120 characters.", "Public feedback and ideas", "Browse existing ideas, support them with a reaction or follow their resolution on GitHub.", "Browse ideas and issues", "Post publicly on GitHub", "GitHub posts are public and an account is needed to participate. Do not share personal or confidential information. Your draft is not sent automatically.",
        "Reminder type", "Every day", "After 3 days away", "One reminder, 72 hours after VEKAID last became active. It is rescheduled on your return, without remote tracking.", "Ready to resume your review? Return to Academy at your own pace.", "Away reminder selected · no pending reminder", "Next reminder"
    ]
}

struct NativeAcademyReminderView: View {
    let language: NativeShellLocale
    @Environment(\.scenePhase) private var scenePhase
    @State private var time = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var pending = false
    @State private var mode: NativeAcademyReminderMode = .daily
    @State private var savedMode: NativeAcademyReminderMode?
    @State private var nextReminder: Date?
    @State private var authorization = UNAuthorizationStatus.notDetermined
    @State private var ready = false
    @State private var busy = false
    @State private var notice: NativeLaunchCopy.Key?

    private func text(_ key: NativeLaunchCopy.Key) -> String { NativeLaunchCopy.text(key, language.identifier) }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(text(.reminderDetail)).foregroundStyle(.secondary)
                if ready {
                    Label(text(pending && NativeAcademyReminder.permitted(authorization) ? .active :
                               (savedMode == .inactivity && NativeAcademyReminder.permitted(authorization) ? .waiting : .inactive)),
                          systemImage: pending && NativeAcademyReminder.permitted(authorization) ? "bell.badge" : "bell.slash")
                        .accessibilityIdentifier("native-reminder-status")
                    if let nextReminder, NativeAcademyReminder.permitted(authorization) {
                        LabeledContent(text(.nextReminder)) {
                            Text(nextReminder, format: .dateTime.month().day().hour().minute())
                        }
                        .font(.subheadline)
                        .accessibilityIdentifier("native-reminder-next")
                    }
                } else { ProgressView() }
                Picker(text(.reminderMode), selection: $mode) {
                    Text(text(.daily)).tag(NativeAcademyReminderMode.daily)
                    Text(text(.inactivity)).tag(NativeAcademyReminderMode.inactivity)
                }
                .accessibilityIdentifier("native-reminder-mode")
                .disabled(busy || !ready)
                if mode == .daily {
                    DatePicker(text(.time), selection: $time, displayedComponents: .hourAndMinute)
                        .accessibilityIdentifier("native-reminder-time")
                } else {
                    Text(text(.inactivityDetail)).font(.footnote).foregroundStyle(.secondary)
                }
                Button(text(.enable)) { Task { await save() } }
                    .vekaidSystemAction(emphasis: .primary)
                    .disabled(busy || !ready || authorization == .denied)
                    .accessibilityIdentifier("native-reminder-save")
                if pending || savedMode != nil {
                    Button(text(.disable)) { Task { await cancel() } }
                        .disabled(busy)
                        .accessibilityIdentifier("native-reminder-disable")
                }
                if authorization == .denied {
                    Text(text(.denied)).foregroundStyle(.secondary)
                }
                if let notice {
                    Text(text(notice)).font(.footnote)
                        .accessibilityAddTraits(.updatesFrequently)
                }
            }
        }
        .navigationTitle(text(.reminders))
        .task { await refresh() }
        .onChange(of: scenePhase) { phase in
            if phase == .active && !busy { Task { await refresh() } }
        }
    }

    @MainActor private func refresh() async {
        let center = UNUserNotificationCenter.current()
        authorization = await center.notificationSettings().authorizationStatus
        let requests = await center.pendingNotificationRequests()
        let existing = requests.first { $0.identifier == NativeAcademyReminder.identifier }
        pending = existing != nil
        nextReminder = (existing?.trigger as? UNCalendarNotificationTrigger)?.nextTriggerDate()
            ?? (existing?.trigger as? UNTimeIntervalNotificationTrigger)?.nextTriggerDate()
        // Legacy daily reminders remain scheduled even without a saved mode key.
        savedMode = NativeAcademyReminder.mode() ?? (pending ? .daily : nil)
        if let savedMode { mode = savedMode }
        if let trigger = existing?.trigger as? UNCalendarNotificationTrigger,
           let hour = trigger.dateComponents.hour, let minute = trigger.dateComponents.minute,
           let date = Calendar.current.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) {
            time = date
        }
        ready = true
    }

    @MainActor private func save() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        notice = nil
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        let success = await NativeReminderScheduler.save(mode: mode, hour: parts.hour ?? 18,
                                                         minute: parts.minute ?? 0, locale: language.identifier)
        await refresh()
        notice = success && pending ? .scheduled : .failed
    }

    @MainActor private func cancel() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        await NativeReminderScheduler.cancel()
        notice = nil
        await refresh()
    }
}

struct NativeFeedbackView: View {
    let language: NativeShellLocale
    @State private var category: NativeLaunchCopy.Key = .suggestion
    @State private var title = ""
    @State private var message = ""
    @State private var includeVersion = false
    private func text(_ key: NativeLaunchCopy.Key) -> String { NativeLaunchCopy.text(key, language.identifier) }
    private var version: String? {
        guard includeVersion,
              let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String else { return nil }
        return "\(v) (\(b))"
    }

    var body: some View {
        VEKAIDSignatureList(editorial: true) {
            Section {
                Text(text(.feedbackDetail)).font(.subheadline).foregroundStyle(.secondary)
                Picker(text(.feedback), selection: $category) {
                    ForEach([NativeLaunchCopy.Key.bug, .suggestion, .other], id: \.self) { key in
                        Text(text(key)).tag(key)
                    }
                }
                TextField(text(.feedbackTitle), text: $title)
                    .accessibilityIdentifier("native-feedback-title")
                if title.trimmingCharacters(in: .whitespacesAndNewlines).count > 120 {
                    Text(text(.titleTooLong)).foregroundStyle(.secondary)
                }
                TextEditor(text: $message)
                    .frame(minHeight: 140)
                    .accessibilityLabel(text(.message))
                    .accessibilityIdentifier("native-feedback-message")
                if message.count > 2000 { Text(text(.tooLong)).foregroundStyle(.secondary) }
                Toggle(text(.includeVersion), isOn: $includeVersion)
                    .accessibilityIdentifier("native-feedback-version")
                if let draft = NativeFeedbackDraft.make(category: text(category), message: message, version: version, title: title) {
                    ShareLink(item: draft) { Label(text(.share), systemImage: "square.and.arrow.up") }
                        .accessibilityIdentifier("native-feedback-share")
                } else {
                    Button {} label: { Label(text(.share), systemImage: "square.and.arrow.up") }
                        .disabled(true)
                }
            }
            Section(text(.community)) {
                Text(text(.publicDetail)).font(.subheadline).foregroundStyle(.secondary)
                Link(destination: NativeFeedbackCommunity.issues) {
                    Label(text(.browseIdeas), systemImage: "list.bullet.rectangle.portrait")
                }
                .accessibilityIdentifier("native-feedback-public-board")
                Text(text(.publicPrivacy)).font(.footnote).foregroundStyle(.secondary)
                Link(destination: NativeFeedbackCommunity.newIssue) {
                    Label(text(.publicPost), systemImage: "arrow.up.right.square")
                }
                .accessibilityIdentifier("native-feedback-public-post")
            }
        }
        .navigationTitle(text(.feedback))
        .navigationBarTitleDisplayMode(.inline)
    }
}
