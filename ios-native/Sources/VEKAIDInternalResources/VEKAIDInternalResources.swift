import Foundation

/// Data of the owner space (perimeters B and C): the owner's projects and agents catalogue,
/// the board of his pull requests and the engineering playbook. Linked ONLY by the internal app
/// (com.vekaid.app.internal), which installs it at launch with
/// `NativeInternalResources.install(VEKAIDInternalResources.url)`. The commercial app does not
/// link this product, so none of these files is in its bundle (ios-native/BUILD-VARIANTS.md).
public enum VEKAIDInternalResources {
    public static func url(_ name: String) -> URL? {
        Bundle.module.url(forResource: name, withExtension: "json")
    }
}
