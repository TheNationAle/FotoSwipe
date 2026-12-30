plugins { id("com.android.application"); id("org.jetbrains.kotlin.android"); id("org.jetbrains.kotlin.plugin.compose") }
android {
    namespace = "it.personale.fotoswipe"
    compileSdk = 35
    defaultConfig { applicationId = "it.personale.fotoswipe"; minSdk = 30; targetSdk = 35; versionCode = 2; versionName = "1.1" }
    signingConfigs { getByName("debug") { storeFile = file("key.p12"); storeType = "pkcs12"; storePassword = "fotoswipe"; keyAlias = "key"; keyPassword = "fotoswipe" } }
    buildFeatures { compose = true }
    compileOptions { sourceCompatibility = JavaVersion.VERSION_17; targetCompatibility = JavaVersion.VERSION_17 }
    kotlinOptions { jvmTarget = "17" }
}
dependencies {
    implementation(platform("androidx.compose:compose-bom:2024.12.01"))
    implementation("androidx.compose.material3:material3")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("io.coil-kt:coil-compose:2.7.0")
    implementation("io.coil-kt:coil-video:2.7.0")
}
