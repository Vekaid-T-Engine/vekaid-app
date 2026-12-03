import SwiftUI

struct LaunchIdent: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress = 0.0
    @ScaledMetric(relativeTo: .title3) private var identSize = 196.0

    var body: some View {
        ZStack {
            VEKAIDAtmosphere()
            VStack(spacing: 18) {
                VEKAIDOrbit(sweep: progress)
                    .frame(width: min(identSize, 236), height: min(identSize, 236))
                Text(verbatim: "VEKAID")
                    .font(.headline.weight(.semibold))
                    .tracking(6)
                    .foregroundStyle(VEKAIDTheme.ink)
                    .opacity(reduceMotion ? 1 : 0.65 + 0.35 * progress)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .onAppear {
            if reduceMotion {
                progress = 1
            } else {
                withAnimation(.easeOut(duration: 0.72)) { progress = 1 }
            }
        }
    }
}
