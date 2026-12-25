import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The app's own signing key and its password are outside this repository. How to
// make them is in docs/TECHNICAL.md. FLOWBOARD_SIGNING can name another file.
val signingFile = file(
    System.getenv("FLOWBOARD_SIGNING") ?: "${System.getProperty("user.home")}/.flowboard/signing.properties",
)
val hasOwnKey = signingFile.exists()

android {
    namespace = "com.flowboard.flowboard"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.flowboard.flowboard"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasOwnKey) {
            create("release") {
                val own = Properties().apply { signingFile.inputStream().use { load(it) } }
                fun value(name: String) = own.getProperty(name) ?: error("$signingFile has no line for $name")
                storeFile = signingFile.resolveSibling(value("storeFile"))
                storePassword = value("password")
                keyAlias = value("keyAlias")
                keyPassword = value("password")
            }
        }
    }

    buildTypes {
        release {
            // The debug key keeps `flutter run --release` working for anyone
            // without the app's own key.
            signingConfig = signingConfigs.getByName(if (hasOwnKey) "release" else "debug")
        }
    }
}

if (!hasOwnKey && gradle.startParameter.taskNames.any { it.contains("Release") }) {
    logger.warn("Signed with the DEBUG key, not for publishing: there is no $signingFile.")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
