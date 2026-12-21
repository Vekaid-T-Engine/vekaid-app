import Foundation

enum AcademyRoadmap {
    struct Item: Identifiable {
        let id: String
        let title: String
        let url: URL?

        init(_ id: String, _ title: String, _ link: String? = nil) {
            self.id = id
            self.title = title
            self.url = link.flatMap { URL(string: $0) }
        }
    }

    struct Week: Identifiable {
        let id: Int
        let title, dates: String
        let courses, practice: [Item]
    }

    // IDs without a prefix share the existing catalogue status. Keep IDs stable
    // when rearranging the list. Exam preparation never awards an exam badge.
    static let weeks = [
        Week(id: 1, title: "Windows, Active Directory et helpdesk", dates: "21–27 déc. 2026", courses: [
            Item("plan.ad-intro", "Introduction à Active Directory", "https://learn.microsoft.com/fr-fr/training/modules/introduction-to-ad-ds/"),
            Item("plan.ad-admin", "Administrer Active Directory", "https://learn.microsoft.com/fr-fr/training/paths/active-directory-domain-services/"),
            Item("plan.gpo", "Stratégies de groupe GPO", "https://openclassrooms.com/fr/courses/2222496-centralisez-et-securisez-votre-annuaire-active-directory/5245956-prenez-en-main-les-strategies-de-groupe"),
            Item("plan.glpi", "Gestion de parc GLPI", "https://openclassrooms.com/fr/courses/9150071-gerez-votre-parc-informatique-avec-glpi"),
            Item("ad", "Microsoft Applied Skills — Administer Active Directory Domain Services", "https://learn.microsoft.com/fr-fr/credentials/applied-skills/administer-active-directory-domain-services/")
        ], practice: [
            Item("practice.1.1", "Créer un environnement Windows Server de test"),
            Item("practice.1.2", "Créer 10 utilisateurs fictifs"),
            Item("practice.1.3", "Configurer les groupes et permissions"),
            Item("practice.1.4", "Réinitialiser les mots de passe"),
            Item("practice.1.5", "Configurer une GPO"),
            Item("practice.1.6", "Créer et résoudre 10 tickets GLPI")
        ]),
        Week(id: 2, title: "Réseaux et dépannage", dates: "28 déc. 2026 – 3 janv. 2027", courses: [
            Item("cisco-net", "Networking Basics", "https://www.netacad.com/courses/networking-basics"),
            Item("cisco-packet", "Cisco Packet Tracer — premiers pas", "https://www.netacad.com/courses/getting-started-cisco-packet-tracer?courseLang=fr-FR"),
            Item("cisco-intro", "Cisco Introduction to Cybersecurity", "https://www.netacad.com/courses/introduction-to-cybersecurity"),
            Item("plan.it-support", "Cisco IT Support Specialist", "https://www.netacad.com/career-paths/it-support-specialist"),
            Item("plan.network-tech", "Cisco Network Technician", "https://www.netacad.com/career-paths/network-technician")
        ], practice: [
            Item("practice.2.1", "Construire un réseau dans Packet Tracer"),
            Item("practice.2.2", "Configurer DNS et DHCP"),
            Item("practice.2.3", "Créer deux sous-réseaux"),
            Item("practice.2.4", "Configurer un VLAN"),
            Item("practice.2.5", "Analyser son trafic avec Wireshark"),
            Item("practice.2.6", "Diagnostiquer une panne de connexion")
        ]),
        Week(id: 3, title: "Support Apple", dates: "4–10 janv. 2027", courses: [
            Item("plan.apple-support", "Apple Device Support", "https://it-training.apple.com/support/fr/tutorials/course/"),
            Item("plan.apple-deploy", "Apple Deployment and Management", "https://it-training.apple.com/deployment/fr/tutorials/course/"),
            Item("plan.mac-security", "Mac Security Compliance", "https://it-training.apple.com/compliance/tutorials/course/"),
            Item("plan.apple-business", "Apple Business Essentials", "https://it-training.apple.com/tutorials/apt-business-essentials"),
            Item("plan.apple-prep", "Préparation aux examens Apple", "https://training.apple.com/fr/it")
        ], practice: [
            Item("practice.3.1", "Diagnostiquer les pannes courantes sur iPhone"),
            Item("practice.3.2", "Expliquer le MDM"),
            Item("practice.3.3", "Étudier FileVault et le chiffrement"),
            Item("practice.3.4", "Comprendre les sauvegardes Apple"),
            Item("practice.3.5", "Rédiger 5 procédures de dépannage"),
            Item("practice.3.6", "Comparer Windows et macOS")
        ]),
        Week(id: 4, title: "Linux et cybersécurité", dates: "11–17 janv. 2027", courses: [
            Item("plan.lfs101", "Introduction to Linux · LFS101", "https://training.linuxfoundation.org/training/introduction-to-linux/"),
            Item("fortinet", "Fortinet NSE 1", "https://training.fortinet.com/local/staticpage/view.php?page=nse_1"),
            Item("ibm-cyber", "IBM Cybersecurity Fundamentals", "https://skillsbuild.org/learning-catalog/university-catalog?q=Cybersecurity+Fundamentals"),
            Item("cisco-defense", "Cisco Network Defense", "https://www.netacad.com/courses/network-defense?courseLang=fr-FR"),
            Item("openclassrooms", "Découvrir la cybersécurité", "https://openclassrooms.com/fr/courses/8028761-decouvrez-l-univers-de-la-cybersecurite"),
            Item("plan.bandit", "OverTheWire · Bandit", "https://overthewire.org/wargames/bandit/")
        ], practice: [
            Item("practice.4.1", "Installer une VM Ubuntu"),
            Item("practice.4.2", "Administrer des utilisateurs Linux"),
            Item("practice.4.3", "Appliquer des permissions"),
            Item("practice.4.4", "Configurer SSH en laboratoire"),
            Item("practice.4.5", "Lire les journaux système"),
            Item("practice.4.6", "Automatiser une sauvegarde"),
            Item("practice.4.7", "Actualiser le CV avec les acquis vérifiés"),
            Item("practice.4.8", "Ajouter les badges sur LinkedIn"),
            Item("practice.4.9", "Actualiser France Travail"),
            Item("practice.4.10", "Documenter les laboratoires sur GitHub"),
            Item("practice.4.11", "Simuler un entretien technique")
        ]),
        Week(id: 5, title: "Oracle Cloud", dates: "18–24 janv. 2027", courses: [
            Item("oci", "Oracle OCI Foundations Associate", "https://learn.oracle.com/ols/learning-path/become-an-oci-foundations-associate/163512/163541"),
            Item("oci-architect", "Oracle OCI Architect Associate", "https://learn.oracle.com/ols/learning-path/become-an-oci-architect-associate/163512/162234")
        ], practice: [
            Item("practice.5.1", "Comparer IaaS, PaaS et SaaS"),
            Item("practice.5.2", "Étudier les réseaux virtuels"),
            Item("practice.5.3", "Expliquer les permissions IAM"),
            Item("practice.5.4", "Étudier les VM cloud"),
            Item("practice.5.5", "Concevoir une architecture cloud pour VEKAID")
        ]),
        Week(id: 6, title: "Azure et AWS", dates: "25–31 janv. 2027", courses: [
            Item("plan.prep-az900", "Préparation Azure Fundamentals · AZ-900", "https://learn.microsoft.com/fr-fr/credentials/certifications/azure-fundamentals/"),
            Item("plan.prep-sc900", "Préparation Security Fundamentals · SC-900", "https://learn.microsoft.com/fr-fr/credentials/certifications/security-compliance-and-identity-fundamentals/"),
            Item("azure-network", "Microsoft Applied Skills — Secure workloads using Azure networking", "https://learn.microsoft.com/en-us/credentials/applied-skills/configure-secure-workloads-use-azure-virtual-networking/"),
            Item("plan.aws-educate", "AWS Educate", "https://aws.amazon.com/fr/education/awseducate/"),
            Item("plan.aws-builder", "AWS Skill Builder", "https://skillbuilder.aws/"),
            Item("plan.aws-badges", "AWS Digital Badges", "https://aws.amazon.com/training/badges/")
        ], practice: [
            Item("practice.6.1", "Comprendre Microsoft Entra ID"),
            Item("practice.6.2", "Étudier les réseaux Azure"),
            Item("practice.6.3", "Comparer AWS, Azure et Oracle"),
            Item("practice.6.4", "Expliquer la responsabilité partagée"),
            Item("practice.6.5", "Étudier le déploiement d’une application")
        ]),
        Week(id: 7, title: "Python et automatisation", dates: "1–7 févr. 2027", courses: [
            Item("plan.cs50p", "Harvard CS50P", "https://cs50.harvard.edu/python/"),
            Item("plan.kaggle-python", "Kaggle · Python", "https://www.kaggle.com/learn/python"),
            Item("plan.python", "Tutoriel Python en français", "https://docs.python.org/fr/3/tutorial/"),
            Item("plan.json", "Fichiers et JSON", "https://docs.python.org/fr/3/tutorial/inputoutput.html"),
            Item("github", "GitHub Skills", "https://skills.github.com/")
        ], practice: [
            Item("practice.7.1", "Relire et expliquer le Resource Monitor"),
            Item("practice.7.2", "Écrire un script de supervision sans IA au premier essai"),
            Item("practice.7.3", "Lire et modifier un JSON"),
            Item("practice.7.4", "Gérer les exceptions"),
            Item("practice.7.5", "Créer des tests unitaires"),
            Item("practice.7.6", "Générer un rapport système")
        ]),
        Week(id: 8, title: "SQL et support applicatif", dates: "8–14 févr. 2027", courses: [
            Item("plan.sql", "Transact-SQL", "https://learn.microsoft.com/fr-fr/training/paths/get-started-querying-with-transact-sql/"),
            Item("plan.joins", "Jointures SQL", "https://learn.microsoft.com/fr-fr/training/modules/query-multiple-tables-with-joins/"),
            Item("plan.mongodb", "MongoDB Skill Badges", "https://learn.mongodb.com/skills"),
            Item("plan.databricks", "Databricks Fundamentals", "https://www.databricks.com/training/catalog/databricks-fundamentals-accreditation-2308"),
            Item("plan.prep-dp700", "Préparation Fabric · DP-700", "https://learn.microsoft.com/en-us/training/courses/dp-700t00")
        ], practice: [
            Item("practice.8.1", "Créer une base de tickets fictifs"),
            Item("practice.8.2", "Pratiquer SELECT, INSERT, UPDATE et DELETE"),
            Item("practice.8.3", "Effectuer des jointures"),
            Item("practice.8.4", "Calculer des statistiques d’incidents"),
            Item("practice.8.5", "Interroger la base avec Python"),
            Item("practice.8.6", "Créer un tableau croisé dynamique")
        ]),
        Week(id: 9, title: "OpenAI, Anthropic et prompts", dates: "15–21 févr. 2027", courses: [
            Item("plan.openai", "OpenAI AI Foundations", "https://academy.openai.com/fr/public/courses/ai-foundations-dnq5w"),
            Item("claude101", "Claude 101", "https://academy.claude.com/courses/claude-101"),
            Item("claudecode101", "Claude Code 101", "https://academy.claude.com/en/courses/claude-code-101"),
            Item("claudeaction", "Claude Code in Action", "https://academy.claude.com/courses/claude-code-in-action"),
            Item("aifluency", "AI Fluency · Framework and Foundations", "https://academy.claude.com/courses/ai-fluency-framework-foundations"),
            Item("plan.limitations", "AI Capabilities and Limitations", "https://academy.claude.com/courses/ai-capabilities-and-limitations"),
            Item("plan.prompts", "Anthropic · Prompt Engineering", "https://github.com/anthropics/prompt-eng-interactive-tutorial")
        ], practice: [
            Item("practice.9.1", "Améliorer Prompt Master"),
            Item("practice.9.2", "Comparer les structures de prompts"),
            Item("practice.9.3", "Construire une grille d’évaluation"),
            Item("practice.9.4", "Mesurer les erreurs et hallucinations"),
            Item("practice.9.5", "Tester les sorties structurées")
        ]),
        Week(id: 10, title: "API, agents et MCP", dates: "22–28 févr. 2027", courses: [
            Item("mcp", "Introduction au MCP", "https://academy.claude.com/courses/introduction-to-model-context-protocol"),
            Item("plan.mcp-advanced", "MCP Advanced Topics", "https://academy.claude.com/courses/model-context-protocol-advanced-topics"),
            Item("plan.subagents", "Introduction aux subagents", "https://academy.claude.com/courses/introduction-to-subagents"),
            Item("plan.skills", "Introduction aux Agent Skills", "https://academy.claude.com/courses/introduction-to-agent-skills"),
            Item("claudeapi", "Building with the Claude API", "https://academy.claude.com/courses/building-with-the-claude-api"),
            Item("plan.ollama", "API locale Ollama", "https://docs.ollama.com/api/chat"),
            Item("plan.agents", "Hugging Face Agents Course", "https://huggingface.co/learn/agents-course/unit0/introduction"),
            Item("plan.codex101", "Codex 101 · Agentic Coding", "https://academy.openai.com/fr/public/videos/december-03-codex-bootcamp-101-2026-12-03"),
            Item("plan.codex201", "Codex 201 · Team Workflows", "https://academy.openai.com/public/videos/december-10-codex-bootcamp-201-2026-12-11"),
            Item("plan.codex301", "Codex 301 · Advanced Automation", "https://academy.openai.com/public/videos/december-17-codex-bootcamp-301-2026-12-18")
        ], practice: [
            Item("practice.10.1", "Expliquer Qwen en local"),
            Item("practice.10.2", "Étudier le raccordement au coordinateur"),
            Item("practice.10.3", "Examiner les permissions"),
            Item("practice.10.4", "Décrire les échanges entre agents"),
            Item("practice.10.5", "Mesurer les performances locales"),
            Item("practice.10.6", "Expliquer la gestion des quotas")
        ]),
        Week(id: 11, title: "RAG et IA générative", dates: "1–7 mars 2027", courses: [
            Item("oci-ai", "Oracle OCI AI Foundations Associate", "https://learn.oracle.com/ols/learning-path/become-an-oci-ai-foundations-associate/146553/163544"),
            Item("oci-agent", "Oracle Agentic AI Foundations Associate", "https://learn.oracle.com/ols/learning-path/become-an-oracle-agentic-ai-foundations-associate/146553/163239"),
            Item("ibm-ai", "IBM Artificial Intelligence Fundamentals", "https://skillsbuild.org/learning-catalog/university-catalog?q=Artificial+Intelligence+Fundamentals"),
            Item("kaggle", "Kaggle Intro to Machine Learning", "https://www.kaggle.com/learn/intro-to-machine-learning/course"),
            Item("plan.ml", "Google Machine Learning Crash Course", "https://developers.google.com/machine-learning/crash-course"),
            Item("plan.rag", "Hugging Face · Construire un RAG", "https://huggingface.co/learn/cookbook/rag_llamaindex_librarian"),
            Item("plan.chroma", "Chroma · Bases vectorielles", "https://docs.trychroma.com/")
        ], practice: [
            Item("practice.11.1", "VEKAID Knowledge Assistant · Lire des documents"),
            Item("practice.11.2", "Indexer les connaissances"),
            Item("practice.11.3", "Retrouver les passages pertinents"),
            Item("practice.11.4", "Répondre avec Qwen"),
            Item("practice.11.5", "Citer les sources"),
            Item("practice.11.6", "Signaler les informations absentes"),
            Item("practice.11.7", "Tester sans API payante")
        ]),
        Week(id: 12, title: "Cybersécurité et portfolio", dates: "8–14 mars 2027", courses: [
            Item("plan.junior-cyber", "Cisco Junior Cybersecurity Analyst", "https://www.netacad.com/career-paths/junior-cybersecurity-analyst"),
            Item("plan.owasp", "OWASP Top 10", "https://owasp.org/www-project-top-ten/"),
            Item("plan.palo", "Palo Alto Networks Education", "https://www.paloaltonetworks.com/services/education"),
            Item("plan.elastic", "Elastic · Supervision et analyse", "https://www.elastic.co/getting-started"),
            Item("plan.swift", "Develop in Swift", "https://developer.apple.com/tutorials/develop-in-swift"),
            Item("plan.wwdc", "Apple WWDC", "https://developer.apple.com/videos/")
        ], practice: [
            Item("practice.12.1", "Documenter VEKAID"),
            Item("practice.12.2", "Documenter ProofGate"),
            Item("practice.12.3", "Documenter le Resource Monitor"),
            Item("practice.12.4", "Documenter le laboratoire Active Directory"),
            Item("practice.12.5", "Documenter le réseau Cisco"),
            Item("practice.12.6", "Présenter l’assistant RAG"),
            Item("practice.12.7", "Préparer une vidéo de démonstration"),
            Item("practice.12.8", "Actualiser CV et LinkedIn"),
            Item("practice.12.9", "Préparer les entretiens techniques")
        ])
    ]
    static let courses = weeks.flatMap(\.courses)
    static let practice = weeks.flatMap(\.practice)

    static func count(_ items: [Item], in progress: AcademyProgress) -> Int {
        items.filter { progress.certifications[$0.id] == .done }.count
    }
}
