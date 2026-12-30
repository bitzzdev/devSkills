---
name: minecraft-fabric-mod
description: Build, extend, or debug a Minecraft Fabric mod. Use for Fabric Loader, Fabric API, Loom, mappings, mixins, registries, or a Fabric version migration.
---

# Minecraft Fabric Mod

Determine the exact Minecraft version, Java requirement, named mappings, Loader, Loom, and Fabric API from manifests and official version sources.
For an existing mod, trace entrypoints, client and server separation, mixin targets, registration order, data generation, and dependencies before editing.
Keep identifiers and existing saves compatible where applicable.
Use the Gradle wrapper in CI to verify the packaged mod and test the relevant headless client, server, or GameTest behavior supported by the project.
See [build and metadata examples](references/build-gradle-template.md), [fabric.mod.json](references/fabric-mod-json.md), [common pitfalls](references/common-pitfalls.md), and [CI workflow notes](references/github-actions-workflow.md).
Verify example versions before use.
