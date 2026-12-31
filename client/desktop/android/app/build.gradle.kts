import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val clientDir = layout.projectDirectory.dir("../../..")
val airimAbis = mapOf("android-arm64" to "arm64-v8a", "android-x64" to "x86_64")
val targetPlatforms = providers.gradleProperty("target-platform").orNull?.split(",")
val splitPerAbi = providers.gradleProperty("split-per-abi").orNull.toBoolean()
val nativeAbis = targetPlatforms?.mapNotNull(airimAbis::get)?.distinct() ?: airimAbis.values
// Keep old libraries out of the next APK when switching target architectures.
val airimLibraries = layout.buildDirectory.dir("generated/airim/${nativeAbis.joinToString("-")}/jniLibs")
val compressApk = providers.environmentVariable("AIRIM_COMPRESS_APK").orNull
// FirebaseInitProvider also runs when only an FCM receiver is started. Give
// that process the same optional client configuration as Dart, without a
// google-services.json requirement for ordinary MQTT-only builds.
val firebaseResources = mapOf(
    "AIRIM_FIREBASE_PROJECT_ID" to "project_id",
    "AIRIM_FIREBASE_APP_ID" to "google_app_id",
    "AIRIM_FIREBASE_API_KEY" to "google_api_key",
    "AIRIM_FIREBASE_SENDER_ID" to "gcm_defaultSenderId",
)
val firebaseOptions = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(",").mapNotNull {
        val value = String(Base64.getDecoder().decode(it), Charsets.UTF_8)
        val resource = firebaseResources[value.substringBefore('=')] ?: return@mapNotNull null
        val option = value.substringAfter('=', "")
        if (option.isEmpty()) null else resource to option
    }.toMap()

abstract class BuildAirimNative : Exec() {
    @get:OutputDirectory
    abstract val outputDirectory: DirectoryProperty
}

android {
    buildFeatures { resValues = true }
    namespace = "io.github.nyan233.airim"
    compileSdk = maxOf(37, flutter.compileSdkVersion)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        if (firebaseOptions.size == firebaseResources.size) {
            firebaseOptions.forEach { (key, value) -> resValue("string", key, value) }
        }
        applicationId = "io.github.nyan233.airim"
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        require(nativeAbis.isNotEmpty()) { "AirIM requires android-arm64 or android-x64" }
        // Flutter configures splits. AGP rejects using ndk.abiFilters alongside them.
        if (splitPerAbi) {
            require(targetPlatforms?.all { it in airimAbis } == true) {
                "AirIM APK splits support android-arm64 and android-x64 only"
            }
        } else {
            ndk.abiFilters.addAll(nativeAbis)
        }
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Local release APKs use the debug key. Configure signing before distribution.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    val cameraVersion = "1.5.1"
    implementation("androidx.camera:camera-camera2:$cameraVersion")
    implementation("androidx.camera:camera-lifecycle:$cameraVersion")
}

flutter {
    source = "../.."
}

val ndkDirectory = androidComponents.sdkComponents.ndkDirectory
val buildAirimNative by tasks.registering(BuildAirimNative::class) {
    // Go tracks source files, dependencies, and compiler settings in its build cache.
    doNotTrackState("The Go compiler manages incremental builds")
    outputDirectory.set(airimLibraries)
    workingDir = clientDir.asFile
    environment("AIRIM_ANDROID_ABIS", nativeAbis.joinToString(","))
    doFirst {
        environment("ANDROID_NDK_HOME", ndkDirectory.get().asFile.absolutePath)
    }
    if (System.getProperty("os.name").startsWith("Windows")) {
        commandLine(
            "powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File",
            "mobile/build-android.ps1", outputDirectory.get().asFile.absolutePath,
        )
    } else {
        commandLine("bash", "mobile/build-android.sh", outputDirectory.get().asFile.absolutePath)
    }
}

androidComponents.onVariants { variant ->
    // Compressed APKs save download space and extract native libraries at install time.
    if (variant.buildType == "release" || compressApk != null) {
        variant.packaging.jniLibs.useLegacyPackaging.set(compressApk != "0")
    }
    variant.sources.jniLibs?.addGeneratedSourceDirectory(
        buildAirimNative,
        BuildAirimNative::outputDirectory,
    )
}
