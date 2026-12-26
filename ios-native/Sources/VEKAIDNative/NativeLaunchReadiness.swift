import Foundation
import SwiftUI
import UserNotifications

/// A device-wide, opt-in reminder. No account data, push server, analytics or badge.
enum NativeAcademyReminder {
    static let identifier = "vekaid.academy.daily-review.v1"

    static func components(hour: Int, minute: Int) -> DateComponents? {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        return DateComponents(hour: hour, minute: minute)
    }

    static func permitted(_ status: UNAuthorizationStatus) -> Bool {
        status == .authorized || status == .provisional || status == .ephemeral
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
    }
    static func text(_ key: Key, _ locale: String) -> String {
        (locale == "fr" ? fr : en)[key.rawValue]
    }
    private static let fr = [
        "Rappels Academy", "Choisis un rappel quotidien sur cet appareil. Rien n’est envoyé à un serveur.", "Heure du rappel", "Enregistrer le rappel", "Désactiver le rappel", "Rappel programmé", "Aucun rappel programmé", "Les notifications sont désactivées dans les réglages iOS.", "Impossible d’enregistrer le rappel. Réessaie.", "Rappel enregistré", "Prends quelques minutes pour poursuivre tes révisions, à ton rythme.",
        "Donner un avis ou proposer une amélioration", "Signaler un problème", "Proposer une fonctionnalité", "Autre retour", "Ton message", "Partager le message", "Inclure la version de l’application", "Le message reste ici avant le partage. Choisis toi-même le destinataire dans le menu iOS ; évite d’inclure des données confidentielles. Rien n’est envoyé automatiquement.", "Maximum 2 000 caractères.",
        "Titre (facultatif)", "Titre : maximum 120 caractères.", "Retours publics et idées", "Consulte les idées existantes, soutiens-les avec une réaction ou suis leur résolution sur GitHub.", "Voir les idées et problèmes", "Proposer publiquement sur GitHub", "Les publications GitHub sont publiques et nécessitent un compte pour participer. Ne partage aucune donnée personnelle ou confidentielle. Ton brouillon n’est pas transmis automatiquement."
    ]
    private static let en = [
        "Academy reminders", "Choose a daily reminder on this device. Nothing is sent to a server.", "Reminder time", "Save reminder", "Turn off reminder", "Reminder scheduled", "No reminder scheduled", "Notifications are disabled in iOS Settings.", "Could not save your reminder. Try again.", "Reminder saved", "Take a few minutes to continue your review at your own pace.",
        "Give feedback or suggest an improvement", "Report a problem", "Suggest a feature", "Other feedback", "Your message", "Share message", "Include app version", "Your message stays here until you share it. Choose the recipient yourself in the iOS share menu; avoid confidential information. Nothing is sent automatically.", "Maximum 2,000 characters.",
        "Title (optional)", "Title: maximum 120 characters.", "Public feedback and ideas", "Browse existing ideas, support them with a reaction or follow their resolution on GitHub.", "Browse ideas and issues", "Post publicly on GitHub", "GitHub posts are public and an account is needed to participate. Do not share personal or confidential information. Your draft is not sent automatically."
    ]
}

struct NativeAcademyReminderView: View {
    let language: NativeShellLocale
    @Environment(\.scenePhase) private var scenePhase
    @State private var time = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var pending = false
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
                    Label(text(pending && NativeAcademyReminder.permitted(authorization) ? .active : .inactive),
                          systemImage: pending && NativeAcademyReminder.permitted(authorization) ? "bell.badge" : "bell.slash")
                        .accessibilityIdentifier("native-reminder-status")
                } else { ProgressView() }
                DatePicker(text(.time), selection: $time, displayedComponents: .hourAndMinute)
                    .accessibilityIdentifier("native-reminder-time")
                Button(text(.enable)) { Task { await save() } }
                    .vekaidSystemAction(emphasis: .primary)
                    .disabled(busy || !ready || authorization == .denied)
                    .accessibilityIdentifier("native-reminder-save")
                if pending {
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
        let center = UNUserNotificationCenter.current()
        do {
            let status = await center.notificationSettings().authorizationStatus
            if status == .notDetermined {
                guard try await center.requestAuthorization(options: [.alert, .sound]) else { await refresh(); return }
            } else if !NativeAcademyReminder.permitted(status) { await refresh(); return }
            let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
            guard let hour = parts.hour, let minute = parts.minute,
                  let components = NativeAcademyReminder.components(hour: hour, minute: minute) else { return }
            let content = UNMutableNotificationContent()
            content.title = "VEKAID · Academy"
            content.body = text(.reminderBody)
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            try await center.add(UNNotificationRequest(identifier: NativeAcademyReminder.identifier, content: content, trigger: trigger))
            await refresh()
            notice = pending ? .scheduled : .failed
        } catch { await refresh(); notice = .failed }
    }

    @MainActor private func cancel() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [NativeAcademyReminder.identifier])
        center.removeDeliveredNotifications(withIdentifiers: [NativeAcademyReminder.identifier])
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
