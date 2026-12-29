import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

var releaseVersionName: String = "1.0.0"

android {
    namespace = "com.kasirsimple.quick_cashflow_ledger"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.kasirsimple.quick_cashflow_ledger"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        releaseVersionName = versionName ?: "1.0.0"
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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

tasks.configureEach {
    if (name == "assembleRelease") {
        val apkReleaseDirProvider = layout.buildDirectory.dir("outputs/apk/release")
        val flutterApkDirProvider = layout.buildDirectory.dir("outputs/flutter-apk")
        val shareReleaseDirFile = rootProject.layout.projectDirectory.dir("../../release-apk").asFile

        doLast {
            val apkReleaseDir = apkReleaseDirProvider.get().asFile
            val flutterApkDir = flutterApkDirProvider.get().asFile
            flutterApkDir.mkdirs()
            shareReleaseDirFile.mkdirs()

            apkReleaseDir.listFiles { file ->
                file.isFile && file.name.startsWith("app-") && file.name.endsWith("-release.apk")
            }?.forEach { apk ->
                val abiPart = apk.name.removePrefix("app-").removeSuffix("-release.apk")
                val brandedName = "Q-Kasir-v${releaseVersionName}-${abiPart}.apk"
                apk.copyTo(File(flutterApkDir, brandedName), overwrite = true)
                apk.copyTo(File(shareReleaseDirFile, brandedName), overwrite = true)
            }
        }
    }
}
