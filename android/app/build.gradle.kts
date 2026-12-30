plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "online.prinako.zelomuro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "online.prinako.zelomuro"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
    // JVM unit-test dependency only (never bundled into release APK).
    testImplementation("junit:junit:4.13.2")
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
