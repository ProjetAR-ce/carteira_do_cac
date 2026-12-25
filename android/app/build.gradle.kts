import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Chave de assinatura release: android/key.properties + android/upload-keystore.jks
// ficam FORA do git. Sem eles (ex: outra máquina), o build release cai para a
// chave de debug — bom para testar, mas NUNCA distribua um APK assinado assim:
// trocar a chave depois obriga os usuários a desinstalar (perdendo os dados).
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "br.com.carteiracac.carteira_cac"
    // file_picker (via flutter_plugin_android_lifecycle) exige compileSdk 36+.
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Identidade do app nas lojas: não pode mudar depois da publicação.
        applicationId = "br.com.carteiracac.carteira_cac"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        multiDexEnabled = true
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystoreProperties.isNotEmpty()) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (keystoreProperties.isNotEmpty()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // R8 desativado: o encolhedor/ofuscador é a causa clássica de
            // crash na inicialização só em release (classes de plugins
            // removidas). O custo é apenas um APK maior — aceitável.
            // Para reativar no futuro, será preciso testar com regras
            // -keep para cada plugin.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

// Aviso bem visível quando o release sai com a chave de debug.
gradle.taskGraph.whenReady {
    val buildingRelease = allTasks.any {
        it.project == project && it.name in setOf("packageRelease", "bundleRelease", "assembleRelease")
    }
    if (buildingRelease && keystoreProperties.isEmpty()) {
        logger.warn(
            """
            ************************************************************
            ATENÇÃO: android/key.properties não encontrado.
            Este release está assinado com a chave de DEBUG e NÃO serve
            para distribuir (nem na Play Store, nem por link).
            ************************************************************
            """.trimIndent()
        )
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}
