import java.util.Properties
import java.util.Base64
import java.net.URI

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeys = Properties().apply {
    val propertiesFile = rootProject.file("key.properties")
    if (propertiesFile.isFile) propertiesFile.inputStream().use { load(it) }
}
mapOf("storeFile" to "BACATEPAT_KEYSTORE_FILE", "storePassword" to "BACATEPAT_KEYSTORE_PASSWORD",
    "keyAlias" to "BACATEPAT_KEY_ALIAS", "keyPassword" to "BACATEPAT_KEY_PASSWORD").forEach { (key, variable) ->
    providers.environmentVariable(variable).orNull?.takeIf { it.isNotBlank() }?.let { releaseKeys.setProperty(key, it) }
}
val releaseKeysComplete = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
    .all { !releaseKeys.getProperty(it).isNullOrBlank() }
val productionApplicationId = providers.gradleProperty("BACATEPAT_APPLICATION_ID").orNull
    ?: providers.environmentVariable("BACATEPAT_APPLICATION_ID").orNull

android {
    namespace = "com.example.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = productionApplicationId ?: "com.example.mobile"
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
            if (releaseKeysComplete) {
                storeFile = rootProject.file(releaseKeys.getProperty("storeFile"))
                storePassword = releaseKeys.getProperty("storePassword")
                keyAlias = releaseKeys.getProperty("keyAlias")
                keyPassword = releaseKeys.getProperty("keyPassword")
            }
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

gradle.taskGraph.whenReady {
    if (allTasks.any { it.project == project && it.name.contains("Release") }) {
        check(releaseKeysComplete) {
            "Release blocked: configure private android/key.properties with the owner's signing credentials. Debug signing is prohibited."
        }
        check(rootProject.file(releaseKeys.getProperty("storeFile")).isFile &&
            releaseKeys.getProperty("keyAlias") != "androiddebugkey") {
            "Release blocked: an existing non-debug signing key is required."
        }
        check(!productionApplicationId.isNullOrBlank() && !productionApplicationId.startsWith("com.example.")) {
            "Release blocked: set -PBACATEPAT_APPLICATION_ID to the approved application ID."
        }
        val defines = (findProperty("dart-defines") as? String).orEmpty()
            .split(',').filter { it.isNotBlank() }
            .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        val apiUrl = defines.firstOrNull { it.startsWith("API_BASE_URL=") }
            ?.substringAfter('=')?.let { URI(it) }
        check(apiUrl != null && apiUrl.scheme == "https" && !apiUrl.host.isNullOrBlank() &&
            apiUrl.host !in listOf("localhost", "127.0.0.1", "10.0.2.2", "::1") &&
            apiUrl.userInfo == null && apiUrl.query == null && apiUrl.fragment == null &&
            apiUrl.path.trimEnd('/').endsWith("/api/v1") && "BACATEPAT_DEMO=true" !in defines) {
            "Release blocked: supply a live HTTPS API_BASE_URL ending /api/v1; demo and loopback origins are prohibited."
        }
    }
}

flutter {
    source = "../.."
}
