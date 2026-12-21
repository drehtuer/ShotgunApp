# TODO

Open work only. When something lands it moves to [`STATUS.md`](STATUS.md),
with what actually happened - so this file stays a list of what is left, not a
record of what was done.

Behaviour for everything below is specified in [`design.md`](design.md) and,
authoritatively, in the design export itself.

## Decisions needed

- **Where does the COLOURS list live** - edited once and persisted, or set up
  per draw? It decides the navigation and whether it is stored at all, so the
  mode cannot be built until it is answered.

## Screens

- [ ] **COLOURS mode** - a fourth draw mode. Like player order, but the colours
      are defined first and each finger is given one in the order they were
      defined. Blocked on the decision above.
  - [ ] A colour-definition screen: a vertical list with a `+` to add
  - [ ] Preset player colours - blue, red, black, green, yellow and so on
  - [ ] A colour picker for anything finer
  - [ ] Rings and result dots take the chosen colours rather than the palette's
        team fills

## Infrastructure

- [ ] **Kotlin is held below 2.4.30 until CodeQL supports it.** CodeQL 2.27.7
      refuses Kotlin 2.5.0 and fails the code-scanning build, so
      `renovate.json5` caps `org.jetbrains.kotlin*` at `<2.4.30`. When a CodeQL
      release supports Kotlin 2.5, lift the cap and let Renovate raise Kotlin
      and the Compose compiler plugin together. Background in
      [`build-environment.md`](build-environment.md), "Security".
- [ ] **`lint` can race the release KSP output.** One `./gradlew assembleDebug
      ktlintCheck detekt lint testDebugUnitTest assembleRelease` failed
      `lintAnalyzeDebugUnitTest` / `lintAnalyzeDebugAndroidTest` with a missing
      `generated/ksp/release/.../DrawDao_Impl.kt`; the same tasks passed when
      run as separate commands. Probably a lint task reading KSP output it does
      not declare a dependency on. Unconfirmed whether it happens on `main` or
      on a clean tree; CI runs `lintDebug` and is not affected.

- [ ] **The devcontainer JDK path is unverified in the editor.**
      `devcontainer.json` points the Java extension at the build container's
      `/usr/lib/jvm/java-21-openjdk-amd64`, confirmed present by running the
      image. Nobody has opened the workspace in VS Code and checked the
      extension resolves it - Gradle reads `JAVA_HOME` and does not care.
- [ ] **`docs.yml` and `release.yml` in the build container are unverified.**
      Both now build in `ghcr.io/drehtuer/android` like `pr.yml` and
      `codeql.yml`, which run on every pull request - but these two are
      tag-only, so the change is checked by inspection only. The next `v*` tag
      is the first run: check the release job signs and publishes (`gh` and
      `apksigner` come from the image now), and that the docs job's new split
      (Dokka in the container, Jekyll on the runner) deploys.
      Background in [`STATUS.md`](STATUS.md).
- [ ] **Nothing tells anyone that a tag-only workflow has gone stale.**
      `docs.yml` and `release.yml` had been broken since 2026-09-19 and neither
      had run since 2026-09-12, so there was no signal at all. A scheduled dry
      run of the release path - build unsigned, skip publishing - would have
      caught it, but it duplicates most of `release.yml` and needs deciding
      before it is worth building.
- [ ] **`connect-device.sh discover` scans a guessed range.** 30000-50000 covers
      what Android has picked so far, but the port is only documented as
      ephemeral. A phone that lands outside the range fails with "no open ports"
      and no hint that the range is the problem.

- [ ] **Two secret-scanning options would not enable.**
      `secret_scanning_non_provider_patterns` (generic secrets, which is what a
      keystore password looks like) and `secret_scanning_validity_checks` both
      stay `disabled` after a `PATCH` that the API accepts without error.
      Probably a UI toggle or an Advanced Security requirement. They matter here
      more than most repositories, because a leaked signing key is the one
      unrecoverable failure - see
      [`SECURITY.md`](https://github.com/drehtuer/ShotgunApp/blob/main/SECURITY.md).
- [ ] **Mirror the two hand-edits still living in the export.** The rule is now
      that the export is never edited here - visuals go upstream in the Claude
      Design project, behaviour goes in `design.md`. Two edits predate that
      rule and would be lost by a re-export: the haptics change and the
      HAPTICS/DIM MODE toggle copy. They need making in the Design project
      itself. `DesignTokenTest` covers the palette, not copy.
- [ ] **Decide on Gradle dependency verification.** SonarQube raises two
      findings for it (`kotlin:S6474`, `text:S8569`) and they are the only
      security findings left open. Generating
      `gradle/verification-metadata.xml` was measured: 3,745 lines, 536
      components, 42s. The blocker was never the file, it was that any
      dependency change invalidates it and Dependabot could not regenerate it -
      every weekly Gradle PR would have gone red until someone regenerated it by
      hand. Renovate, which does the updates now, changes that premise: it runs
      `./gradlew --write-verification-metadata sha256 dependencies` on its
      branch when the file exists. Still to find out before deciding: whether
      the `dependencies` task alone resolves everything the build checks
      (lint, the unit-test classpath, plugins), or whether its PRs would still
      go red on the rest. **Until then the two findings want marking won't-fix
      in SonarCloud**, which needs the project account.
- [ ] Consider `actions/attest-build-provenance` on release artifacts. It pairs
      with immutable releases - the release cannot change, and the attestation
      says which workflow and commit produced it - but it is not needed until
      the app is actually distributed.

## Polish


- [ ] Check the in-app mark optically against
      [`assets/logo/`](https://github.com/drehtuer/ShotgunApp/tree/main/assets/logo)
      on a real screen at small sizes.
- [ ] **No accessibility tests.** The design leans on colour and scale, and the
      draw surface has no text alternative.
- [ ] **The pre-Android-12 vibrator path is untested.** `Haptics.kt` has a
      branch for API < 31, and `minSdk` is 26, so it is real. Covering it
      needs a test with `@Config(sdk = [28])`, which makes Robolectric download
      a second framework jar on every cold CI cache. Decide whether that cost is
      worth one branch.
- [ ] **Lint's baseline holds one warning:** `DataExtractionRules`
      (`allowBackup` is deprecated from Android 12; the manifest wants
      `dataExtractionRules`). It is recorded in `app/lint-baseline.xml` since
      warnings became errors, so it does not fail the build, but lint is meant
      to pass clean. (`AndroidGradlePluginVersion`, the other warning listed
      here before, is now switched off - see
      [`build-environment.md`](build-environment.md), "Static analysis"; AGP
      stays a manual bump.)
- [ ] **Work the ktlint and detekt baselines down.** `app/ktlint-baseline.xml`
      (180 findings) and `app/detekt-baseline.xml` (110) record what the code
      had when the two tools were added. Formatting a file as it is touched
      empties the first; the second needs real refactoring (magic numbers,
      long functions) and is a decision per finding.

## Settled, so they are not open

Recorded here because each was a real question, and the answer is easy to
re-litigate otherwise.

| Question | Answer |
| --- | --- |
| Should CI run the instrumented tests? | **No.** They run locally, against the phone. An emulator cannot test multi-touch, so a green CI run would say nothing about the one thing they exist to check. |
| SOUND | Not needed. Removed from the design and the docs. |
| DIM MODE | Lowers screen brightness like an alarm clock - halves the current level, app window only. |
| Draw history | Recorded to a database, so the fairness field plots real draws. |
| Double-tap to lift a player | Deliberately absent. Lifting a finger removes its ring, so it has no purpose on a touchscreen. |
| Should the tick follow the system's touch-feedback setting? | **No.** HAPTICS is the only switch: on gives ticks and buzzes, off gives neither. Deferring to the system made the app's own toggle mean different things on different phones. |
