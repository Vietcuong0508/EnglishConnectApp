import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val dotenv = Properties()
val dotenvFile = File(rootProject.projectDir.parent, ".env")
if (dotenvFile.exists()) {
    try {
        dotenvFile.inputStream().use { inputStream ->
            dotenv.load(inputStream)
        }
    } catch (_: Exception) {
        // Fallback to default values when .env cannot be parsed.
    }
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.tvc.english_connect"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = dotenv.getProperty("APP_ID") ?: "com.tvc.english_connect"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = dotenv.getProperty("VER_CODE")?.toIntOrNull() ?: flutter.versionCode
        versionName = dotenv.getProperty("VER_NAME") ?: flutter.versionName
    }

    val requireReleaseSigning =
        (project.findProperty("requireReleaseSigning")?.toString()?.toBoolean() == true)
    val releaseStoreFilePath = keystoreProperties.getProperty("storeFile")
    val hasValidReleaseKeystore =
        keystorePropertiesFile.exists() &&
            !releaseStoreFilePath.isNullOrBlank() &&
            file(releaseStoreFilePath).exists()

    if (requireReleaseSigning && !hasValidReleaseKeystore) {
        throw GradleException(
            "Strict store release build requires android/key.properties and a valid keystore file. " +
                "See android/key.properties.example for setup instructions.",
        )
    }

    signingConfigs {
        if (hasValidReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(releaseStoreFilePath!!)
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Uses android/key.properties when present; pass -PrequireReleaseSigning=true for Store AAB builds.
            signingConfig = if (hasValidReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
