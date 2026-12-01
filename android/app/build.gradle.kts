import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Whiskword release key: android/key.properties points at key.jks in the
// project root. Loaded once; the build fails loudly if it is missing.
val pantryKeyFile = rootProject.file("key.properties")
val pantryKey: Properties = Properties().apply {
    check(pantryKeyFile.isFile) { "Missing ${pantryKeyFile.path} for release signing" }
    FileInputStream(pantryKeyFile).use(::load)
}
fun pantryKeyValue(name: String): String =
    requireNotNull(pantryKey.getProperty(name)) { "key.properties has no $name" }

android {
    namespace = "com.whiskword.whiskword"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.whiskword.whiskword"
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
        register("whiskPantryKey") {
            storeFile = file(pantryKeyValue("storeFile"))
            storePassword = pantryKeyValue("storePassword")
            keyAlias = pantryKeyValue("keyAlias")
            keyPassword = pantryKeyValue("keyPassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("whiskPantryKey")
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
