import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. Locally: android/key.properties (never commit it). In CI: the
// ANDROID_KEYSTORE_* secrets (see .github/workflows/release.yml). Without either,
// release builds fall back to the debug key so `flutter run --release` still works,
// but Play Console will refuse that upload.
val keyProps = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
fun signingValue(prop: String, env: String): String? = keyProps.getProperty(prop) ?: System.getenv(env)
val releaseStoreFile = signingValue("storeFile", "ANDROID_KEYSTORE_PATH")

android {
    namespace = "com.umigo.umigo"
    compileSdk = 37 // permission_handler needs 37+
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Play package name. It can never change once the first build is uploaded.
        applicationId = "com.umigo.umigo"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24 // LiveKit WebRTC needs 21+, 24 keeps camera APIs simple
        targetSdk = 36 // Google Play: new apps and updates must target Android 16 (API 36)
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    packaging {
        jniLibs {
            pickFirsts += "lib/*/libmars-face-kit.so"
            pickFirsts += "lib/*/libc++_shared.so"
        }
    }

    signingConfigs {
        if (releaseStoreFile != null) {
            create("release") {
                storeFile = file(releaseStoreFile)
                storePassword = signingValue("storePassword", "ANDROID_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "ANDROID_KEY_ALIAS")
                keyPassword = signingValue("keyPassword", "ANDROID_KEY_PASSWORD")
            }
        }
    }

    lint {
        // AGP's release lint crashes (NoSuchMethodError in its Java doc parser) while analysing
        // in_app_purchase_android's BillingClientFactory.java, a bug in lint itself, not in our code.
        // Lint still runs with `./gradlew lint`; this only stops it from failing the release build.
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            // R8 shrinking (Play vitals counts DEX size from Feb 2027)
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
    // live camera filters (beauty, looks, AR stickers)
    implementation(project(":gpupixel"))
    // same WebRTC build flutter_webrtc uses, so the filter can read and make video frames
    implementation("io.github.webrtc-sdk:android:150.7871.04")
    // face mesh for AR masks (Apache-2.0); model in src/main/assets/mediapipe
    implementation("com.google.mediapipe:tasks-vision:0.10.26")
}
