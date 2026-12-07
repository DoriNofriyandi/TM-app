plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.dn.galery"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.dn.galery"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
            // Aturan R8: kelas aksara ML Kit yang opsional (compileOnly)
            // tidak ikut dibundel — jangan dianggap error.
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

dependencies {
    // DocumentFile untuk Storage Access Framework (SAF): satu-satunya
    // cara membuat file .nomedia di folder Pictures — trik insert
    // MediaStore.Images untuk .nomedia terbukti gagal di HP user
    // (2026-12-06) dan sudah dihapus.
    implementation("androidx.documentfile:documentfile:1.0.1")
    // Activity Result API untuk Android Photo Picker (multi-select
    // bawaan sistem). ACTION_GET_CONTENT lama mendelegasikan ke
    // aplikasi galeri/file-manager HP, yang di HP user hanya
    // mengizinkan pilih satu foto. 1.9.3 cocok dengan Kotlin 2.4.20
    // + AGP 9.3.1 + compileSdk 37 proyek ini.
    implementation("androidx.activity:activity-ktx:1.9.3")
}

flutter {
    source = "../.."
}
