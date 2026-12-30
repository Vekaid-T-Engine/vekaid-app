import SwiftUI
import CryptoKit
import UniformTypeIdentifiers

enum NativeEvidenceEnvelope {
    private struct Payload: Codable {
        let format: String
        let ciphertext: Data
    }
    enum Scope: String, Sendable {
        case evidence = "vekaid.evidence.aesgcm.v1"
        case workspace = "vekaid.workspace.aesgcm.v1"
        case missions = "vekaid.missions.aesgcm.v1"
    }

    static func generate() -> String {
        SymmetricKey(size: .bits256).withUnsafeBytes { Data($0).base64EncodedString() }
    }

    private static func key(_ code: String) throws -> SymmetricKey {
        guard code.utf8.count == 44, let data = Data(base64Encoded: code),
              data.count == 32, data.base64EncodedString() == code else {
            throw NativeEvidenceRegister.Failure.invalid
        }
        return SymmetricKey(data: data)
    }

    static func seal(_ bytes: Data, code: String, scope: Scope = .evidence) throws -> Data {
        let format = scope.rawValue
        guard !bytes.isEmpty, bytes.count <= AcademyWebImport.maxBytes else {
            throw NativeEvidenceRegister.Failure.limit
        }
        let box = try AES.GCM.seal(bytes, using: key(code), authenticating: Data(format.utf8))
        guard let combined = box.combined else { throw NativeEvidenceRegister.Failure.invalid }
        let data = try JSONEncoder().encode(Payload(format: format, ciphertext: combined))
        guard data.count <= AcademyWebImport.maxBytes else { throw NativeEvidenceRegister.Failure.limit }
        return data
    }

    static func open(_ data: Data, code: String, scope: Scope = .evidence) throws -> Data {
        let format = scope.rawValue
        guard !data.isEmpty, data.count <= AcademyWebImport.maxBytes else {
            throw NativeEvidenceRegister.Failure.limit
        }
        let payload = try JSONDecoder().decode(Payload.self, from: data)
        guard payload.format == format else { throw NativeEvidenceRegister.Failure.incompatible }
        return try AES.GCM.open(AES.GCM.SealedBox(combined: payload.ciphertext),
                                using: key(code), authenticating: Data(format.utf8))
    }
}

struct NativeSecureBackupView<Plan: Sendable>: View {
    let french: Bool
    let scope: NativeEvidenceEnvelope.Scope
    let canExport: Bool
    let encode: () throws -> Data
    let decode: @Sendable (Data) throws -> Plan
    let review: (Plan) -> Void
    private var title: String {
        if scope == .workspace { return french ? "Espace de travail" : "Workspace" }
        return scope == .missions ? "Missions" : (french ? "Preuves" : "Evidence")
    }
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var generated = ""
    @State private var confirmation = ""
    @State private var recovery = ""
    @State private var exporting = false
    @State private var importing = false
    @State private var busy = false
    @State private var document: SkillEvidenceBackupDocument?
    @State private var status = ""
    @State private var restoreGeneration = UUID()

    var body: some View {
        NavigationStack {
            Form {
                Section(french ? "Exporter" : "Export") {
                    if scope == .workspace {
                        Text(french ? "Inclut toutes les entrées Notes, Studio et Audit, hors corbeille et fichiers joints. Conserve la clé séparément. Sans elle, la récupération est impossible." : "Includes all Notes, Studio and Audit entries, excluding trash and attachments. Store the key separately. Recovery is impossible without it.")
                    } else if scope == .missions {
                        Text(french ? "Seules les missions sont incluses. Conserve la clé séparément. Sans elle, la récupération est impossible." : "Only missions are included. Keep the key separately. Recovery is impossible without it.")
                    } else {
                        Text(french ? "Seules les fiches de preuve sont incluses. Garde la clé séparément dans un gestionnaire de mots de passe. Sans elle, la récupération est impossible." : "Only evidence records are included. Store the key separately in a password manager. Recovery is impossible without it.")
                    }
                    if generated.isEmpty {
                        Button(french ? "Créer une clé" : "Generate key") {
                            generated = NativeEvidenceEnvelope.generate()
                            status = ""
                        }
                    } else {
                        if phase == .active {
                            Text(verbatim: generated).font(.body.monospaced()).textSelection(.enabled).privacySensitive()
                        }
                        SecureField(french ? "Confirmer la clé sauvegardée" : "Confirm saved key", text: $confirmation)
                            .textInputAutocapitalization(.never).autocorrectionDisabled()
                        Button(french ? "Exporter avec cette clé" : "Export with this key", action: export)
                            .disabled(confirmation != generated)
                    }
                }
                .disabled(!canExport)
                Section(french ? "Restaurer une sauvegarde chiffrée" : "Restore encrypted backup") {
                    SecureField(french ? "Clé de récupération" : "Recovery key", text: $recovery)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button(french ? "Choisir et vérifier le fichier" : "Choose and verify file") {
                        importing = true
                    }.disabled(recovery.utf8.count != 44)
                }
                if busy { ProgressView() }
                if !status.isEmpty { Text(status) }
            }
            .disabled(busy)
            .navigationTitle(title)
            .toolbar {
                Button(french ? "Fermer" : "Close") {
                    clearSecrets()
                    dismiss()
                }.disabled(busy)
            }
        }
        .interactiveDismissDisabled(busy)
        .onDisappear { clearSecrets() }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "vekaid-" + (scope == .workspace ? "workspace" : (scope == .missions ? "missions" : "evidence")) + "-encrypted") { result in
            document = nil
            switch result {
            case .success:
                generated = ""
                confirmation = ""
                status = french ? "Sauvegarde chiffrée exportée." : "Encrypted backup exported."
            case .failure:
                status = french ? "Export non effectué." : "Export did not finish."
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            restore(url)
        }
    }

    private func export() {
        guard !generated.isEmpty, confirmation == generated else { return }
        do {
            let bytes = try encode()
            document = SkillEvidenceBackupDocument(bytes: try NativeEvidenceEnvelope.seal(bytes, code: generated, scope: scope))
            exporting = true
        } catch {
            status = sizeFailure(error)
                ? (french ? "Export impossible : les données dépassent la taille autorisée. Rien n’a été exporté."
                    : "Export failed: the data exceeds the allowed size. Nothing was exported.")
                : (french ? "Export impossible. Vérifie la taille du registre."
                    : "Export failed. Check the register size.")
        }
    }

    private func restore(_ url: URL) {
        let code = recovery
        guard code.utf8.count == 44 else { return }
        let generation = UUID()
        restoreGeneration = generation
        let parse = decode
        let kind = scope
        recovery = ""
        busy = true
        status = ""
        Task { @MainActor in
            defer { busy = false }
            do {
                let plan = try await Task.detached(priority: .userInitiated) {
                    let scoped = url.startAccessingSecurityScopedResource()
                    defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                    let data = try AcademyWebImport.readSelectedFile(url)
                    return try parse(NativeEvidenceEnvelope.open(data, code: code, scope: kind))
                }.value
                guard restoreGeneration == generation else { return }
                review(plan)
            } catch {
                guard restoreGeneration == generation else { return }
                status = sizeFailure(error)
                    ? (french ? "Fichier trop volumineux ou données hors limite. Aucune donnée importée."
                        : "File too large or data over the limit. Nothing was imported.")
                    : (french ? "Vérifie la clé et le fichier. Aucune donnée importée."
                        : "Check the key and file. Nothing was imported.")
            }
        }
    }

    private func clearSecrets() {
        restoreGeneration = UUID()
        generated = ""
        confirmation = ""
        recovery = ""
        document = nil
        status = ""
    }

    private func sizeFailure(_ error: Error) -> Bool {
        if let failure = error as? NativeEvidenceRegister.Failure, failure == .limit { return true }
        if let failure = error as? NativeWorkspace.Rejection, failure == .size || failure == .groupLimit { return true }
        if let failure = error as? NativeMissionWebImport.Failure, failure == .size || failure == .capacity { return true }
        if let failure = error as? AcademyWebImport.Rejection, failure == .size { return true }
        return false
    }
}
