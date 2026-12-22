import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // Necesita android/app/google-services.json (no se versiona): sin él, no compila.
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.norday.conocimiento"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Nunca se ha publicado: se puede cambiar hasta que esté en Play.
        applicationId = "com.norday.conocimiento"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "entorno"
    productFlavors {
        // La de Play. Su applicationId no cambia una vez publicada:
        // com.norday.conocimiento.
        create("produccion") {
            dimension = "entorno"
            manifestPlaceholders["appLabel"] = "Norday Conocimiento"
        }
        // La de pruebas contra staging: otro applicationId, para tenerla
        // instalada a la vez que la de Play sin sustituirla.
        create("prueba") {
            dimension = "entorno"
            applicationIdSuffix = ".prueba"
            manifestPlaceholders["appLabel"] = "Conocimiento PRUEBA"
        }
    }

    // La clave de subida, en android/key.properties (no va en ningún repo),
    // como Habits y Focus.
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
