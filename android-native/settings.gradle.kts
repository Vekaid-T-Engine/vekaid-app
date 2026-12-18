pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "VEKAIDAndroid"
// Pure-Kotlin shared rules and tokens: its own build, so it also builds and tests without the
// Android SDK (`gradle -p core test`), and the app consumes it as com.vekaid:core.
includeBuild("core")
include(":app")
