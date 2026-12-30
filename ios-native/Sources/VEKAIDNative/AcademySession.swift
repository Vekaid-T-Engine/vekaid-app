import Foundation

/// A session is an immutable ordered queue of distinct curriculum IDs. Recording a
/// saved answer and advancing are separate: the learner can read feedback without
/// losing their place, and the same question can never give two points in one session.
struct AcademyDailyCheckpoint: Codable, Equatable {
    let lessonIDs: [Int]
    let correctFirst: [Bool]
    let position: Int
    let answeredCount: Int
    let wrongIDs: Set<Int>
    let finished: Bool
    let currentReview: AcademyReview?

    var valid: Bool {
        guard (1...100).contains(lessonIDs.count), Set(lessonIDs).count == lessonIDs.count,
              lessonIDs.allSatisfy({ (0..<10_000).contains($0) }), correctFirst.count == lessonIDs.count,
              lessonIDs.indices.contains(position), (position...(position + 1)).contains(answeredCount),
              wrongIDs.isSubset(of: Set(lessonIDs.prefix(answeredCount))) else { return false }
        if finished { return position == lessonIDs.count - 1 && answeredCount == lessonIDs.count && currentReview == nil }
        if answeredCount == position { return currentReview == nil }
        guard let currentReview else { return false }
        return currentReview.correct == !wrongIDs.contains(lessonIDs[position]) &&
            (0...1_000).contains(currentReview.streak) && currentReview.reviewedAt.timeIntervalSinceReferenceDate.isFinite &&
            currentReview.due.timeIntervalSinceReferenceDate.isFinite && currentReview.due >= currentReview.reviewedAt
    }
}

struct AcademySession {
    let lessons: [AcademyLesson]
    private(set) var position = 0
    private(set) var answeredCount = 0
    private(set) var correctCount = 0
    private(set) var finished = false
    private(set) var wrongIDs: Set<Int> = []
    private(set) var correctFirst: [Bool] = []

    init(lessons: [AcademyLesson], startingAt id: Int? = nil) {
        var seen = Set<Int>()
        let unique = lessons.filter { seen.insert($0.id).inserted }
        if let id, let index = unique.firstIndex(where: { $0.id == id }) {
            self.lessons = Array(unique[index...]) + Array(unique[..<index])
        } else {
            self.lessons = unique
        }
        finished = self.lessons.isEmpty
        correctFirst = self.lessons.map { _ in Bool.random() }
    }

    /// Restore without trusting the caller's lesson order: replay the exact saved order
    /// and fail closed when any saved question is missing from the catalogue.
    init?(lessons: [AcademyLesson], checkpoint: AcademyDailyCheckpoint) {
        guard checkpoint.valid else { return nil }
        var byID: [Int: AcademyLesson] = [:]
        for lesson in lessons where byID[lesson.id] == nil { byID[lesson.id] = lesson }
        let ordered = checkpoint.lessonIDs.compactMap { byID[$0] }
        guard ordered.count == checkpoint.lessonIDs.count else { return nil }
        self.lessons = ordered
        position = checkpoint.position
        answeredCount = checkpoint.answeredCount
        wrongIDs = checkpoint.wrongIDs
        correctCount = answeredCount - wrongIDs.count
        finished = checkpoint.finished
        correctFirst = checkpoint.correctFirst
    }

    func checkpoint(review: AcademyReview?) -> AcademyDailyCheckpoint {
        .init(lessonIDs: lessons.map(\.id), correctFirst: correctFirst, position: position,
              answeredCount: answeredCount, wrongIDs: wrongIDs, finished: finished, currentReview: review)
    }

    var current: AcademyLesson? { finished ? nil : lessons[position] }
    var canAdvance: Bool { current != nil && answeredCount == position + 1 }

    @discardableResult
    mutating func recordSavedAnswer(correct: Bool) -> Bool {
        guard !finished, let id = current?.id, answeredCount == position,
              !wrongIDs.contains(id) else { return false }
        answeredCount += 1
        if correct { correctCount += 1 }
        else { wrongIDs.insert(id) }
        return true
    }

    mutating func advance() {
        guard canAdvance else { return }
        if position + 1 == lessons.count { finished = true }
        else { position += 1 }
    }

    /// Keep a due snapshot. A wrong answer remains due for a future session, but
    /// does not block the rest of the current session.
    static func daily(lessons: [AcademyLesson], progress: AcademyProgress) -> [AcademyLesson] {
        let due = progress.due(in: lessons)
        return due.isEmpty ? lessons : due
    }
}

/// These strings are native because the pinned web packs are not modified.
enum AcademySessionCopy {
    enum Key: Int, CaseIterable { case question, next, finish, summary, score, retry, practice, restart, passed, resume, lastResults, checkpointFailed }
    static func text(_ key: Key, locale: String) -> String {
        let rows: [String: [String]] = [
            "fr": ["Question", "Question suivante", "Voir mon bilan", "Session terminée", "Bonnes réponses", "Réviser les erreurs", "Entraînement par domaine", "Nouvelle session", "Réussies", "Reprendre ma session", "Dernier bilan", "Reprise non enregistrée"],
            "en": ["Question", "Next question", "View results", "Session complete", "Correct answers", "Review mistakes", "Practice by domain", "New session", "Correct", "Resume my session", "Last session results", "Resume not saved"],
            "de": ["Frage", "Nächste Frage", "Ergebnis ansehen", "Einheit beendet", "Richtige Antworten", "Fehler wiederholen", "Training nach Thema", "Neue Einheit", "Richtig", "Einheit fortsetzen", "Letztes Ergebnis", "Fortsetzung nicht gespeichert"],
            "es": ["Pregunta", "Siguiente pregunta", "Ver resultados", "Sesión completada", "Respuestas correctas", "Repasar errores", "Práctica por área", "Nueva sesión", "Correctas", "Reanudar mi sesión", "Últimos resultados", "Reanudación no guardada"],
            "it": ["Domanda", "Domanda successiva", "Vedi risultati", "Sessione completata", "Risposte corrette", "Rivedi gli errori", "Esercizi per area", "Nuova sessione", "Corrette", "Riprendi la sessione", "Ultimi risultati", "Ripresa non salvata"],
            "pt": ["Questão", "Próxima questão", "Ver resultados", "Sessão concluída", "Respostas corretas", "Rever erros", "Prática por área", "Nova sessão", "Correctas", "Retomar a sessão", "Últimos resultados", "Retoma não guardada"],
            "nl": ["Vraag", "Volgende vraag", "Bekijk resultaten", "Sessie voltooid", "Juiste antwoorden", "Herhaal fouten", "Oefenen per vakgebied", "Nieuwe sessie", "Correct", "Sessie hervatten", "Laatste resultaten", "Hervatting niet opgeslagen"],
            "ru": ["Вопрос", "Следующий вопрос", "Результаты", "Сессия завершена", "Верные ответы", "Повторить ошибки", "Практика по темам", "Новая сессия", "Верно", "Продолжить сессию", "Последние результаты", "Возобновление не сохранено"],
            "tr": ["Soru", "Sonraki soru", "Sonuçları gör", "Oturum tamamlandı", "Doğru yanıtlar", "Hataları gözden geçir", "Alana göre pratik", "Yeni oturum", "Doğru", "Oturumu sürdür", "Son sonuçlar", "Devam bilgisi kaydedilmedi"],
            "ar": ["سؤال", "السؤال التالي", "عرض النتائج", "اكتملت الجلسة", "الإجابات الصحيحة", "مراجعة الأخطاء", "التدريب حسب المجال", "جلسة جديدة", "صحيحة", "استئناف الجلسة", "آخر النتائج", "لم يتم حفظ الاستئناف"],
            "hi": ["प्रश्न", "अगला प्रश्न", "परिणाम देखें", "सत्र पूरा हुआ", "सही उत्तर", "गलतियों का अभ्यास", "विषय के अनुसार अभ्यास", "नया सत्र", "सही", "सत्र फिर शुरू करें", "पिछले सत्र के परिणाम", "सत्र की स्थिति सहेजी नहीं गई"],
            "ja": ["問題", "次の問題", "結果を見る", "セッション完了", "正答数", "間違いを復習", "分野別練習", "新しいセッション", "正答", "学習を再開", "前回の結果", "再開位置を保存できませんでした"],
            "ko": ["문제", "다음 문제", "결과 보기", "세션 완료", "정답 수", "오답 복습", "분야별 연습", "새 세션", "정답", "세션 이어하기", "최근 결과", "재개 정보가 저장되지 않았습니다"],
            "zh-Hans": ["问题", "下一题", "查看结果", "学习完成", "正确答案", "复习错题", "按领域练习", "新学习", "正确", "继续学习", "上次学习结果", "未保存学习进度"],
            "vi": ["Câu hỏi", "Câu hỏi tiếp theo", "Xem kết quả", "Hoàn thành phiên", "Câu trả lời đúng", "Ôn lỗi", "Luyện tập theo lĩnh vực", "Phiên mới", "Đúng", "Tiếp tục phiên học", "Kết quả gần nhất", "Chưa lưu trạng thái tiếp tục"],
            "id": ["Pertanyaan", "Pertanyaan berikutnya", "Lihat hasil", "Sesi selesai", "Jawaban benar", "Tinjau kesalahan", "Latihan per bidang", "Sesi baru", "Benar", "Lanjutkan sesi", "Hasil sesi terakhir", "Progres lanjutan belum tersimpan"]
        ]
        return (rows[locale] ?? rows["en"]!)[key.rawValue]
    }
}
