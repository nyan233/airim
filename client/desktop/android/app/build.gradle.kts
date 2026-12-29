plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val clientDir = layout.projectDirectory.dir("../../..")
val airimLibraries = layout.buildDirectory.dir("generated/airim/jniLibs")
val airimAbis = mapOf("android-arm64" to "arm64-v8a", "android-x64" to "x86_64")
val targetPlatforms = providers.gradleProperty("target-platform").orNull?.split(",")
val splitPerAbi = providers.gradleProperty("split-per-abi").orNull.toBoolean()

abstract class BuildAirimNative : Exec() {
    @get:OutputDirectory
    abstract val outputDirectory: DirectoryProperty
}

android {
    namespace = "io.airim.airimDesktop"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "io.airim.airimDesktop"
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // Flutter configures splits. AGP rejects using ndk.abiFilters alongside them.
        if (splitPerAbi) {
            require(targetPlatforms?.all { it in airimAbis } == true) {
                "AirIM APK splits require --target-platform=android-arm64,android-x64"
            }
        } else {
            val abis = targetPlatforms?.mapNotNull(airimAbis::get) ?: airimAbis.values
            require(abis.isNotEmpty()) { "AirIM requires android-arm64 or android-x64" }
            ndk.abiFilters.addAll(abis)
        }
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // A smaller download costs an extra extracted copy of the native libraries on device.
    if (providers.environmentVariable("AIRIM_COMPRESS_APK").orNull == "1") {
        packaging.jniLibs.useLegacyPackaging = true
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
    variant.sources.jniLibs?.addGeneratedSourceDirectory(
        buildAirimNative,
        BuildAirimNative::outputDirectory,
    )
}
