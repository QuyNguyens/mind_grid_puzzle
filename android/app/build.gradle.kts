import java.io.File
import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// -----------------------------------------------------------------------------
// 1. Decode Flutter --dart-define arguments (Base64-encoded KEY=VALUE pairs)
// -----------------------------------------------------------------------------
val dartDefines = mutableMapOf<String, String>()
val rawDartDefines = project.findProperty("dart-defines") as? String
if (!rawDartDefines.isNullOrBlank()) {
    rawDartDefines.split(",").forEach { encoded ->
        runCatching {
            val decoded = String(Base64.getDecoder().decode(encoded.trim()), Charsets.UTF_8)
            val eqIdx = decoded.indexOf('=')
            if (eqIdx > 0) {
                dartDefines[decoded.substring(0, eqIdx).trim()] =
                    decoded.substring(eqIdx + 1).trim()
            }
        }
    }
}

// -----------------------------------------------------------------------------
// 2. Resolve AdMob IDs & Production Flag (Fail-Closed on Release)
// -----------------------------------------------------------------------------
val googleSamplePrefix = "ca-app-pub-3940256099942544"
val googleSampleAppId = "ca-app-pub-3940256099942544~3347511713"
val adMobAppIdRegex = Regex("""^ca-app-pub-\d+~\d+$""")
val adMobUnitIdRegex = Regex("""^ca-app-pub-\d+/\d+$""")

val gradleAppId = providers.gradleProperty("app.admobAppId").orNull?.trim()
    ?.takeIf { it.isNotEmpty() }
val dartDefineAppId = dartDefines["ADMOB_ANDROID_APP_ID"]?.takeIf { it.isNotEmpty() }
val envAppId = System.getenv("ADMOB_ANDROID_APP_ID")?.trim()?.takeIf { it.isNotEmpty() }
val resolvedAdMobAppId = gradleAppId ?: dartDefineAppId ?: envAppId

val isProductionEnv = dartDefines["ADMOB_ENV_PRODUCTION"]?.equals("true", ignoreCase = true) == true
val resolvedRewardedAdUnitId = dartDefines["ADMOB_ANDROID_REWARDED_AD_UNIT_ID"]
    ?.takeIf { it.isNotEmpty() }
    ?: dartDefines["ADMOB_REWARDED_AD_UNIT_ID"]?.takeIf { it.isNotEmpty() }

// -----------------------------------------------------------------------------
// 3. Load Release Signing Credentials Securely (key.properties or Env Vars)
//    Never hardcode passwords/keys; never commit android/key.properties or *.jks.
// -----------------------------------------------------------------------------
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

val releaseStoreFilePath = keystoreProperties.getProperty("storeFile")?.trim()
    ?.takeIf { it.isNotEmpty() }
    ?: System.getenv("MINDGRID_KEYSTORE_PATH")?.trim()?.takeIf { it.isNotEmpty() }
val releaseStorePassword = keystoreProperties.getProperty("storePassword")?.trim()
    ?.takeIf { it.isNotEmpty() }
    ?: System.getenv("MINDGRID_KEYSTORE_PASSWORD")?.trim()?.takeIf { it.isNotEmpty() }
val releaseKeyAlias = keystoreProperties.getProperty("keyAlias")?.trim()
    ?.takeIf { it.isNotEmpty() }
    ?: System.getenv("MINDGRID_KEY_ALIAS")?.trim()?.takeIf { it.isNotEmpty() }
val releaseKeyPassword = keystoreProperties.getProperty("keyPassword")?.trim()
    ?.takeIf { it.isNotEmpty() }
    ?: System.getenv("MINDGRID_KEY_PASSWORD")?.trim()?.takeIf { it.isNotEmpty() }

fun resolveKeystoreFile(path: String?): File? {
    if (path.isNullOrBlank()) return null
    val direct = File(path)
    if (direct.isAbsolute) return direct
    val fromRoot = rootProject.file(path)
    if (fromRoot.exists()) return fromRoot
    val fromApp = file(path)
    if (fromApp.exists()) return fromApp
    return fromRoot
}

val releaseKeystoreFile = resolveKeystoreFile(releaseStoreFilePath)
val hasCompleteReleaseSigning =
    releaseKeystoreFile != null &&
        releaseKeystoreFile.exists() &&
        !releaseStorePassword.isNullOrBlank() &&
        !releaseKeyAlias.isNullOrBlank() &&
        !releaseKeyPassword.isNullOrBlank()

android {
    namespace = "com.playmojo.mindgrid"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.playmojo.mindgrid"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = resolvedAdMobAppId ?: googleSampleAppId
    }

    signingConfigs {
        if (hasCompleteReleaseSigning) {
            create("release") {
                storeFile = releaseKeystoreFile
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        debug {
            signingConfig = signingConfigs.getByName("debug")
        }
        release {
            // Never fall back to debug signing on release builds.
            if (hasCompleteReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

// -----------------------------------------------------------------------------
// 4. Fail-Closed Release Verification Guards (Signing + AdMob Config Consistency)
// -----------------------------------------------------------------------------
gradle.taskGraph.whenReady {
    val isReleaseBuild = allTasks.any {
        it.name.contains("Release", ignoreCase = true)
    }
    if (!isReleaseBuild) return@whenReady

    val errors = mutableListOf<String>()

    // 4a. Release Signing Guard
    if (!hasCompleteReleaseSigning) {
        errors.add(
            "Missing or invalid production release signing configuration. " +
                "Create android/key.properties (storeFile, storePassword, keyAlias, keyPassword) " +
                "or set MINDGRID_KEYSTORE_PATH, MINDGRID_KEYSTORE_PASSWORD, " +
                "MINDGRID_KEY_ALIAS, MINDGRID_KEY_PASSWORD. Debug signing is forbidden for release builds."
        )
    }

    // 4b. Production Environment Flag Guard
    if (!isProductionEnv) {
        errors.add(
            "Missing --dart-define=ADMOB_ENV_PRODUCTION=true for release build. " +
                "Refusing to build release without explicit production AdMob mode."
        )
    }

    // 4c. Android App ID Guard & Gradle/Dart Consistency Guard
    if (dartDefineAppId.isNullOrBlank()) {
        errors.add(
            "Missing --dart-define=ADMOB_ANDROID_APP_ID=ca-app-pub-...~... for release build. " +
                "Both AndroidManifest.xml and Dart runtime AdMobConfig must receive the same production App ID."
        )
    }
    if (gradleAppId != null && dartDefineAppId != null && gradleAppId != dartDefineAppId) {
        errors.add(
            "AdMob Android App ID mismatch: -Papp.admobAppId ($gradleAppId) does not match " +
                "--dart-define=ADMOB_ANDROID_APP_ID ($dartDefineAppId)."
        )
    }
    if (resolvedAdMobAppId.isNullOrBlank() ||
        resolvedAdMobAppId.startsWith(googleSamplePrefix) ||
        resolvedAdMobAppId.startsWith("YOUR_") ||
        !adMobAppIdRegex.matches(resolvedAdMobAppId)
    ) {
        errors.add(
            "Invalid or sample AdMob Android App ID ('$resolvedAdMobAppId'). " +
                "Supply a real production ID via --dart-define=ADMOB_ANDROID_APP_ID=ca-app-pub-...~... " +
                "(and optionally matching -Papp.admobAppId=ca-app-pub-...~...)."
        )
    }

    // 4d. Rewarded Ad Unit ID Guard
    if (resolvedRewardedAdUnitId.isNullOrBlank() ||
        resolvedRewardedAdUnitId.startsWith(googleSamplePrefix) ||
        resolvedRewardedAdUnitId.startsWith("YOUR_") ||
        !adMobUnitIdRegex.matches(resolvedRewardedAdUnitId)
    ) {
        errors.add(
            "Invalid or sample Rewarded Ad Unit ID ('$resolvedRewardedAdUnitId'). " +
                "Supply a real production ID via --dart-define=ADMOB_ANDROID_REWARDED_AD_UNIT_ID=ca-app-pub-.../..."
        )
    }

    if (errors.isNotEmpty()) {
        throw GradleException(
            "Mind Grid release build blocked due to ${errors.size} configuration error(s):\n - " +
                errors.joinToString("\n - ")
        )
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
