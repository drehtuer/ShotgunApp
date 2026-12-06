plugins {
    alias(libs.plugins.android.application) apply false
    alias(libs.plugins.kotlin.compose) apply false
    alias(libs.plugins.dokka) apply false
    alias(libs.plugins.ksp) apply false
    alias(libs.plugins.ktlint) apply false
    alias(libs.plugins.detekt) apply false
    // Applied, not `apply false`: the scanner runs from the root and walks the
    // build from there, and this is also the line that creates the `sonar`
    // extension the app module configures.
    alias(libs.plugins.sonarqube)
}

/**
 * SonarQube Cloud. The keys are the ones SonarCloud generated when the
 * repository was imported, and they are what the README coverage badges are
 * read against - changing either here without changing the badges leaves the
 * badges pointing at a project that no longer reports.
 *
 * The token is not here and never will be: CI passes it as `SONAR_TOKEN`.
 */
sonar {
    properties {
        property("sonar.projectKey", "drehtuer_ShotgunApp")
        property("sonar.organization", "drehtuer")
        property("sonar.host.url", "https://sonarcloud.io")
        property("sonar.projectName", "Shotgun!")
    }
}

// Static analysis for every module (docs/build-environment.md): ktlint for formatting,
// detekt for everything else in the Kotlin code, and Android lint for what only knows the platform.
//
// Each tool records the findings that were already there when it was switched on in a baseline file
// next to the module's build file (`ktlint-baseline.xml`, `detekt-baseline.xml`, `lint-baseline.xml`).
// Those are known and visible; anything new fails the build. Shrink a baseline by fixing what it lists
// and regenerating it (`ktlintGenerateBaseline`, `detektBaseline`, `updateLintBaseline`), never by
// regenerating it over new findings.
subprojects {
    apply(plugin = "org.jlleitschuh.gradle.ktlint")
    apply(plugin = "io.gitlab.arturbosch.detekt")

    dependencies {
        add("detektPlugins", rootProject.libs.detekt.formatting)
    }

    extensions.configure<org.jlleitschuh.gradle.ktlint.KtlintExtension> {
        baseline.set(file("ktlint-baseline.xml"))
    }

    extensions.configure<io.gitlab.arturbosch.detekt.extensions.DetektExtension> {
        buildUponDefaultConfig = true
        parallel = true
        config.setFrom(rootProject.file("config/detekt/detekt.yml"))
        baseline = file("detekt-baseline.xml")
    }

    plugins.withId("com.android.application") {
        extensions.configure<com.android.build.api.dsl.ApplicationExtension> {
            lint { configureAndroidLint(this, project) }
        }
    }
}

// Warnings fail the build like errors. The three disabled checks only ask whether a newer version of a
// dependency, of the Android Gradle plugin or of Gradle exists: with warnings as errors they would turn a
// green build red on a commit that changed nothing, the day something upstream publishes a release.
// Keeping up to date is Renovate's job.
fun configureAndroidLint(
    lint: com.android.build.api.dsl.Lint,
    project: Project,
) {
    lint.abortOnError = true
    lint.warningsAsErrors = true
    // Only modules that had findings when warnings became errors have a baseline file.
    project.file("lint-baseline.xml").takeIf { it.exists() }?.let { lint.baseline = it }
    lint.disable += setOf("NewerVersionAvailable", "GradleDependency", "AndroidGradlePluginVersion")
}
