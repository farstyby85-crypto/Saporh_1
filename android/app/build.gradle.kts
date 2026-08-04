import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing: prefer android/key.properties, else android/signing/key.properties
val keystoreProperties = Properties()
val keystorePropertiesFile = listOf(
    rootProject.file("key.properties"),
    rootProject.file("signing/key.properties"),
).firstOrNull { it.exists() } ?: rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.sabora.sabora"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.sabora.sabora"
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            check(keystorePropertiesFile.exists()) {
                "Missing signing config — copy android/signing/key.properties.example to android/key.properties and add your local keystore. Refusing debug-signed release builds."
            }
            val alias = keystoreProperties["keyAlias"] as? String
            val keyPass = keystoreProperties["keyPassword"] as? String
            val storePass = keystoreProperties["storePassword"] as? String
            val storePath = keystoreProperties["storeFile"] as? String
            check(!alias.isNullOrBlank() && !keyPass.isNullOrBlank() && !storePass.isNullOrBlank() && !storePath.isNullOrBlank()) {
                "android/key.properties must define keyAlias, keyPassword, storePassword, storeFile"
            }

            keyAlias = alias
            keyPassword = keyPass
            storePassword = storePass
            // Resolve relative to android/app/ first, then android/
            val fromApp = file(storePath)
            val fromRoot = rootProject.file(storePath)
            storeFile = when {
                fromApp.exists() -> fromApp
                fromRoot.exists() -> fromRoot
                else -> fromApp
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}
