plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.astrocall.astrocall"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.astrocall.astrocall"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            isMinifyEnabled = false
            isShrinkResources = false
            ndk {
                debugSymbolLevel = "none"
            }
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

configurations.all {
    resolutionStrategy {
        force("androidx.core:core:1.16.0", "androidx.core:core-ktx:1.16.0")
    }
}

tasks.matching { it.name == "assembleRelease" || it.name == "assembleDebug" }.configureEach {
    doLast {
        val isRelease = name == "assembleRelease"
        val apkName = if (isRelease) "app-release.apk" else "app-debug.apk"
        val subFolder = if (isRelease) "release" else "debug"
        val apkDirOutput = File(project.layout.buildDirectory.get().asFile, "outputs/apk/$subFolder/$apkName")
        val flutterApkOutput = File(project.layout.buildDirectory.get().asFile, "outputs/flutter-apk/$apkName")
        val targetDir = File(rootDir, "../build/app/outputs/flutter-apk")
        // Prefer AGP's outputs/apk/<variant>/<apk> because FlutterPlugin copies to
        // outputs/flutter-apk/ in a subsequent assemble doLast action.
        val finalSrc = if (apkDirOutput.exists()) apkDirOutput else flutterApkOutput
        if (finalSrc.exists()) {
            targetDir.mkdirs()
            finalSrc.copyTo(File(targetDir, apkName), overwrite = true)
            if (isRelease) {
                val rootApk = File(rootDir, "../AstroDashaCare.apk")
                val vName = flutter.versionName ?: "latest"
                val versionedApk = File(rootDir, "../AstroDashaCare_v${vName}.apk")
                finalSrc.copyTo(rootApk, overwrite = true)
                finalSrc.copyTo(versionedApk, overwrite = true)
            }
        }
    }
}
