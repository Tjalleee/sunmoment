import java.util.Properties

// Release signing: put your keystore details in android/key.properties
// (gitignored). Without it, builds fall back to the debug key, which is fine
// for local testing but NOT for the Play Store. See internal notes.
val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
// The file decides, not one key in it: a key.properties with a typo (or a
// BOM before 'storeFile') must stop the build, never silently sign the
// release with the debug key that Play rejects.
val hasReleaseKey = rootProject.file("key.properties").exists()

// The store's age signal: the one switch is kAgeSignal in lib/config.dart,
// read here as text (as kDeviceLinkForAll below). Off: src/ageSignal/off,
// an empty function, and Google's library is not in the app at all. On:
// src/ageSignal/on with the library. `-P ageSignal=true` compiles and
// tests that half without the switch; tool/age_signal.py checks that Dart,
// Android and iOS agree.
val ageSignal = run {
    val found = Regex("""(?m)^const kAgeSignal = (true|false);$""")
        .findAll(rootProject.file("../lib/config.dart").readText())
        .map { it.groupValues[1] }.toList()
    if (found.size != 1) {
        throw GradleException(
            "lib/config.dart: 'const kAgeSignal = true|false;' " +
                "niet precies één keer gevonden (tool/age_signal.py).",
        )
    }
    found[0] == "true" || project.findProperty("ageSignal")?.toString() == "true"
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "app.sunmoment"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications needs java.time on older Android.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.sunmoment"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        // Review 13 #15: when this reaches 37 (Android 17), add the new
        // local-network permission and a refusal path to the meter screen
        // (internal notes, §5 and §10).
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Only the app's own 23 languages (lib/l10n): the libraries bring texts
    // in about 80 (prestaties-toegankelijkheid-2026-11.md). Hebrew is "iw"
    // on older Android.
    androidResources {
        localeFilters += listOf(
            "ar", "cs", "da", "de", "el", "en", "es", "et", "fi", "fr", "he",
            "iw", "hu", "it", "ja", "lt", "nb", "nl", "pl", "pt", "pt-rBR",
            "ro", "sv", "tr",
        )
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(
                    keystoreProperties.getProperty("storeFile")
                        ?: throw GradleException(
                            "android/key.properties: 'storeFile' ontbreekt of is " +
                                "onleesbaar (typfout of BOM?). Zie internal notes stap 4.",
                        ),
                )
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    // P032-0 (2026-11): plain HTTP (a meter or inverter in the home wifi)
    // and the multicast permission only where device linking can exist:
    // debug, profile, and a release built with DEVICE_LINK=1
    // (tool/release.sh passes -P deviceLink=true). The shop build keeps
    // src/main: HTTPS only (internal notes, 18 November 2026).
    // K9 (23 December 2026): AND every release once linking is public:
    // the one switch is kDeviceLinkForAll in lib/config.dart, read here as
    // text, so the store build can never have linking in Dart without the
    // Android side (or the other way round). tool/koppelen_platform.py
    // checks this file, the manifests and the iOS files against it
    // (internal notes).
    val deviceLinkPublic = run {
        val config = rootProject.file("../lib/config.dart")
        val found = Regex("""(?m)^const kDeviceLinkForAll = (true|false);$""")
            .findAll(config.readText()).map { it.groupValues[1] }.toList()
        if (found.size != 1) {
            throw GradleException(
                "lib/config.dart: 'const kDeviceLinkForAll = true|false;' " +
                    "niet precies één keer gevonden (internal notes).",
            )
        }
        found[0] == "true"
    }
    val deviceLink = deviceLinkPublic ||
        project.findProperty("deviceLink")?.toString() == "true"
    sourceSets.configureEach {
        if (name == "debug" || name == "profile" ||
            (name == "release" && deviceLink)
        ) {
            res.srcDir("src/link/res")
        }
        if (name == "release" && deviceLink) {
            manifest.srcFile("src/link/AndroidManifest.xml")
        }
    }

    sourceSets.getByName("main").kotlin
        .srcDir("src/ageSignal/${if (ageSignal) "on" else "off"}/kotlin")
    if (ageSignal) {
        sourceSets.getByName("test").kotlin.srcDir("src/ageSignal/test/kotlin")
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
    // Google Play In-App Review; the app asks for a rating only at milestones.
    implementation("com.google.android.play:review:2.0.2")
    // Google Play Age Signals, only with kAgeSignal on: which age range
    // the store shares where a law makes that mandatory (AgeSignalChannel.kt).
    if (ageSignal) implementation("com.google.android.play:age-signals:0.0.6")
    // FileProvider: the file of "Naar een nieuwe telefoon" to the share
    // sheet (FileTransfer.kt). 1.17: WindowCompat.enableEdgeToEdge(window)
    // for Android 15 edge to edge (MainActivity.kt); needs compileSdk 36
    // and Android Gradle Plugin 8.9.1 or newer (here 36 and 9.1.0).
    implementation("androidx.core:core:1.17.0")
    // ClockChangeReceiver.kt enqueues the workmanager plugin's worker
    // itself. The same version the plugin brings (workmanager_android).
    implementation("androidx.work:work-runtime:2.11.2")
    // V3: JVM tests of the Quick Settings tile's text (QuickTileTextTest,
    // ./gradlew :app:testDebugUnitTest). Tests only, not in the app.
    testImplementation("junit:junit:4.13.2")
}
