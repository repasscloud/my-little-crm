plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing is opt-in: only `frk release` (flutter-release-kit) sets
// FRK_RELEASE_SIGNING=1 and the FRK_ANDROID_* values, read from
// ~/.config/flutter-release/my-little-crm/android-signing.env outside the repo.
// Every other build (flutter run, scripts/run.sh, plain `flutter build apk`) uses
// the debug key. If FRK_RELEASE_SIGNING=1 is set but a value is missing, the
// build fails instead of silently using the debug key. See docs/ANDROID-RELEASE.md.
val frkReleaseSigning = providers.environmentVariable("FRK_RELEASE_SIGNING").orNull == "1"
fun frkSigningValue(name: String): String =
    providers.environmentVariable(name).orNull?.takeIf { it.isNotBlank() }
        ?: throw GradleException("FRK_RELEASE_SIGNING=1 but $name is not set. Release with `frk release`.")

android {
    namespace = "com.repasscloud.mylittlecrm"
    // flutter_local_notifications 23 needs compileSdk 37 (#43).
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Required by flutter_local_notifications for scheduled notifications.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.repasscloud.mylittlecrm"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (frkReleaseSigning) {
            create("release") {
                storeFile = file(frkSigningValue("FRK_ANDROID_KEYSTORE"))
                storePassword = frkSigningValue("FRK_ANDROID_STORE_PASSWORD")
                keyAlias = frkSigningValue("FRK_ANDROID_KEY_ALIAS")
                keyPassword = frkSigningValue("FRK_ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Debug key unless `frk release` asked for the release key.
            // Never distribute an APK signed with the debug key.
            signingConfig = signingConfigs.getByName(if (frkReleaseSigning) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
