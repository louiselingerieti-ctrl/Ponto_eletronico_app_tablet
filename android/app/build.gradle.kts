import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de assinatura da RELEASE, fora do repositório (padrão:
// ~/.ponto-terminal/key.properties, ou o caminho em PONTO_KEY_PROPERTIES).
// Sem ela o build de release falha: nunca sai release assinada com a chave de depuração.
val releaseKey = Properties().apply {
    val path = System.getenv("PONTO_KEY_PROPERTIES")
        ?: "${System.getProperty("user.home")}/.ponto-terminal/key.properties"
    val f = file(path)
    if (f.exists()) f.inputStream().use { load(it) }
}
gradle.taskGraph.whenReady {
    if (releaseKey.isEmpty && allTasks.any { it.name.contains("Release") }) {
        throw GradleException("Chave de release ausente: crie ~/.ponto-terminal/key.properties (ou defina PONTO_KEY_PROPERTIES).")
    }
}

android {
    namespace = "br.com.ponto.ponto_terminal"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "br.com.ponto.ponto_terminal"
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

    signingConfigs {
        create("release") {
            if (!releaseKey.isEmpty) {
                storeFile = file(releaseKey.getProperty("storeFile"))
                storePassword = releaseKey.getProperty("storePassword")
                keyAlias = releaseKey.getProperty("keyAlias")
                keyPassword = releaseKey.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            // O Flutter liga o R8 no release; estas regras mantêm o que o código nativo procura pelo nome.
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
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
    // FileProvider: entrega o APK da atualização ao instalador do Android.
    implementation("androidx.core:core:1.13.1")
}
