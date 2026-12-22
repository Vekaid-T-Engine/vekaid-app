import SwiftUI
import VEKAIDNative
#if VEKAID_INTERNAL
import VEKAIDInternalResources
#endif

/// One entry point, two apps (ios-native/BUILD-VARIANTS.md):
/// - VEKAID (com.vekaid.app), the commercial app, does not link VEKAIDInternalResources;
/// - VEKAID Internal (com.vekaid.app.internal) links it and installs it before any view exists.
@main
struct VEKAIDApp: App {
    init() {
        #if VEKAID_INTERNAL
        NativeInternalResources.install(VEKAIDInternalResources.url)
        #endif
    }

    /// Personal data lives in the active space (see NativeAccounts): a change recreates the root.
    @AppStorage(RootView.activeSpaceKey) private var activeSpace = ""

    var body: some Scene {
        WindowGroup {
            RootView().id(activeSpace)
                // A revoked Sign in with Apple closes the account on this device (no stale session).
                .task {
                    await NativeReleaseDiagnostics.shared.start()
                    await NativeAccountMaintenance.revalidate()
                }
        }
    }
}
