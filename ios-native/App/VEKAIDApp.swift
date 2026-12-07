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

    var body: some Scene {
        WindowGroup { RootView() }
    }
}
