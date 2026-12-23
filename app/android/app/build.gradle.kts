import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de upload da Google Play, lida de android/key.properties (fora do git).
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

// O Android Auto só entra no release a pedido, para não arriscar a revisão da versão pública:
//   flutter build appbundle --release -Pandroid-auto=true
val androidAuto = providers.gradleProperty("android-auto").orNull == "true"
val hasUploadKey = keystoreProperties.getProperty("storeFile") != null

android {
    namespace = "br.com.brito.painel_obd2"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "br.com.brito.painel_obd2"
        // flutter_blue_plus exige API 21+; o mínimo do Flutter já é maior.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        testInstrumentationRunner = "androidx.test.runner.AndroidJUnitRunner"
    }

    // só os idiomas do app: sem isto o Android poderia escolher um que só as bibliotecas têm
    androidResources.localeFilters += listOf("en", "pt", "es")

    if (!androidAuto) sourceSets.getByName("release").manifest.srcFile("src/semAuto/AndroidManifest.xml")

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sem key.properties cai na chave de depuração: compila, mas a Play recusa o upload.
            if (!hasUploadKey) {
                logger.warn("key.properties ausente: release assinado com a chave de DEPURAÇÃO (não serve para a Play).")
            }
            signingConfig = signingConfigs.getByName(if (hasUploadKey) "upload" else "debug")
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
    implementation("androidx.car.app:app:1.8.0")
    implementation("androidx.car.app:app-projected:1.8.0")

    androidTestImplementation("androidx.car.app:app-testing:1.8.0")
    androidTestImplementation("androidx.test:runner:1.6.2")
    androidTestImplementation("androidx.test.ext:junit:1.2.1")
}
