plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.workwise"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // -------------------------------
    // ✅ Enable Java 11 + core library desugaring (Kotlin DSL)
    // -------------------------------
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
        // Kotlin DSL uses the 'is' prefix
        isCoreLibraryDesugaringEnabled = true
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.example.workwise"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Kotlin stdlib (keep)
    implementation("org.jetbrains.kotlin:kotlin-stdlib")

    // -------------------------------
    // ✅ Add desugaring library (Kotlin DSL)
    // -------------------------------
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.0.3")
}
