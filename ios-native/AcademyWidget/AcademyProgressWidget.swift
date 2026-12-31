import ActivityKit
import SwiftUI
import WidgetKit

@available(iOS 16.2, *)
struct AcademyProgressWidget: Widget {
    private let destination = URL(string: "vekaid-academy://session")

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AcademyLiveAttributes.self) { context in
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("VEKAID Academy", systemImage: "graduationcap.fill")
                    Spacer()
                    Text("\(context.state.answered) / \(context.state.total)").monospacedDigit()
                }
                ProgressView(value: Double(context.state.answered), total: Double(max(1, context.state.total)))
                Text(context.isStale
                     ? (context.attributes.french ? "Suivi à actualiser" : "Progress may be outdated")
                     : (context.attributes.french ? "Questions traitées" : "Questions answered"))
                    .font(.caption)
            }.padding()
            .tint(Color(red: 0.35, green: 0.68, blue: 1.0))
            .widgetURL(destination)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text("VEKAID Academy").font(.caption) }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.answered)/\(context.state.total)").monospacedDigit()
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(value: Double(context.state.answered), total: Double(max(1, context.state.total)))
                }
            } compactLeading: {
                Image(systemName: "graduationcap.fill")
            } compactTrailing: {
                Text("\(context.state.answered)/\(context.state.total)").font(.caption2).monospacedDigit()
            } minimal: {
                Image(systemName: "graduationcap.fill")
                    .accessibilityLabel("VEKAID Academy")
                    .accessibilityValue("\(context.state.answered) / \(context.state.total)")
            }
            .widgetURL(destination)
        }
    }
}
