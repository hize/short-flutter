allprojects {
    repositories {
        google()
        mavenCentral()
        maven("https://jfrog.anythinktech.com/artifactory/overseas_sdk") {
            content { includeGroup("com.anythink.sdk") }
        }
        maven("https://jfrog.anythinktech.com/artifactory/debugger") {
            content { includeGroup("com.verbto.tools") }
        }
        maven("https://artifact.bytedance.com/repository/pangle") {
            content { includeGroup("com.pangle.global") }
        }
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
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
