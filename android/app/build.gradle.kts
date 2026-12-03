import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Tandatangan release: android/key.properties (tidak dimasukkan ke git).
// Contoh: android/key.properties.example
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        FileInputStream(keystorePropertiesFile).use { load(it) }
    }
}
val signingKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val hasReleaseKeystore = signingKeys.all { key ->
    val value = keystoreProperties.getProperty(key)?.trim()
    !value.isNullOrEmpty() && !value.startsWith("GANTI_")
}

android {
    namespace = "com.example.eaduan"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // ID unik aplikasi di peranti / Play Store. `namespace` di atas
        // (pakej kod Kotlin, cth. MainActivity) sengaja dikekalkan.
        applicationId = "my.kncircle.eaduan.spr"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Daripada `version:` dalam pubspec.yaml (nama+kod).
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKeystore) {
                // Relatif kepada android/app/
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Build debug tidak terjejas. Build release TIDAK akan jatuh balik
            // ke kunci debug secara senyap; lihat semakan di bawah.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

// Gagalkan build release jika key.properties tiada / belum diisi, supaya APK
// release tidak ditandatangani dengan kunci debug tanpa disedari.
gradle.taskGraph.whenReady {
    val buildsRelease = allTasks.any { task ->
        task.project.path == project.path &&
            task.name.endsWith("Release") &&
            listOf("assemble", "bundle", "package", "sign").any { task.name.startsWith(it) }
    }
    if (buildsRelease && !hasReleaseKeystore) {
        throw GradleException(
            "Tandatangan release belum dikonfigurasi. Salin android/key.properties.example " +
                "kepada android/key.properties dan isi storePassword/keyPassword " +
                "(keystore: android/app/eaduan-spr-release.jks, alias: eaduan-spr).",
        )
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
