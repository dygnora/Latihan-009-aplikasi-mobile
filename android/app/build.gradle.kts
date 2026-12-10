plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.latihan_009_aplikasi_mobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true  
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.latihan_009_aplikasi_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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

dependencies {                                         
    // Wajib untuk flutter_local_notifications 
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

val releaseApkSource = layout.buildDirectory.file("outputs/apk/release/app-release.apk")
val releaseApkDir = layout.buildDirectory.dir("outputs/apk/release")
val flutterApkDir = layout.buildDirectory.dir("outputs/flutter-apk")

tasks.matching { it.name == "assembleRelease" }.configureEach {
    doLast {
        val sourceApk = releaseApkSource.get().asFile
        if (sourceApk.exists()) {
            val apkTarget = releaseApkDir.get().file("NotificationApp.apk").asFile
            val flutterTarget = flutterApkDir.get().file("NotificationApp.apk").asFile
            apkTarget.parentFile?.mkdirs()
            flutterTarget.parentFile?.mkdirs()
            sourceApk.copyTo(apkTarget, overwrite = true)
            sourceApk.copyTo(flutterTarget, overwrite = true)
        }
    }
}
