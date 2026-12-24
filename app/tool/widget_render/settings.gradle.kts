// Stand-alone render tool for the home-screen widget (not part of the app
// build: android/settings.gradle.kts does not include it). See README.md.
pluginManagement {
    repositories {
        // Google's mirror of Maven Central: repo1/repo.maven.apache.org
        // answer 429 in this build environment.
        maven { url = uri("https://maven-central.storage-download.googleapis.com/maven2") }
        google()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositories {
        maven { url = uri("https://maven-central.storage-download.googleapis.com/maven2") }
        google()
    }
}
plugins {
    id("com.android.library") version "9.1.0" apply false
    id("app.cash.paparazzi") version "2.0.0-alpha05.1" apply false
}
rootProject.name = "widget_render"
