import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.firebase-perf")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

val habilitarSmokeCi = providers.gradleProperty("arestaSmokeCi")
    .map { it.toBoolean() }
    .orElse(false)
    .get()

android {
    namespace = "com.example.frontend"
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.escalada.croquis"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(26, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        buildConfigField("boolean", "ARESTA_SMOKE_CI", habilitarSmokeCi.toString())
        manifestPlaceholders["usesCleartextTraffic"] = habilitarSmokeCi.toString()
    }

    signingConfigs {
        create("release") {
            val signKeyAlias = System.getenv("KEY_ALIAS") ?: keystoreProperties["keyAlias"] as String?
            val signKeyPassword = System.getenv("KEY_PASSWORD") ?: keystoreProperties["keyPassword"] as String?
            val signStoreFile = System.getenv("STORE_FILE")?.let { file(it) } ?: keystoreProperties["storeFile"]?.let { rootProject.file(it as String) }
            val signStorePassword = System.getenv("STORE_PASSWORD") ?: keystoreProperties["storePassword"] as String?

            keyAlias = signKeyAlias
            keyPassword = signKeyPassword
            storeFile = signStoreFile
            storePassword = signStorePassword
        }
    }

    buildTypes {
        release {
            // Usa a chave oficial de release quando disponível (CI/CD ou key.properties);
            // caso contrário, faz fallback para a chave local de debug para permitir testes locais em --release.
            signingConfig = if (signingConfigs.getByName("release").storeFile != null) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // Símbolos nativos de depuração para desofuscar falhas e ANRs no Google Play Console:
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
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
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.work:work-runtime-ktx:2.9.0")
    implementation("androidx.credentials:credentials:1.3.0")
    implementation("androidx.credentials:credentials-play-services-auth:1.3.0")
    implementation("com.google.android.libraries.identity.googleid:googleid:1.1.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")
}
