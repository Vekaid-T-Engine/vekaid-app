#if os(iOS) && canImport(ActivityKit)
import ActivityKit

@available(iOS 16.2, *)
struct AcademyLiveAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let answered: Int
        let total: Int
    }
    let french: Bool
}
#endif
