plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "com.vekaid.app"
    // Google Play requires a recent target API for new apps and updates; check the current
    // level on the target-API page before each submission (CHECKLIST_STORES G02).
    compileSdk = 36

    defaultConfig {
        applicationId = "com.vekaid.app"
        minSdk = 26
        targetSdk = 36
        versionCode = 2
        versionName = "1.0.0"
    }

    // Bundle exactly the packs used by iPhone. No generated copies checked into the app.
    sourceSets.getByName("main").assets.srcDirs(
        "../../ios-native/Sources/VEKAIDNative/AcademyResources",
        "../../ios-native/Sources/VEKAIDNative/BriefingResources",
    )

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"))
            // No signing config in the repository: the release AAB is unsigned until the owner
            // sets up Play App Signing (no key, no secret in GitHub).
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures { compose = true }

    lint {
        abortOnError = true
        checkReleaseBuilds = true
    }
}

kotlin {
    compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) }
}

dependencies {
    implementation("com.vekaid:core")
    implementation(platform("androidx.compose:compose-bom:2025.05.01"))
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-core")
    implementation("androidx.activity:activity-compose:1.10.1")
    implementation("androidx.core:core-ktx:1.16.0")
}
