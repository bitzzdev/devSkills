---
name: android-dev
description: Build, scaffold, edit, or debug native Android apps (Kotlin/Java, Compose or View/XML).
trigger: native Android app development
personal: false
---

# Android App Dev

Pin AGP, Kotlin, and Compose versions explicitly (they move independently). Check Compose BOM, minSdk/targetSdk/compileSdk, and Jetpack library versions. Use Compose compiler as separate artifact since Kotlin 2.0.

Do not guess version compatibility; verify against official docs. Do not mix incompatible AGP/Kotlin/Compose versions.

## Do
- Pin AGP, Kotlin, and Compose versions explicitly
- Check Compose BOM, minSdk/targetSdk/compileSdk, and Jetpack library versions
- Use Compose compiler as separate artifact since Kotlin 2.0

## Don't
- Do not guess version compatibility; verify against official docs
- Do not mix incompatible AGP/Kotlin/Compose versions

Reference guides for [Gradle setup](references/gradle-setup.md), [Compose](references/compose-patterns.md), [architecture](references/architecture-guide.md), [common pitfalls](references/common-pitfalls.md), and [CI](references/github-actions-workflow.md) are available. Verify example versions against the project and current official sources.
