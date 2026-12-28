plugins {
    id("org.jetbrains.kotlin.jvm") version "2.1.21"
}

group = "com.vekaid"
version = "1.0.0"

// Bytecode for Java 17 (the Android toolchain), compiled by whatever JDK 17+ is installed.
java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
kotlin { compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) } }

dependencies {
    testImplementation(kotlin("test"))
}

tasks.test {
    useJUnitPlatform()
    // Tests read the shared token and copy files, the single source shared with iOS.
    systemProperty("vekaid.shared", projectDir.resolve("../../shared").absolutePath)
}
