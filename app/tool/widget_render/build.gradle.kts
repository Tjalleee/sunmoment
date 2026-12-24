plugins {
    id("com.android.library")
    id("app.cash.paparazzi")
}

// The app's real widget resources and SunMomentWidgetViews.kt (copied on
// its own into src/main, gitignored: the other Kotlin files need Flutter).
val app = rootDir.resolve("../../android/app/src/main")
copy {
    from(app.resolve("kotlin/app/sunmoment/SunMomentWidgetViews.kt"))
    into(projectDir.resolve("src/main/kotlin/app/sunmoment"))
}

android {
    namespace = "app.sunmoment"
    compileSdk = 36
    defaultConfig { minSdk = 24 }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    sourceSets["main"].res.srcDir(app.resolve("res"))
}
