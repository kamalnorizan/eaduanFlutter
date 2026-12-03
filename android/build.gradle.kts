allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// Sesetengah plugin lama (cth. gallery_saver_plus, dibawa masuk oleh
// geo_tag_camera) masih menetapkan compileSdk 31, sedangkan dependency
// AndroidX-nya memerlukan 34+. Naikkan compileSdk plugin tersebut ke versi
// Flutter (36). Hanya compileSdk; minSdk/targetSdk plugin tidak diubah.
// Mesti didaftarkan sebelum evaluationDependsOn(":app") di bawah.
subprojects {
    afterEvaluate {
        val android = extensions.findByName("android") ?: return@afterEvaluate
        val current = android.javaClass.methods
            .firstOrNull { it.name == "getCompileSdkVersion" && it.parameterCount == 0 }
            ?.invoke(android) as? String
        val level = current?.removePrefix("android-")?.toIntOrNull() ?: return@afterEvaluate
        if (level < 34) {
            android.javaClass
                .getMethod("compileSdkVersion", Int::class.javaPrimitiveType)
                .invoke(android, 36)
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
