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

val permitirAssinaturaDebugSmoke = habilitarSmokeCi ||
    providers.gradleProperty("allowDebugSignForCiSmoke")
        .map { it.toBoolean() }
        .orElse(false)
        .get()

val tarefaReleaseSolicitada = gradle.startParameter.taskNames.any {
    it.contains("Release", ignoreCase = true)
}

fun executarGitSeguro(vararg argumentos: String): String = runCatching {
    val diretorioRepo = rootProject.projectDir.parentFile
    val execucao = providers.exec {
        workingDir = diretorioRepo
        commandLine("git", *argumentos)
        isIgnoreExitValue = true
    }
    if (execucao.result.get().exitValue == 0) {
        execucao.standardOutput.asText.get().trim()
    } else {
        ""
    }
}.getOrDefault("")

val gitShaCurtoLocal = executarGitSeguro("rev-parse", "--short=8", "HEAD")
    .replace(Regex("[^0-9a-fA-F]"), "")
val arvoreGitSuja = gitShaCurtoLocal.isNotEmpty() &&
    executarGitSeguro("status", "--porcelain").isNotEmpty()
val gitShaBuildLocal = if (arvoreGitSuja) "$gitShaCurtoLocal-dirty" else gitShaCurtoLocal
val gitDataBuildLocal = executarGitSeguro("show", "-s", "--format=%cs", "HEAD")
    .replace(Regex("[^0-9-]"), "")

android {
    namespace = "app.escalada.croquis"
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
        buildConfigField("String", "ARESTA_GIT_SHA", "\"$gitShaBuildLocal\"")
        buildConfigField("String", "ARESTA_GIT_DATA", "\"$gitDataBuildLocal\"")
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
            val configAssinaturaRelease = signingConfigs.getByName("release")
            val possuiChaveReleaseCompleta =
                configAssinaturaRelease.storeFile != null &&
                configAssinaturaRelease.storeFile!!.exists() &&
                !configAssinaturaRelease.keyAlias.isNullOrBlank() &&
                !configAssinaturaRelease.keyPassword.isNullOrBlank() &&
                !configAssinaturaRelease.storePassword.isNullOrBlank()
            if (!possuiChaveReleaseCompleta &&
                tarefaReleaseSolicitada &&
                !permitirAssinaturaDebugSmoke
            ) {
                throw GradleException(
                    "Assinatura oficial de release ausente (key.properties ou variáveis KEY_ALIAS/KEY_PASSWORD/STORE_FILE/STORE_PASSWORD). " +
                        "Para smoke local controlado passe -PallowDebugSignForCiSmoke=true."
                )
            }
            signingConfig = if (possuiChaveReleaseCompleta) {
                configAssinaturaRelease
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
    implementation("com.google.android.gms:play-services-base:18.9.0")
    implementation("com.google.android.play:integrity:1.7.0")
    implementation("com.google.android.play:review-ktx:2.0.2")
    implementation("com.squareup.okhttp3:okhttp:5.5.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.8.1")

    testImplementation("junit:junit:4.13.2")
    testImplementation("com.squareup.okhttp3:mockwebserver:5.5.1")
    testImplementation("com.squareup.okhttp3:okhttp-tls:5.5.1")
}
