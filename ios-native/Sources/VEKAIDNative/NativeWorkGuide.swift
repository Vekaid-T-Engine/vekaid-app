import SwiftUI

/// The commercial Work tab is a local organizer, not a remote executor.
/// The example is editable and goes through the normal mission writer only after Save.
struct NativeWorkGuide: View {
    let language: NativeShellLocale
    let canCreate: Bool
    let save: (Mission) -> Bool
    @State private var draftID = UUID()

    private var fr: Bool { language.identifier == "fr" }
    private func tr(_ french: String, _ english: String) -> String { fr ? french : english }
    private var example: Mission {
        Mission(id: draftID,
                title: tr("Diagnostiquer une connexion réseau", "Troubleshoot a network connection"),
                outcome: tr("Identifier la cause et confirmer que la connexion fonctionne.", "Identify the cause and confirm connectivity works."),
                context: tr("Un PC de test n’accède plus à Internet. Collecter les symptômes, vérifier la connexion, puis isoler le problème.", "A test PC cannot access the Internet. Collect symptoms, check connectivity, then isolate the issue."),
                constraints: tr("Utiliser uniquement un appareil autorisé. Ne pas désactiver les protections.", "Use only an authorized device. Do not disable protections."),
                acceptance: tr("La connexion est rétablie ou la cause est documentée avec une prochaine action.", "Connectivity is restored or the cause is documented with a next action."),
                tests: tr("Vérifier réseau, adresse IP et résolution DNS via les outils disponibles sur le PC.", "Check network, IP address and DNS resolution using tools available on the PC."))
    }

    var body: some View {
        NativeProductCanvas {
            Text(tr("Travail est ton espace d’organisation pour les tâches IT, les projets et les objectifs personnels. Il ne pilote pas ton ordinateur et ne fait pas le travail à ta place.", "Work is your organizer for IT tasks, projects and personal goals. It does not control your computer or do the work for you."))
                .font(.subheadline).foregroundStyle(.secondary)
            NativeProductGroup(tr("1. Choisir une mission", "1. Choose a mission")) {
                Text(tr("Touche Nouvelle mission. Donne un titre clair, par exemple apprendre Linux, corriger une erreur ou préparer une certification. Un titre suffit pour commencer.", "Tap New mission. Enter a clear title such as learn Linux, fix an issue or prepare for a certification. A title is enough to start."))
            }
            NativeProductGroup(tr("2. Préparer puis réaliser", "2. Plan, then do the work")) {
                Text(tr("Ajoute le contexte et le résultat attendu si tu en as besoin. Les vérifications facultatives t’aident à savoir quand la tâche est réellement terminée. Enregistre, puis réalise les actions dans tes propres outils.", "Add context and expected results if needed. Optional checks help determine when the task is truly done. Save, then perform the actions in your own tools."))
            }
            NativeProductGroup(tr("3. Suivre et terminer", "3. Track and finish")) {
                Text(tr("Retrouve tes missions dans Toutes ou Active. Ouvre une mission pour modifier ses détails, ajouter un résultat et une preuve. Marque-la terminée seulement après vérification ; elle apparaît dans Terminée. Tu peux la rouvrir si nécessaire.", "Find missions under All or Active. Open a mission to edit details, add a result and evidence. Mark it done only after checking; it appears under Completed. Reopen it if needed."))
            }
            NativeProductGroup(tr("Essayer avec un exemple", "Try a worked example")) {
                Text(tr("L’exemple prépare un diagnostic réseau, avec un objectif et des vérifications. Tu peux modifier ou annuler le brouillon : rien n’est ajouté tant que tu ne touches pas Enregistrer.", "The example prepares a network diagnosis with a goal and checks. Edit or cancel the draft: nothing is added until you tap Save."))
                NavigationLink {
                    NativeMissionEditor(mission: example, language: language, creating: true) { mission in
                        guard save(mission) else { return false }
                        draftID = UUID()
                        return true
                    }
                } label: {
                    NativeProductRoute(title: tr("Ouvrir l’exemple guidé", "Open guided example"), icon: "square.and.pencil")
                }.buttonStyle(NativeEditorialPressStyle())
                    .disabled(!canCreate)
                    .accessibilityIdentifier("native-work-guide-example")
            }
            NativeProductGroup(tr("À quoi servent les autres outils ?", "What are the other tools for?")) {
                tool("Studio", tr("Prépare des projets image, vidéo ou voix. Crée les médias dans un outil externe, puis consigne le travail.", "Plan image, video or voice projects. Create media in an external tool, then record work."))
                tool("Release & Discover", tr("Vérifie les étapes de préparation d’une publication. Les cases sont des vérifications que tu confirmes toi-même.", "Check publication preparation steps. You confirm each actual check yourself."))
                tool("Workspace", tr("Classe tes notes, ressources et éléments de travail. Utilise Ajouter pour créer une entrée, puis recherche ou exporte si nécessaire.", "Organize notes, resources and work items. Use Add to create an entry, then search or export if needed."))
                tool("Second Brain", tr("Retrouve tes connaissances personnelles, astuces et comptes rendus conservés en notes.", "Find your personal knowledge, tips and reports saved as notes."))
            }
            Text(tr("Tes missions sont enregistrées dans ton espace local VEKAID. N’ajoute pas de secrets. L’affichage d’une mission ou d’une case cochée n’est pas une preuve d’exécution automatique.", "Missions are stored in your local VEKAID space. Do not add secrets. A mission or checked box is not proof of automated execution."))
                .font(.footnote).foregroundStyle(.secondary)
        }.navigationTitle(tr("Guide Travail", "Work guide")).navigationBarTitleDisplayMode(.inline)
    }

    private func tool(_ name: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name).font(.headline)
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
