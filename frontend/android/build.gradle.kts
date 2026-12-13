import com.android.build.gradle.BaseExtension
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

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

subprojects {
    // Fix for older Flutter plugins breaking in AGP 8.0+ due to missing namespace
    plugins.withId("com.android.library") {
        val extension = extensions.findByType<BaseExtension>()
        if (extension != null) {
            if (extension.namespace.isNullOrBlank()) {
                val fallbackNamespace = "com.pkmnapps." + project.name.replace("-", "_")
                extension.namespace = project.group.toString().ifBlank { fallbackNamespace }
            }
        }
    }
    

    project.evaluationDependsOn(":app")

    tasks.withType<JavaCompile>().configureEach {
        options.compilerArgs.add("-Xlint:-options")
    }

    // Plugins Flutter externos reutilizam o mesmo diretório de build (build/<nome>) entre versões do Pub Cache.
    // Sem um input não-incremental vinculado ao projectDir, o compilador incremental Kotlin (BuildToolsApiCompilationWork)
    // mantém caches .tab obsoletos da versão anterior e falha com Unresolved reference após flutter pub upgrade.
    val diretorioRaiz = rootProject.projectDir.toPath().toAbsolutePath().normalize()
    val diretorioSubprojeto = project.projectDir.toPath().toAbsolutePath().normalize()
    if (!diretorioSubprojeto.startsWith(diretorioRaiz)) {
        val caminhoProjetoPlugin = project.projectDir.path
        tasks.withType<KotlinCompile>().configureEach {
            inputs.property("diretorioProjetoPlugin", caminhoProjetoPlugin)
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
