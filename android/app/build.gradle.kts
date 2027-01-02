import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keyPropertiesFile = rootProject.file("key.properties")
val keyProperties = Properties()
val hasKeyProperties = keyPropertiesFile.exists()
if (hasKeyProperties) {
    FileInputStream(keyPropertiesFile).use { keyProperties.load(it) }
}
val requireReleaseSigning =
    (project.findProperty("zelomuroRequireReleaseSigning") as? String)?.toBoolean() == true

val ruleTrustAnchorFile = rootProject.file("rule_trust_anchor.properties")
val ruleTrustAnchorProps = Properties()
if (ruleTrustAnchorFile.exists()) {
    FileInputStream(ruleTrustAnchorFile).use { ruleTrustAnchorProps.load(it) }
}
val ruleTrustAnchorSpki = (
    (project.findProperty("zelomuroRulePubKey") as? String)
        ?: ruleTrustAnchorProps.getProperty("publicKeySpkiBase64")
        ?: ""
).trim().replace("\"", "")

android {
    namespace = "online.prinako.zelomuro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
        aidl = true
    }

    packaging {
        jniLibs {
            // Required so libzelomuro_shell.so is extracted to nativeLibraryDir for exec().
            useLegacyPackaging = true
        }
    }

    bundle {
        language {
            // Keep EN and pt-BR resources in every Play install so the in-app
            // language selector works regardless of system locale.
            enableSplit = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "online.prinako.zelomuro"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        buildConfigField("String", "RULE_TRUST_ANCHOR_SPKI", "\"$ruleTrustAnchorSpki\"")
    }

    signingConfigs {
        if (hasKeyProperties) {
            create("release") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            if (hasKeyProperties) {
                signingConfig = signingConfigs.getByName("release")
            } else if (requireReleaseSigning) {
                throw GradleException(
                    "Release signing required (-PzelomuroRequireReleaseSigning=true) but android/key.properties is missing.",
                )
            } else {
                // Local verification fallback only; never ship debug-signed builds.
                signingConfig = signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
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
    // User-authorized Shizuku backend (Apache 2.0, zero telemetry).
    implementation("dev.rikka.shizuku:api:13.1.5")
    implementation("dev.rikka.shizuku:provider:13.1.5")
    // JVM unit-test dependency only (never bundled into release APK).
    testImplementation("junit:junit:4.13.2")
}

// ---------------------------------------------------------------------------
// Rust NDK Cross-Compilation (libzelomuro_core.so + libzelomuro_shell.so)
// ---------------------------------------------------------------------------
val skipRustBuild = (project.findProperty("zelomuroSkipRustBuild") as? String)?.toBoolean() == true

val buildRustNativeLibs = tasks.register("buildRustNativeLibs") {
    group = "build"
    description = "Cross-compiles Rust workspace crates into jniLibs for Android."
    enabled = !skipRustBuild

    val rustDir = rootProject.file("../rust")
    val jniLibsDir = layout.projectDirectory.dir("src/main/jniLibs")
    inputs.dir(rustDir)
    outputs.dir(jniLibsDir)

    doLast {
        val ndkHome = System.getenv("ANDROID_NDK_HOME")
            ?: File(System.getProperty("user.home"), "Android/Sdk/ndk/28.2.13676358").absolutePath
        val toolchainBin = File(ndkHome, "toolchains/llvm/prebuilt/linux-x86_64/bin")
        val cargoBin = File(System.getProperty("user.home"), ".cargo/bin/cargo")
            .takeIf { it.exists() }?.absolutePath ?: "cargo"

        val targets = listOf(
            Triple("aarch64-linux-android", "arm64-v8a", "aarch64-linux-android30-clang"),
            Triple("x86_64-linux-android", "x86_64", "x86_64-linux-android30-clang"),
        )

        for ((rustTriple, abi, clangName) in targets) {
            val clang = File(toolchainBin, clangName)
            if (!clang.exists()) {
                logger.warn("NDK clang not found for $rustTriple at ${clang.absolutePath}; skipping $abi")
                continue
            }
            val envKey = rustTriple.uppercase().replace("-", "_")
            val pb = ProcessBuilder(
                cargoBin,
                "build",
                "--release",
                "--target",
                rustTriple,
                "-p",
                "zelomuro-jni",
                "-p",
                "zelomuro-shell-launcher",
            ).directory(rustDir).inheritIO()
            val env = pb.environment()
            env["CARGO_TARGET_${envKey}_LINKER"] = clang.absolutePath
            env["CC_${rustTriple.replace("-", "_")}"] = clang.absolutePath
            env["AR_${rustTriple.replace("-", "_")}"] = File(toolchainBin, "llvm-ar").absolutePath
            val exit = pb.start().waitFor()
            if (exit != 0) {
                throw GradleException("Rust build failed for $rustTriple with exit code $exit")
            }

            val abiDir = jniLibsDir.dir(abi).asFile
            abiDir.mkdirs()
            val outDir = File(rustDir, "target/$rustTriple/release")
            File(outDir, "libzelomuro_core.so").copyTo(File(abiDir, "libzelomuro_core.so"), overwrite = true)
            File(outDir, "zelomuro-shell-launcher").copyTo(File(abiDir, "libzelomuro_shell.so"), overwrite = true)
        }
    }
}

if (!skipRustBuild) {
    tasks.named("preBuild") {
        dependsOn(buildRustNativeLibs)
    }
}

// Workaround for Flutter 3.50.4: GeneratedPluginRegistrant.java in src/main/java
// includes dev_dependency plugins (integration_test), which Flutter's Gradle plugin
// intentionally excludes from release builds. Strip integration_test from the
// release registrant copy only, keeping debug/integration_test and future runtime
// plugins intact.
val generateReleasePluginRegistrant = tasks.register("generateReleasePluginRegistrant") {
    val inputFile = layout.projectDirectory.file(
        "src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java",
    )
    val outputDir = layout.buildDirectory.dir("generated/releaseRegistrant")
    inputs.file(inputFile)
    outputs.dir(outputDir)

    doLast {
        val outFile = outputDir.get().file("io/flutter/plugins/GeneratedPluginRegistrant.java").asFile
        outFile.parentFile.mkdirs()
        val original = inputFile.asFile.readText()
        val stripped = original.replace(
            Regex(
                """\s*try\s*\{\s*flutterEngine\.getPlugins\(\)\.add\(new dev\.flutter\.plugins\.integration_test\.IntegrationTestPlugin\(\)\);\s*\}\s*catch\s*\(Exception e\)\s*\{[^}]*\}""",
            ),
            "",
        )
        outFile.writeText(stripped)
    }
}

tasks.withType<JavaCompile>().configureEach {
    if (name == "compileReleaseJavaWithJavac") {
        dependsOn(generateReleasePluginRegistrant)
        val registrantOut = layout.buildDirectory.dir("generated/releaseRegistrant")
        doFirst {
            val filtered = source.filter { file ->
                !file.absolutePath.endsWith("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")
            }
            setSource(filtered.plus(fileTree(registrantOut)))
        }
    }
}
