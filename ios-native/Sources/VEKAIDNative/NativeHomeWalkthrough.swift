import SwiftUI

/// Device-local onboarding preference, matching the existing onboarding scope.
enum NativeHomeWalkthrough: Int {
    static let preferenceKey = "vekaid.native.homeWalkthrough.v1"
    case inactive, missions, academy, finished

    func visitingWork() -> Self { self == .missions ? .academy : self }
    func visitingAcademy() -> Self {
        self == .missions || self == .academy ? .finished : self
    }

    func message(_ locale: String) -> String? {
        let row = Self.labels[locale] ?? Self.labels["en"]!
        switch self {
        case .missions: return row[0]
        case .academy: return row[1]
        case .inactive, .finished: return nil
        }
    }

    static func replayTitle(_ locale: String) -> String {
        (labels[locale] ?? labels["en"]!)[2]
    }

    static func hasCompleteCopy(_ locale: String) -> Bool {
        guard let row = labels[locale], row.count == 3 else { return false }
        return row.allSatisfy { !$0.isEmpty }
    }

    private static let labels: [String: [String]] = [
        "fr": ["Ouvrez Missions pour créer ou reprendre votre travail.", "Ouvrez l’Académie pour choisir un parcours et commencer à apprendre.", "Relancer la visite guidée"],
        "en": ["Open Missions to create or resume your work.", "Open Academy to choose a learning path and start learning.", "Restart guided tour"],
        "ar": ["افتح المهام لإنشاء عملك أو متابعته.", "افتح الأكاديمية لاختيار مسار والبدء بالتعلّم.", "إعادة الجولة الإرشادية"],
        "de": ["Öffne Aufgaben, um Arbeit zu erstellen oder fortzusetzen.", "Öffne die Akademie, wähle einen Lernpfad und beginne zu lernen.", "Einführung erneut starten"],
        "es": ["Abre Misiones para crear o retomar tu trabajo.", "Abre la Academia para elegir un itinerario y empezar a aprender.", "Reiniciar visita guiada"],
        "hi": ["काम बनाने या जारी रखने के लिए मिशन खोलें।", "सीखने का रास्ता चुनने और शुरू करने के लिए अकादमी खोलें।", "निर्देशित भ्रमण फिर शुरू करें"],
        "id": ["Buka Misi untuk membuat atau melanjutkan pekerjaan.", "Buka Akademi untuk memilih jalur belajar dan mulai belajar.", "Mulai ulang tur panduan"],
        "it": ["Apri Missioni per creare o riprendere il tuo lavoro.", "Apri l’Accademia per scegliere un percorso e iniziare a imparare.", "Riavvia la visita guidata"],
        "ja": ["ミッションを開いて作業を作成または再開しましょう。", "アカデミーを開き、学習コースを選んで始めましょう。", "ガイドをもう一度見る"],
        "ko": ["미션을 열어 작업을 만들거나 이어서 진행하세요.", "아카데미를 열어 학습 경로를 선택하고 학습을 시작하세요.", "안내 다시 시작"],
        "nl": ["Open Missies om werk aan te maken of te hervatten.", "Open de Academie om een leertraject te kiezen en te beginnen.", "Rondleiding opnieuw starten"],
        "pt": ["Abra Missões para criar ou retomar seu trabalho.", "Abra a Academia para escolher um percurso e começar a aprender.", "Reiniciar visita guiada"],
        "ru": ["Откройте задачи, чтобы создать или продолжить работу.", "Откройте Академию, выберите учебный путь и начните обучение.", "Повторить экскурсию"],
        "tr": ["Çalışma oluşturmak veya sürdürmek için Görevleri açın.", "Öğrenme yolu seçmek ve başlamak için Akademiyi açın.", "Rehberli turu yeniden başlat"],
        "vi": ["Mở Nhiệm vụ để tạo hoặc tiếp tục công việc.", "Mở Học viện để chọn lộ trình và bắt đầu học.", "Bắt đầu lại hướng dẫn"],
        "zh-Hans": ["打开任务，创建或继续你的工作。", "打开学院，选择学习路径并开始学习。", "重新开始引导"]
    ]
}

/// Inline and adjacent to the actual destination; no dimming, spotlight overlay,
/// auto-navigation, animation, focus trap or new dependency. iOS 16 compatible.
struct NativeHomeWalkthroughTip: View {
    let step: NativeHomeWalkthrough
    let language: NativeShellLocale
    let dismiss: () -> Void

    var body: some View {
        if let message = step.message(language.identifier) {
            VEKAIDPanel {
                VStack(alignment: .leading, spacing: 6) {
                    Label {
                        Text(verbatim: message)
                            .font(.subheadline)
                            .foregroundStyle(VEKAIDTheme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: "arrow.down.circle")
                            .foregroundStyle(VEKAIDTheme.accessibleAccent)
                            .accessibilityHidden(true)
                    }
                    .accessibilityIdentifier(step == .missions ? "native-walkthrough-missions" : "native-walkthrough-academy")
                    Button(action: dismiss) {
                        Text(NativeOnboarding.text(.skip, locale: language.identifier))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(VEKAIDTheme.accessibleAccent)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native-walkthrough-skip")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
