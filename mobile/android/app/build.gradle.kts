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
val dartDefines = (findProperty("dart-defines") as? String).orEmpty()
    .split(',').filter { it.isNotBlank() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
val lanBuild = "BACATEPAT_LAN_BUILD=true" in dartDefines
val apiUrl = dartDefines.firstOrNull { it.startsWith("API_BASE_URL=") }
    ?.substringAfter('=')?.let { runCatching { URI(it) }.getOrNull() }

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
        applicationId = if (lanBuild) "id.bacatepat.lantest" else productionApplicationId ?: "com.example.mobile"
        manifestPlaceholders["networkSecurityConfig"] =
            if (lanBuild) "@xml/lan_network_security" else "@xml/prod_network_security"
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
            !rootProject.file(releaseKeys.getProperty("storeFile")).name.equals("debug.keystore", ignoreCase = true) &&
            releaseKeys.getProperty("keyAlias") != "androiddebugkey") {
            "Release blocked: an existing non-debug signing key is required."
        }
        check(lanBuild || (!productionApplicationId.isNullOrBlank() && !productionApplicationId.startsWith("com.example."))) {
            "Release blocked: set -PBACATEPAT_APPLICATION_ID to the approved application ID."
        }
        val apiHost = apiUrl?.host?.lowercase().orEmpty()
        val privateIpv4 = Regex("^(10|127|0|169\\.254|192\\.168|172\\.(1[6-9]|2[0-9]|3[01])|100\\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7]))\\.")
        val validLanUrl = apiUrl?.toString() == "http://192.168.18.49:8000/api/v1"
        val validProductionUrl = apiUrl != null && apiUrl.scheme == "https" && apiHost.isNotBlank() &&
            !privateIpv4.containsMatchIn(apiHost) &&
            apiHost !in listOf("localhost", "::1", "[::1]") &&
            !listOf(".local", ".internal", ".lan", ".home", ".localhost").any { apiHost.endsWith(it) } &&
            !(apiHost.contains(':') && (apiHost.startsWith("fc") || apiHost.startsWith("fd") || apiHost.startsWith("fe80:"))) &&
            apiUrl.userInfo == null && apiUrl.query == null && apiUrl.fragment == null &&
            apiUrl.path.trimEnd('/').endsWith("/api/v1")
        check((lanBuild && validLanUrl || !lanBuild && validProductionUrl) &&
            "BACATEPAT_DEMO=true" !in dartDefines) {
            "Release blocked: supply a live HTTPS API_BASE_URL ending /api/v1; demo and loopback origins are prohibited."
        }
    }
}

flutter {
    source = "../.."
}
